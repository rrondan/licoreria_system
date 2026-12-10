import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/datasources/base_local_data_source.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/business_day.dart';
import 'package:licoreria_system/core/utils/clock.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/features/cash/constants/cash_strings.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_movement.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_movement_type.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_session.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_session_status.dart';
import 'package:licoreria_system/features/cash/domain/entities/open_cash_session.dart';

/// Reads and writes `cash_sessions` and `cash_movements` — F6.
///
/// Every rule that needs the open session as it is *at that moment* is checked
/// here, inside the transaction that writes: one open session (BR-70), no
/// movement on a session from an earlier business day (BR-76), a withdrawal
/// larger than the expected cash (BR-77), and the expected amount and variance
/// written at close (BR-72). The business errors are raised here; the
/// repository re-propagates (CLAUDE.md, Errors).
///
/// Both tables are syncable: every write leaves its `sync_outbox` row in the
/// same transaction.
@lazySingleton
class CashLocalDataSource extends BaseLocalDataSource {
  const CashLocalDataSource(super.database, this._clock);

  /// What time it is — BR-76 depends on it, and the timestamps come from it.
  final Clock _clock;

  /// The open session with its movements, or `null`.
  ///
  /// One query reading the three tables is the trigger: drift re-runs it on any
  /// write to `cash_sessions`, `cash_movements`, `store` or `users`, and each
  /// emission then reads the current state. Simpler than chaining three
  /// streams, and the repository deduplicates what comes out (ADR-0033).
  Stream<OpenCashSession?> watchOpenSession() {
    final trigger = database.customSelect(
      'SELECT 1',
      readsFrom: {
        database.cashSessionsTable,
        database.cashMovementsTable,
        database.storeTable,
        database.usersTable,
      },
    );
    return trigger.watch().asyncMap((_) => _readOpenSession());
  }

  /// The four reads run in one transaction, so an emission never mixes the
  /// state before a close with the state after it (PR #6 review, S5).
  Future<OpenCashSession?> _readOpenSession() => database.transaction(() async {
    final session = await _openSession();
    if (session == null) return null;

    final movements =
        await (database.select(database.cashMovementsTable)
              ..where(
                (m) =>
                    m.cashSessionId.equals(session.id) & m.deletedAt.isNull(),
              )
              ..orderBy([(m) => OrderingTerm(expression: m.occurredAt)]))
            .get();
    final cutoffMinutes = await _cutoffMinutes();

    final userIds = {
      session.openedByUserId,
      for (final movement in movements) movement.userId,
    };
    final users = await (database.select(
      database.usersTable,
    )..where((u) => u.id.isIn(userIds))).get();

    return OpenCashSession(
      session: session,
      movements: movements,
      cutoffMinutes: cutoffMinutes,
      userNames: {for (final user in users) user.id: user.name},
    );
  });

  /// BR-70: refused while another session is open. INV-15's partial unique
  /// index would refuse it too, but as a constraint error rather than a
  /// sentence she can read.
  Future<CashSession> openSession({
    required int openingFloat,
    required String userId,
  }) => transaction(() async {
    if (await _openSession() != null) {
      throw const AppError.business(
        message: CashStrings.sessionAlreadyOpen,
        code: 'BR-70',
        context: 'openSession',
      );
    }
    final now = _now();
    final session = await database
        .into(database.cashSessionsTable)
        .insertReturning(
          CashSessionsTableCompanion.insert(
            openedAt: now,
            openingFloat: openingFloat,
            status: CashSessionStatus.open,
            openedByUserId: userId,
            createdAt: now,
            updatedAt: now,
          ),
        );
    await _writeSessionOutbox(session, 'insert');
    return session;
  }, context: 'openSession');

  /// Records [amount] (signed) in the open session.
  ///
  /// BR-76: refused with code `BR-76` when the open session belongs to an
  /// earlier business day. The screen disables the buttons already, but it
  /// only looks again when something changes; a screen left open past the
  /// cutoff would otherwise write into last night's session.
  ///
  /// BR-77: a withdrawal that would take more than the expected cash is
  /// refused with code `BR-77` unless [allowOverdraw]. The dialog compares the
  /// amount with the expected cash it was shown and asks her first, so this
  /// refusal is reached only if the expected cash dropped while the dialog was
  /// open: she reads the message, and the dialog warns her the next time.
  Future<CashMovement> recordMovement({
    required CashMovementType type,
    required int amount,
    required String reason,
    required String userId,
    required bool allowOverdraw,
  }) => transaction(() async {
    final session = await _requireOpenSession('recordMovement');
    await _refuseEarlierDay(session, 'recordMovement');
    if (amount < 0 && !allowOverdraw) {
      final expected = await _expectedAmount(session);
      if (-amount > expected) {
        throw AppError.business(
          message: AppStrings.replace(CashStrings.overdrawWarning, {
            'expected': Money.format(expected),
            'amount': Money.format(-amount),
          }),
          code: 'BR-77',
          context: 'recordMovement',
        );
      }
    }
    final now = _now();
    final movement = await database
        .into(database.cashMovementsTable)
        .insertReturning(
          CashMovementsTableCompanion.insert(
            cashSessionId: session.id,
            type: type,
            amount: amount,
            reason: Value(reason),
            occurredAt: now,
            userId: userId,
            createdAt: now,
            updatedAt: now,
          ),
        );
    await _writeOutbox(
      entity: 'cash_movements',
      entityId: movement.id,
      operation: 'insert',
      payload: {
        'id': movement.id,
        'cashSessionId': movement.cashSessionId,
        'type': movement.type.stored,
        'amount': movement.amount,
        'saleId': movement.saleId,
        'reason': movement.reason,
        'occurredAt': movement.occurredAt,
        'userId': movement.userId,
        'createdAt': movement.createdAt,
        'updatedAt': movement.updatedAt,
        'deletedAt': movement.deletedAt,
      },
    );
    return movement;
  }, context: 'recordMovement');

  /// Closes the open session. The expected amount is summed here, inside the
  /// transaction, so a movement recorded while she counted is in it; the
  /// variance is `counted − expected`, stored as it is (BR-72).
  Future<CashSession> closeSession({
    required int countedAmount,
    required String? notes,
    required String userId,
  }) => transaction(() async {
    final session = await _requireOpenSession('closeSession');
    final expected = await _expectedAmount(session);
    final now = _now();
    await (database.update(
      database.cashSessionsTable,
    )..where((s) => s.id.equals(session.id))).write(
      CashSessionsTableCompanion(
        status: const Value(CashSessionStatus.closed),
        closedAt: Value(now),
        expectedAmount: Value(expected),
        countedAmount: Value(countedAmount),
        variance: Value(countedAmount - expected),
        notes: Value(notes),
        closedByUserId: Value(userId),
        updatedAt: Value(now),
      ),
    );
    final closed = await (database.select(
      database.cashSessionsTable,
    )..where((s) => s.id.equals(session.id))).getSingle();
    await _writeSessionOutbox(closed, 'update');
    return closed;
  }, context: 'closeSession');

  Future<CashSession?> _openSession() =>
      (database.select(database.cashSessionsTable)..where(
            (s) =>
                s.status.equalsValue(CashSessionStatus.open) &
                s.deletedAt.isNull(),
          ))
          .getSingleOrNull();

  Future<CashSession> _requireOpenSession(String context) async {
    final session = await _openSession();
    if (session != null) return session;
    throw AppError.business(
      message: CashStrings.noOpenSession,
      code: 'BR-20',
      context: context,
    );
  }

  /// BR-76: only a close may touch a session from an earlier business day.
  Future<void> _refuseEarlierDay(CashSession session, String context) async {
    final isEarlier = BusinessDay.isEarlierDay(
      session.openedAt,
      _now(),
      cutoffMinutes: await _cutoffMinutes(),
    );
    if (!isEarlier) return;
    throw AppError.business(
      message: CashStrings.earlierDayRefused,
      code: 'BR-76',
      context: context,
    );
  }

  /// `store.cutoff_hour`, in minutes — ADR-0030.
  Future<int> _cutoffMinutes() async {
    final store = await database.select(database.storeTable).getSingleOrNull();
    return store?.cutoffHour ?? BusinessDay.defaultCutoffMinutes;
  }

  /// `opening_float + SUM(amount)` — BR-71: cash only, which is all this table
  /// holds.
  Future<int> _expectedAmount(CashSession session) async {
    final movements = database.cashMovementsTable;
    final sum = movements.amount.sum();
    final total =
        await (database.selectOnly(movements)
              ..addColumns([sum])
              ..where(
                movements.cashSessionId.equals(session.id) &
                    movements.deletedAt.isNull(),
              ))
            .map((row) => row.read(sum) ?? 0)
            .getSingle();
    return session.openingFloat + total;
  }

  Future<void> _writeSessionOutbox(CashSession session, String operation) =>
      _writeOutbox(
        entity: 'cash_sessions',
        entityId: session.id,
        operation: operation,
        payload: {
          'id': session.id,
          'openedAt': session.openedAt,
          'openingFloat': session.openingFloat,
          'closedAt': session.closedAt,
          'expectedAmount': session.expectedAmount,
          'countedAmount': session.countedAmount,
          'variance': session.variance,
          'status': session.status.name,
          'notes': session.notes,
          'consolidatedBoletaSeries': session.consolidatedBoletaSeries,
          'consolidatedBoletaNumber': session.consolidatedBoletaNumber,
          'consolidatedBoletaAmount': session.consolidatedBoletaAmount,
          'openedByUserId': session.openedByUserId,
          'closedByUserId': session.closedByUserId,
          'createdAt': session.createdAt,
          'updatedAt': session.updatedAt,
          'deletedAt': session.deletedAt,
        },
      );

  Future<void> _writeOutbox({
    required String entity,
    required String entityId,
    required String operation,
    required Map<String, Object?> payload,
  }) => database
      .into(database.syncOutboxTable)
      .insert(
        SyncOutboxTableCompanion.insert(
          entity: entity,
          entityId: entityId,
          operation: operation,
          payload: jsonEncode(payload),
          createdAt: _now(),
        ),
      );

  int _now() => _clock.now().millisecondsSinceEpoch;
}

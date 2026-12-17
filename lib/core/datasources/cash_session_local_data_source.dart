import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/cash/selling_status.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/database/outbox_writer.dart';
import 'package:licoreria_system/core/database/store_cutoff.dart';
import 'package:licoreria_system/core/datasources/base_local_data_source.dart';
import 'package:licoreria_system/core/utils/business_day.dart';
import 'package:licoreria_system/core/utils/cash_overdraw.dart';
import 'package:licoreria_system/core/utils/clock.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_movement.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_movement_type.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_session.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_session_status.dart';

/// The open cash session and the movements written into it — shared by the
/// cash, sales, customers and catalog features.
///
/// **Why this sits in `core/`.** Four features write into the session: cash
/// records withdrawals and deposits, and the others record a movement inside
/// their own transaction: a sale its `sale` (BR-71), a tab payment made in cash
/// its `tab_payment` (BR-81), and a stock exit that was paid its
/// `external_withdrawal` (BR-63). A feature cannot import another
/// (CLAUDE.md, Architecture), so the sales datasource once kept a copy of the
/// insert in raw SQL, of its outbox payload and of the open-session lookup
/// (PR #10 review, suggestion 2) — the duplication D11 had just closed for the
/// outbox. Same answer as [OutboxWriter] and `InventoryLocalDataSource`: one
/// writer, here.
///
/// It reads the cash feature's row classes, as `AppDatabase` does: they are the
/// tables' `@UseRowClass` types (ADR-0023). A feature still never imports
/// another; the other datasources only call this.
///
/// Rules stay with their feature: this checks nothing and raises nothing. The
/// cash datasource refuses BR-70, BR-76 and BR-77; the sales one BR-20,
/// BR-24, BR-76 and, for a void, BR-77; the customers one the same for a tab
/// payment; the catalog one BR-20 and BR-76 for a paid stock exit. Called
/// inside a caller's transaction, every write joins it.
@lazySingleton
class CashSessionLocalDataSource extends BaseLocalDataSource {
  const CashSessionLocalDataSource(super.database, this._clock, this._outbox);

  final Clock _clock;
  final OutboxWriter _outbox;

  /// The open session, or `null`. There is at most one (BR-70, INV-15).
  Future<CashSession?> openSession() =>
      (database.select(database.cashSessionsTable)..where(
            (s) =>
                s.status.equalsValue(CashSessionStatus.open) &
                s.deletedAt.isNull(),
          ))
          .getSingleOrNull();

  /// `store.cutoff_hour`, in minutes — ADR-0030.
  Future<int> cutoffMinutes() => database.readCutoffMinutes();

  /// BR-76: whether [session] belongs to an earlier business day than now.
  Future<bool> isFromEarlierDay(CashSession session) async =>
      BusinessDay.isEarlierDay(
        session.openedAt,
        _clock.now().millisecondsSinceEpoch,
        cutoffMinutes: await cutoffMinutes(),
      );

  /// BR-20 and BR-76, as of each emission. A screen left open past the cutoff
  /// does not re-read on its own: whoever records something checks again inside
  /// its transaction.
  Stream<SellingStatus> watchSellingStatus() {
    return database
        .watchTables({database.cashSessionsTable, database.storeTable})
        .asyncMap(
          (_) => database.transaction(() async {
            final session = await openSession();
            if (session == null) return const SellingStatus.noOpenSession();
            final now = _clock.now().millisecondsSinceEpoch;
            final cutoff = await cutoffMinutes();
            if (BusinessDay.isEarlierDay(
              session.openedAt,
              now,
              cutoffMinutes: cutoff,
            )) {
              return SellingStatus.earlierDaySession(
                businessDay: BusinessDay.of(
                  session.openedAt,
                  cutoffMinutes: cutoff,
                ),
                daysBehind: BusinessDay.daysBetween(
                  session.openedAt,
                  now,
                  cutoffMinutes: cutoff,
                ),
              );
            }
            return const SellingStatus.open();
          }),
        );
  }

  /// `opening_float + SUM(amount)`: the cash the drawer should hold. BR-71:
  /// cash only, which is all `cash_movements` holds. Summed by the caller's
  /// transaction, so a movement written a moment ago is in it.
  Future<int> expectedCash(CashSession session) async {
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

  /// BR-77: the expected cash when taking [outgoing] out would leave the
  /// drawer short, or `null` when it fits. The caller raises its own refusal,
  /// in its own words; the comparison is [CashOverdraw.exceeds].
  Future<int?> expectedCashIfShort(CashSession session, int outgoing) async {
    if (outgoing <= 0) return null;
    final expected = await expectedCash(session);
    return CashOverdraw.exceeds(outgoing: outgoing, expected: expected)
        ? expected
        : null;
  }

  /// Writes a movement of [amount] (signed) into session [sessionId], with its
  /// `sync_outbox` row (ADR-0029). [saleId] links a movement to its sale and
  /// [tabMovementId] to its tab payment; [reason] is required by INV-16 on the
  /// four types that move cash by hand.
  Future<CashMovement> recordMovement({
    required String sessionId,
    required CashMovementType type,
    required int amount,
    required String userId,
    required int occurredAt,
    String? reason,
    String? saleId,
    String? tabMovementId,
  }) async {
    final now = _clock.now().millisecondsSinceEpoch;
    final movement = await database
        .into(database.cashMovementsTable)
        .insertReturning(
          CashMovementsTableCompanion.insert(
            cashSessionId: sessionId,
            type: type,
            amount: amount,
            saleId: Value(saleId),
            reason: Value(reason),
            occurredAt: occurredAt,
            userId: userId,
            tabMovementId: Value(tabMovementId),
            createdAt: now,
            updatedAt: now,
          ),
        );
    await _outbox.write(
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
        'tabMovementId': movement.tabMovementId,
        'createdAt': movement.createdAt,
        'updatedAt': movement.updatedAt,
        'deletedAt': movement.deletedAt,
      },
    );
    return movement;
  }

  /// The cash part of sale [saleId] entering the drawer (BR-71). Its own
  /// method, so the sales feature never names the cash feature's types.
  Future<void> recordSale({
    required String sessionId,
    required String saleId,
    required int amount,
    required String userId,
    required int occurredAt,
  }) => recordMovement(
    sessionId: sessionId,
    type: CashMovementType.sale,
    amount: amount,
    userId: userId,
    occurredAt: occurredAt,
    saleId: saleId,
  );

  /// The cash of voided sale [saleId] leaving the drawer (BR-24): [amount] is
  /// the sale's cash part, positive, and is stored negative. [reason] is the
  /// void's, which INV-16 requires on this type.
  Future<void> recordVoid({
    required String sessionId,
    required String saleId,
    required int amount,
    required String reason,
    required String userId,
    required int occurredAt,
  }) => recordMovement(
    sessionId: sessionId,
    type: CashMovementType.voidSale,
    amount: -amount,
    userId: userId,
    occurredAt: occurredAt,
    reason: reason,
    saleId: saleId,
  );

  /// The cash paid for goods handed out away from the counter, entering the
  /// drawer (BR-63). [reason] is the stock exit's, which INV-16 requires on
  /// this type.
  Future<void> recordExternalWithdrawal({
    required String sessionId,
    required int amount,
    required String reason,
    required String userId,
    required int occurredAt,
  }) => recordMovement(
    sessionId: sessionId,
    type: CashMovementType.externalWithdrawal,
    amount: amount,
    userId: userId,
    occurredAt: occurredAt,
    reason: reason,
  );

  /// Tab payment [tabMovementId], made in cash, entering the drawer (BR-81).
  Future<void> recordTabPayment({
    required String sessionId,
    required String tabMovementId,
    required int amount,
    required String userId,
    required int occurredAt,
  }) => recordMovement(
    sessionId: sessionId,
    type: CashMovementType.tabPayment,
    amount: amount,
    userId: userId,
    occurredAt: occurredAt,
    tabMovementId: tabMovementId,
  );

  /// The cash of voided tab payment [tabMovementId] leaving the drawer
  /// (BR-83), as [recordVoid] does for a sale.
  Future<void> recordTabPaymentVoid({
    required String sessionId,
    required String tabMovementId,
    required int amount,
    required String reason,
    required String userId,
    required int occurredAt,
  }) => recordMovement(
    sessionId: sessionId,
    type: CashMovementType.voidSale,
    amount: -amount,
    userId: userId,
    occurredAt: occurredAt,
    reason: reason,
    tabMovementId: tabMovementId,
  );
}

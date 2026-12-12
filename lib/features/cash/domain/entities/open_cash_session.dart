import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:licoreria_system/core/boleta/boleta_book.dart';
import 'package:licoreria_system/core/boleta/undocumented_sales.dart';
import 'package:licoreria_system/core/utils/business_day.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_movement.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_movement_type.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_session.dart';

part 'open_cash_session.freezed.dart';

/// The session that is open, with its cash movements — an aggregate (ADR-0023:
/// explicit types are for aggregates), and what the cash screen shows.
///
/// [expectedAmount] is computed here, from the same movements the close
/// writes, so the screen and the stored close can never disagree.
@freezed
sealed class OpenCashSession with _$OpenCashSession {
  const factory OpenCashSession({
    required CashSession session,

    /// Oldest first.
    required List<CashMovement> movements,

    /// The store's cutoff, minutes since midnight — for BR-76.
    required int cutoffMinutes,

    /// Names of the users who appear in [session] and [movements], by id
    /// (BR-112: every operation shows who did it).
    required Map<String, String> userNames,

    /// The receipt number of each sale a movement belongs to, by sale id, so a
    /// void names the sale it reverses ("Venta N° 12").
    required Map<String, int> receiptNumbers,

    /// Whose tab each tab payment in [movements] was, by tab movement id
    /// (BR-83).
    required Map<String, String> tabCustomerNames,

    /// Its sales with no Boleta, for the day's consolidated one (BR-43), and
    /// the next number of the book to record it with.
    required UndocumentedSales undocumented,
    required BoletaBook boletaBook,
  }) = _OpenCashSession;

  const OpenCashSession._();

  /// What should be in the drawer: the opening float plus every cash movement
  /// (BR-71).
  int get expectedAmount =>
      session.openingFloat +
      movements.fold(0, (sum, movement) => sum + movement.amount);

  /// The sum of every movement of [type], signed as stored.
  int totalOf(CashMovementType type) => movements
      .where((movement) => movement.type == type)
      .fold(0, (sum, movement) => sum + movement.amount);

  /// BR-76: the session was opened on a business day before the one [now] is
  /// in — nobody closed the drawer last night.
  bool isFromEarlierDay(DateTime now) => BusinessDay.isEarlierDay(
    session.openedAt,
    now.millisecondsSinceEpoch,
    cutoffMinutes: cutoffMinutes,
  );

  /// How many sales brought cash in: the count beside "Ventas en efectivo".
  /// A voided one still counts; its cash going back out is the "Anulaciones"
  /// line.
  int get cashSaleCount =>
      movements.where((m) => m.type == CashMovementType.sale).length;

  /// The name of [userId], or the id itself if the user is not known.
  String nameOf(String userId) => userNames[userId] ?? userId;
}

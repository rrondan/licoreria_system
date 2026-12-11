import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_status.dart';

part 'session_sales.freezed.dart';

/// The sales of the open cash session, newest first — F7's "day's list". Every
/// user sees all of them (decided 2026-12-11); each voids only their own
/// unless an administrator (BR-110).
@freezed
sealed class SessionSales with _$SessionSales {
  const factory SessionSales({
    required List<Sale> sales,

    /// The cash the drawer should hold now, so a void that would take more
    /// can be confirmed first (BR-24, as BR-77 does for a withdrawal).
    required int expectedCash,
  }) = _SessionSales;

  const SessionSales._();

  /// The sales that count: a voided one stays listed but is not revenue
  /// (BR-102).
  Iterable<Sale> get completed =>
      sales.where((s) => s.status == SaleStatus.completed);

  /// What the completed sales sold, deposits left out: deposits are not
  /// revenue (BR-103, decided 2026-12-11).
  int get completedRevenue =>
      completed.fold(0, (total, s) => total + s.merchandiseTotal);
}

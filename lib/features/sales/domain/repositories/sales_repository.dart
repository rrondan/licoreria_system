import 'package:licoreria_system/core/boleta/boleta.dart';
import 'package:licoreria_system/core/boleta/boleta_book.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/tab/tab_customer.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/sales/domain/entities/cart.dart';
import 'package:licoreria_system/features/sales/domain/entities/recorded_sale.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_payment.dart';
import 'package:licoreria_system/features/sales/domain/entities/sellable_packaging.dart';
import 'package:licoreria_system/features/sales/domain/entities/selling_status.dart';
import 'package:licoreria_system/features/sales/domain/entities/session_sales.dart';

/// Selling at the counter and voiding — F1, F2, F3, F7; BR-20 to BR-35.
abstract interface class SalesRepository {
  /// Every active packaging of every active, non-returnable product, with its
  /// stock and the returnables it carries. Re-emits when the catalog or the
  /// stock changes, so a line's stock warning follows a sale made a moment ago
  /// (BR-23). The name filter runs over this list in memory (BR-08).
  Stream<List<SellablePackaging>> watchSellablePackagings();

  /// Whether a sale can be recorded: an open session of today (BR-20, BR-76).
  /// Re-emits when a session opens or closes or the cutoff hour changes.
  Stream<SellingStatus> watchSellingStatus();

  /// The thresholds and the next number of the Boleta book (BR-42, BR-43).
  /// Re-emits when a Boleta is recorded or a threshold changes.
  Stream<BoletaBook> watchBoletaBook();

  /// The customers who may buy on the tab, with what they owe (BR-80, BR-82),
  /// by name. Re-emits when a customer or their balance changes.
  Stream<List<TabCustomer>> watchTabCustomers();

  /// Records the sale in one transaction — BR-21: the sale, its lines with
  /// their snapshots, the deposit lines, the payments, the stock movements,
  /// the cash movement for the cash part, the charge for the tab part, and
  /// each row's outbox entry.
  ///
  /// The receipt number is the next one, taken inside the transaction (BR-25,
  /// INV-12). Refused with code `BR-20` when no session is open and `BR-76`
  /// when the open one is from an earlier business day.
  ///
  /// [boleta] is the one she filled in from the book for this sale, if any
  /// (BR-41). Refused with code `INV-14` without the DNI it needs, and with
  /// `BR-41` when that paper is already recorded.
  ///
  /// [customerId] is whose tab the tab part goes on. Refused with code
  /// `INV-23` without one, and with `BR-80` when they may not take a charge;
  /// with no tab part it is left out of the sale.
  Future<Result<RecordedSale, AppError>> recordSale({
    required Cart cart,
    required List<SalePayment> payments,
    required String userId,
    required Boleta? boleta,
    required String? customerId,
  });

  /// Records [boleta] on sale [saleId] after it was sold, corrects the one it
  /// has, or takes it off with `null` (BR-41, decided 2026-12-11).
  ///
  /// Only for a completed sale of the open session: refused with code `BR-41`
  /// otherwise, and for the same reasons as in [recordSale].
  Future<Result<void, AppError>> saveBoleta({
    required String saleId,
    required Boleta? boleta,
  });

  /// The open session's sales, newest first, with their lines and payments,
  /// and the cash the drawer should hold. `null` with no session open.
  /// Re-emits when a sale is recorded or voided, or the session changes.
  Stream<SessionSales?> watchSessionSales();

  /// Voids sale [saleId] in one transaction — BR-24, F7 step 4: its stock
  /// movements reversed, its cash part taken out of the drawer, its tab part
  /// taken off the customer's debt, and the sale marked voided with [reason]
  /// and who did it (INV-13), each row with its outbox entry.
  ///
  /// Refused with code `INV-13` with a blank reason, `BR-110` when the sale is
  /// someone else's and not [mayVoidOthers], `BR-24` when it is already
  /// voided or is not of the open session, `BR-20` with no session open, `BR-76` when the open one is from an earlier business day,
  /// and `BR-77` when its cash part is more than the expected cash, unless
  /// [allowOverdraw]. Each is checked inside the transaction, against the
  /// stored rows (PR #11 review, suggestion 3).
  Future<Result<void, AppError>> voidSale({
    required String saleId,
    required String reason,
    required String userId,
    required bool mayVoidOthers,
    required bool allowOverdraw,
  });
}

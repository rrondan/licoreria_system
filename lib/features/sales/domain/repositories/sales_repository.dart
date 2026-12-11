import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/sales/domain/entities/cart.dart';
import 'package:licoreria_system/features/sales/domain/entities/recorded_sale.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_payment.dart';
import 'package:licoreria_system/features/sales/domain/entities/sellable_packaging.dart';
import 'package:licoreria_system/features/sales/domain/entities/selling_status.dart';

/// Selling at the counter — F1, F2, F3; BR-20 to BR-35.
abstract interface class SalesRepository {
  /// Every active packaging of every active, non-returnable product, with its
  /// stock and the returnables it carries. Re-emits when the catalog or the
  /// stock changes, so a line's stock warning follows a sale made a moment ago
  /// (BR-23). The name filter runs over this list in memory (BR-08).
  Stream<List<SellablePackaging>> watchSellablePackagings();

  /// Whether a sale can be recorded: an open session of today (BR-20, BR-76).
  /// Re-emits when a session opens or closes or the cutoff hour changes.
  Stream<SellingStatus> watchSellingStatus();

  /// Records the sale in one transaction — BR-21: the sale, its lines with
  /// their snapshots, the deposit lines, the payments, the stock movements,
  /// the cash movement for the cash part, and each row's outbox entry.
  ///
  /// The receipt number is the next one, taken inside the transaction (BR-25,
  /// INV-12). Refused with code `BR-20` when no session is open and `BR-76`
  /// when the open one is from an earlier business day.
  Future<Result<RecordedSale, AppError>> recordSale({
    required Cart cart,
    required List<SalePayment> payments,
    required String userId,
  });
}

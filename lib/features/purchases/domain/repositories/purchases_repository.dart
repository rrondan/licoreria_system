import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/purchases/domain/entities/handed_returnable.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchasable_product.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchase_document_type.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchase_line.dart';
import 'package:licoreria_system/features/purchases/domain/entities/recorded_purchase.dart';

/// Merchandise intake — F5; BR-60, BR-61, BR-66, BR-115.
abstract interface class PurchasesRepository {
  /// Every product not deleted, active or not, with its packagings not
  /// deleted and the returnables each one carries (BR-31). Re-emits when the
  /// catalog, a link to a returnable, or a stock or cost changes, so the
  /// preview of the new cost follows a sale made a moment ago in another tab,
  /// and the empties a line carries follow the catalog. The searches run over
  /// this list in memory (BR-08).
  Stream<List<PurchasableProduct>> watchPurchasableProducts();

  /// Records the purchase in one transaction (ADR-0024): the purchase, its
  /// lines, one `purchase` movement each, every product's new average cost
  /// (BR-61), and each row's outbox entry (ADR-0029). Needs no cash session
  /// and moves no cash (BR-73).
  ///
  /// [authorizedByUserId] is the administrator who typed her PIN for an
  /// assistant (BR-115), or null for the administrator herself. Refused when
  /// she is no longer an active administrator, when a packaging can no longer
  /// be bought, or when its factor changed since the line was written
  /// (BR-06); nothing is written then.
  ///
  /// [supplierId] is the supplier chosen, or null for none (BR-127). It is
  /// read inside the transaction: one deleted meanwhile, or not in the table,
  /// refuses the purchase with code `BR-127`, and nothing is written.
  ///
  /// [handedReturnables] are the rows of "Envases entregados al proveedor" the
  /// screen showed, those at 0 included; empty when the lines carry no
  /// returnable. Each row above 0 takes its empties out of stock with a
  /// `purchase` movement of its own, with no cost, after the lines and their
  /// average costs, which it never touches (BR-32, BR-61). When the lines, as
  /// the links are now, do not carry exactly these returnables with these
  /// `carried`, the purchase is refused with code `BR-06`, and nothing is
  /// written.
  Future<Result<RecordedPurchase, AppError>> recordPurchase({
    required List<PurchaseLine> lines,
    required PurchaseDocumentType documentType,
    required String? documentNumber,
    required String userId,
    required String? authorizedByUserId,
    required String? supplierId,
    required List<HandedReturnable> handedReturnables,
  });
}

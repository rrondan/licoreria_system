import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/features/purchases/constants/purchases_strings.dart';
import 'package:licoreria_system/features/purchases/domain/entities/price_under_cost.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchasable_packaging.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchase_document_type.dart';
import 'package:licoreria_system/features/purchases/domain/entities/recorded_purchase.dart';
import 'package:licoreria_system/features/purchases/domain/entities/supplier.dart';

/// The words the purchase screen builds from its data.
abstract final class PurchaseLabels {
  static String documentType(PurchaseDocumentType type) => switch (type) {
    PurchaseDocumentType.none => PurchasesStrings.documentNone,
    PurchaseDocumentType.invoice => PurchasesStrings.documentInvoice,
    PurchaseDocumentType.boleta => PurchasesStrings.documentBoleta,
    PurchaseDocumentType.deliveryNote => PurchasesStrings.documentDeliveryNote,
  };

  /// A choice of the supplier picker: "Distribuidora Demo SAC · RUC
  /// 20000000001", or the name alone with no RUC (BR-127).
  static String supplierChoice(Supplier supplier) => switch (supplier.ruc) {
    null => supplier.name,
    final ruc => AppStrings.replace(PurchasesStrings.supplierWithRuc, {
      'name': supplier.name,
      'ruc': ruc,
    }),
  };

  /// A choice of a line's picker: "Jaba x12 (12 u.)" (BR-03).
  static String packagingChoice(PurchasablePackaging packaging) =>
      AppStrings.replace(PurchasesStrings.packagingChoice, {
        'packaging': packaging.name,
        'factor': Money.formatQuantity(packaging.factor),
      });

  /// The product's cost per unit now and after this purchase, or now alone
  /// while none of its lines is valid (BR-61).
  static String cost({required int before, required int? after}) =>
      after == null
      ? AppStrings.replace(PurchasesStrings.costNow, {
          'before': Money.format(before),
        })
      : AppStrings.replace(PurchasesStrings.costChange, {
          'before': Money.format(before),
          'after': Money.format(after),
        });

  /// BR-66: "Botella: precio S/ 4.50, costo S/ 4.60. Se vende bajo el costo."
  static String underCost(PriceUnderCost warning) =>
      AppStrings.replace(PurchasesStrings.priceUnderCost, {
        'packaging': warning.packagingName,
        'price': Money.format(warning.price),
        'cost': Money.format(warning.cost),
      });

  /// "Compra registrada · S/ 144.00".
  static String recorded(RecordedPurchase purchase) => AppStrings.replace(
    PurchasesStrings.recorded,
    {'total': Money.format(purchase.total)},
  );

  /// "Llegaron: 96": the empties of one returnable the lines carry (BR-31).
  static String handedCarried(int carried) => AppStrings.replace(
    PurchasesStrings.handedCarried,
    {'count': Money.formatQuantity(carried)},
  );

  /// BR-33: "No puedes entregar más de 96."
  static String handedOverCarried(int carried) => AppStrings.replace(
    PurchasesStrings.handedOverCarried,
    {'count': Money.formatQuantity(carried)},
  );

  /// BR-23: "Hay 30 en la tienda. Quedará en -66." [stock] is what the store
  /// holds with this purchase's lines, before [count] leaves it.
  static String handedOverStock({required int stock, required int count}) =>
      AppStrings.replace(PurchasesStrings.handedOverStock, {
        'stock': Money.formatQuantity(stock),
        'after': Money.formatQuantity(stock - count),
      });

  /// What handing its empties did to one returnable's stock.
  static String recordedHanded(HandedReturnableStock returnable) =>
      AppStrings.replace(PurchasesStrings.recordedHandedRow, {
        'name': returnable.name,
        'before': Money.formatQuantity(returnable.stockBefore),
        'after': Money.formatQuantity(returnable.stockAfter),
      });

  /// What the purchase did to one product: its units and its cost per unit,
  /// before and after.
  static String recordedProduct(PurchasedProduct product) =>
      AppStrings.replace(PurchasesStrings.recordedProduct, {
        'product': product.name,
        'before': Money.formatQuantity(product.stockBefore),
        'after': Money.formatQuantity(product.stockAfter),
        'costBefore': Money.format(product.costBefore),
        'costAfter': Money.format(product.costAfter),
      });
}

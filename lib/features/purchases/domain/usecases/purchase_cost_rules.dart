import 'package:licoreria_system/features/purchases/domain/entities/price_under_cost.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchasable_product.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchase_line_draft.dart';
import 'package:licoreria_system/features/purchases/domain/usecases/purchase_input_rules.dart';

/// What a purchase costs, and what it does to the product's cost — BR-61 and
/// BR-66. Money is `int` céntimos; every division rounds half up, once.
///
/// Pure, so the screen's preview and the transaction compute the same figure
/// from the same function.
abstract final class PurchaseCostRules {
  /// The cost per base unit of a pack: its cost over its factor, rounded half
  /// up to the céntimo. `purchase_lines.base_unit_cost`.
  static int baseUnitCost({required int costPerPack, required int factor}) =>
      _divideHalfUp(costPerPack, factor);

  /// What the line costs, exact: the supplier's document adds the same.
  static int subtotal({required int packs, required int costPerPack}) =>
      packs * costPerPack;

  /// The product's average cost after a purchase — BR-61.
  ///
  /// [stock] and [averageCost] are the product's **before** this purchase;
  /// [subtotal] and [baseQuantity] add up all its lines. The weighted average
  /// uses the exact subtotals and rounds once. With no stock (zero or less) or
  /// **no cost yet** (an average of 0: counted stock, or only free packs so
  /// far), the purchase sets its own cost.
  static int averageAfter({
    required int stock,
    required int averageCost,
    required int subtotal,
    required int baseQuantity,
  }) {
    if (stock <= 0 || averageCost == 0) {
      return _divideHalfUp(subtotal, baseQuantity);
    }
    return _divideHalfUp(stock * averageCost + subtotal, stock + baseQuantity);
  }

  /// The cost per unit [product] would have after the valid [lines] of it,
  /// from the figures on screen; null when none of its lines is valid yet.
  static int? costAfter(
    PurchasableProduct product,
    Iterable<PurchaseLineDraft> lines,
  ) {
    var subtotal = 0;
    var baseQuantity = 0;
    for (final line in lines) {
      if (line.product.id != product.id) continue;
      final packaging = line.packaging;
      final packs = line.packs;
      final cost = line.costPerPack;
      if (packaging == null || packs == null || cost == null) continue;
      if (!PurchaseInputRules.isValid(
        packaging: packaging,
        packs: packs,
        costPerPack: cost,
      )) {
        continue;
      }
      subtotal += PurchaseCostRules.subtotal(packs: packs, costPerPack: cost);
      baseQuantity += packs * packaging.factor;
    }
    if (baseQuantity == 0) return null;
    return averageAfter(
      stock: product.currentStock,
      averageCost: product.averageCost,
      subtotal: subtotal,
      baseQuantity: baseQuantity,
    );
  }

  /// BR-66: each active packaging of [product] with a price under [unitCost]
  /// × its factor, by factor. The chilled surcharge does not count.
  static List<PriceUnderCost> underCost(
    PurchasableProduct product,
    int unitCost,
  ) {
    final priced = [
      for (final packaging in product.packagings)
        if (packaging.isActive && packaging.price != null) packaging,
    ]..sort((a, b) => a.factor.compareTo(b.factor));
    return [
      for (final packaging in priced)
        if (packaging.price! < unitCost * packaging.factor)
          PriceUnderCost(
            packagingName: packaging.name,
            price: packaging.price!,
            cost: unitCost * packaging.factor,
          ),
    ];
  }

  /// The warnings of [product] before recording: none until one of its lines
  /// is valid.
  static List<PriceUnderCost> warningsFor(
    PurchasableProduct product,
    Iterable<PurchaseLineDraft> lines,
  ) {
    final after = costAfter(product, lines);
    return after == null ? const [] : underCost(product, after);
  }

  /// [dividend] / [divisor], rounded half up. Both are never negative here: a
  /// cost is at least 0, and a quantity bought at least 1.
  static int _divideHalfUp(int dividend, int divisor) =>
      (2 * dividend + divisor) ~/ (2 * divisor);
}

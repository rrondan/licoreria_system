import 'package:licoreria_system/features/purchases/domain/entities/purchasable_product.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchase_line_draft.dart';
import 'package:licoreria_system/features/purchases/domain/usecases/purchase_input_rules.dart';

/// The empties the lines of a purchase carry, and what she may hand to the
/// supplier — BR-31, BR-33, BR-23.
///
/// Pure, so the screen works the rows out again on every change.
abstract final class HandedReturnableRules {
  /// One row per returnable type, summed over every line that counts (BR-31):
  /// packs × the quantity one pack carries.
  ///
  /// A line counts with its packaging chosen and its packs from 1 to 999,999
  /// (BR-01); its cost does not matter. Its links are those of its product as
  /// the catalog has it now — the packaging of the same id in
  /// `line.product.packagings` —, not those of the packaging as she chose it,
  /// which is kept as it was for BR-06; with that packaging gone from the
  /// product, the line carries nothing.
  ///
  /// The rows follow each returnable's first line, and within a line the order
  /// of its links. A returnable whose lines add nothing is not listed. The
  /// name is the catalog's; [catalog] holds every product not deleted, so a
  /// returnable the lines carry is always in it.
  static List<({String productId, String name, int carried})> carried(
    List<PurchaseLineDraft> lines,
    List<PurchasableProduct> catalog,
  ) {
    final sums = <String, int>{};
    for (final line in lines) {
      final packs = line.packs;
      final chosen = line.packaging;
      if (chosen == null || PurchaseInputRules.packs(packs) != null) continue;
      final packaging = line.product.packagings
          .where((p) => p.id == chosen.id)
          .firstOrNull;
      if (packaging == null) continue;
      for (final MapEntry(key: returnableId, value: quantity)
          in packaging.returnables.entries) {
        sums[returnableId] = (sums[returnableId] ?? 0) + packs! * quantity;
      }
    }
    final names = {for (final product in catalog) product.id: product.name};
    return [
      for (final MapEntry(key: productId, value: carried) in sums.entries)
        if (carried > 0 && names[productId] != null)
          (productId: productId, name: names[productId]!, carried: carried),
    ];
  }

  /// The stock a count is compared with (BR-23): the returnable's stock on
  /// hand, plus the units the lines that buy it bring, when they count as
  /// [carried] says.
  static int stockFor(
    String returnableId,
    List<PurchaseLineDraft> lines,
    List<PurchasableProduct> catalog,
  ) {
    var stock =
        catalog.where((p) => p.id == returnableId).firstOrNull?.currentStock ??
        0;
    for (final line in lines) {
      final packs = line.packs;
      final packaging = line.packaging;
      if (line.product.id != returnableId ||
          packaging == null ||
          PurchaseInputRules.packs(packs) != null) {
        continue;
      }
      stock += packs! * packaging.factor;
    }
    return stock;
  }

  /// Whether [count] leaves the stock below 0: a warning, never a refusal
  /// (BR-23). A count of 0 takes nothing out, so it never warns, even with
  /// the stock already below 0.
  static bool overStock({required int count, required int stock}) =>
      count > 0 && count > stock;
}

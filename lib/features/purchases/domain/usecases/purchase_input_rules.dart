import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/features/purchases/constants/purchases_strings.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchasable_packaging.dart';

/// What a purchase line must hold before it is recorded — BR-01, BR-119 and
/// BR-120. The screen shows these under each field (ADR-0039), and the use case
/// checks them again, since a caller may skip the screen.
///
/// Each returns the message to show, or `null` when the value is fine.
abstract final class PurchaseInputRules {
  /// The most packs a line takes: a whole number of six digits, as every
  /// whole-number field (BR-119).
  static const int maxPacks = 999999;

  static String? packaging(PurchasablePackaging? packaging) =>
      packaging == null ? PurchasesStrings.packagingRequired : null;

  /// [packs] is null when the field is empty.
  static String? packs(int? packs) {
    if (packs == null || packs < 1) return PurchasesStrings.packsRequired;
    if (packs > maxPacks) return PurchasesStrings.packsTooMany;
    return null;
  }

  /// [costPerPack] is null when the field is empty. S/ 0.00 is a cost: a
  /// free pack.
  static String? cost(int? costPerPack) {
    if (costPerPack == null) return PurchasesStrings.costRequired;
    if (costPerPack < 0 || costPerPack > Money.maxCentimos) {
      return PurchasesStrings.amountInvalid;
    }
    return null;
  }

  /// Whether a line with these parts may be recorded — and so counts in the
  /// preview of the new cost (BR-61).
  static bool isValid({
    required PurchasablePackaging? packaging,
    required int? packs,
    required int? costPerPack,
  }) =>
      PurchaseInputRules.packaging(packaging) == null &&
      PurchaseInputRules.packs(packs) == null &&
      cost(costPerPack) == null;
}

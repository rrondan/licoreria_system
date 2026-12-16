import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/features/purchases/constants/purchases_strings.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchasable_packaging.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchasable_product.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchase_line_draft.dart';
import 'package:licoreria_system/features/purchases/domain/usecases/purchase_cost_rules.dart';
import 'package:licoreria_system/features/purchases/domain/usecases/purchase_input_rules.dart';

part 'purchase_line_input.freezed.dart';

/// What each field of a line says is wrong with it; `null` where it is fine.
typedef PurchaseLineErrors = ({
  String? packaging,
  String? packs,
  String? cost,
  String? subtotal,
});

/// A line of the purchase as typed on screen — F5 step 2.
///
/// The fields keep the text she typed, so a refused purchase shows them as
/// they were (BR-06); [draft] reads them as the use case takes them.
@freezed
sealed class PurchaseLineInput with _$PurchaseLineInput {
  const factory PurchaseLineInput({
    /// Tells the line apart from another of the same product and packaging
    /// (BR-61, two lines of one packaging may stand apart).
    required int key,

    /// Refreshed from the catalog as it changes.
    required PurchasableProduct product,

    /// As chosen: not refreshed, so a factor changed meanwhile is refused by
    /// the transaction instead of taken silently (BR-06).
    required PurchasablePackaging? packaging,
    @Default('') String packsText,
    @Default('') String costText,
  }) = _PurchaseLineInput;

  const PurchaseLineInput._();

  /// `null` when the field is empty or not a whole number.
  int? get packs => int.tryParse(packsText.trim());

  /// `null` when the field is empty or not an amount (BR-120).
  int? get costPerPack => Money.parse(costText);

  PurchaseLineDraft get draft => PurchaseLineDraft(
    product: product,
    packaging: packaging,
    packs: packs,
    costPerPack: costPerPack,
  );

  /// `packs × factor`, once both are known.
  int? get units {
    final (packaging, packs) = (this.packaging, this.packs);
    return packaging == null || packs == null ? null : packs * packaging.factor;
  }

  /// The cost of one base unit, rounded as `purchase_lines` stores it.
  int? get costPerUnit {
    final (packaging, cost) = (this.packaging, costPerPack);
    return packaging == null || cost == null
        ? null
        : PurchaseCostRules.baseUnitCost(
            costPerPack: cost,
            factor: packaging.factor,
          );
  }

  /// `packs × cost per pack`, exact, once both are known.
  int? get subtotal {
    final (packs, cost) = (this.packs, costPerPack);
    return packs == null || cost == null
        ? null
        : PurchaseCostRules.subtotal(packs: packs, costPerPack: cost);
  }

  /// The checks of [PurchaseInputRules], per field, and the subtotal's cap.
  PurchaseLineErrors get errors {
    final packs = PurchaseInputRules.packs(this.packs);
    // Empty asks for a cost; typed but unreadable is not an amount (BR-120).
    final cost = costText.trim().isNotEmpty && costPerPack == null
        ? PurchasesStrings.amountInvalid
        : PurchaseInputRules.cost(costPerPack);
    final subtotal = this.subtotal;
    return (
      packaging: PurchaseInputRules.packaging(packaging),
      packs: packs,
      cost: cost,
      subtotal:
          packs == null &&
              cost == null &&
              subtotal != null &&
              subtotal > Money.maxCentimos
          ? PurchasesStrings.subtotalTooLarge
          : null,
    );
  }

  bool get hasErrors {
    final errors = this.errors;
    return errors.packaging != null ||
        errors.packs != null ||
        errors.cost != null ||
        errors.subtotal != null;
  }
}

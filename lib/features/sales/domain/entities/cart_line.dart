import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:licoreria_system/features/sales/domain/entities/sellable_packaging.dart';

part 'cart_line.freezed.dart';

/// One line of the cart under construction — glossary "Cart".
///
/// [exchanged] is how many of each returnable the customer handed over for this
/// line, keyed by returnable product id (BR-33: counted per type, not yes/no).
/// What is not exchanged is charged as a deposit.
@freezed
sealed class CartLine with _$CartLine {
  const factory CartLine({
    required SellablePackaging packaging,
    required int quantity,

    /// BR-19: starts ambient.
    @Default(false) bool isChilled,
    @Default(<String, int>{}) Map<String, int> exchanged,
  }) = _CartLine;

  const CartLine._();

  /// The most packagings one line takes: 999,999, the same six digits as
  /// every whole-number field. Not a business limit; a guard against digits
  /// typed by mistake before a scan (PR #10 review, B2).
  static const int maxQuantity = 999999;

  /// `quantity × factor` — what leaves the stock (BR-01).
  int get baseQuantity => quantity * packaging.factor;

  /// The surcharge this line applies per packaging: the packaging's while
  /// chilled, otherwise none (BR-16, BR-18).
  int get appliedChilledSurcharge =>
      isChilled && packaging.offersChilled ? packaging.chilledSurcharge : 0;

  /// `(unit_price + surcharge) × packaging_quantity` — the line formula in
  /// `01-data-model.md`. Deposits are not part of it; they are lines of their
  /// own.
  int get subtotal => (packaging.price + appliedChilledSurcharge) * quantity;

  /// How many of [returnableProductId] this line carries out of the store.
  int carriedFor(String returnableProductId) {
    for (final deposit in packaging.deposits) {
      if (deposit.returnableProductId == returnableProductId) {
        return deposit.quantity * quantity;
      }
    }
    return 0;
  }

  int exchangedFor(String returnableProductId) =>
      exchanged[returnableProductId] ?? 0;
}

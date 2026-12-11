import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:licoreria_system/features/sales/domain/entities/cart_line.dart';
import 'package:licoreria_system/features/sales/domain/entities/deposit_charge.dart';
import 'package:licoreria_system/features/sales/domain/entities/sellable_packaging.dart';

part 'cart.freezed.dart';

/// The lines under construction, before checkout — glossary "Cart".
///
/// Not persisted until the sale is recorded (BR-21). Every change returns a new
/// cart, so the BLoC state stays immutable and comparable (ADR-0002).
@freezed
sealed class Cart with _$Cart {
  const factory Cart({@Default(<CartLine>[]) List<CartLine> lines}) = _Cart;

  const Cart._();

  bool get isEmpty => lines.isEmpty;

  /// Packagings across every line, as she counts them at the counter: a crate
  /// is one, not twelve. "4 líneas · 8 unidades".
  int get unitCount => lines.fold(0, (sum, line) => sum + line.quantity);

  /// Adds [quantity] of [packaging]. The same packaging again increments its
  /// line instead of adding a second one (F1, step 4). Returns the cart and the
  /// index of the line that changed.
  (Cart, int) add(SellablePackaging packaging, int quantity) {
    final index = lines.indexWhere(
      (line) => line.packaging.packagingId == packaging.packagingId,
    );
    if (index == -1) {
      return (
        copyWith(
          lines: [
            ...lines,
            CartLine(packaging: packaging, quantity: quantity),
          ],
        ),
        lines.length,
      );
    }
    final line = lines[index];
    return (
      _replace(index, line.copyWith(quantity: line.quantity + quantity)),
      index,
    );
  }

  /// Sets the quantity of line [index]. Returnables already exchanged on it
  /// are capped at what the new quantity carries.
  Cart setQuantity(int index, int quantity) {
    final line = lines[index];
    return _replace(
      index,
      line.copyWith(
        quantity: quantity,
        exchanged: {
          for (final entry in line.exchanged.entries)
            entry.key: _min(
              entry.value,
              line.copyWith(quantity: quantity).carriedFor(entry.key),
            ),
        },
      ),
    );
  }

  /// BR-17: a line that does not offer chilling stays as it is.
  Cart toggleChilled(int index) {
    final line = lines[index];
    if (!line.packaging.offersChilled) return this;
    return _replace(index, line.copyWith(isChilled: !line.isChilled));
  }

  Cart setExchanged(int index, Map<String, int> exchanged) =>
      _replace(index, lines[index].copyWith(exchanged: exchanged));

  Cart remove(int index) => copyWith(lines: [...lines]..removeAt(index));

  /// Each line with its packaging as [catalog] has it now, so the cart shows
  /// and charges today's price (PR #10 review, B1: the price is the one at
  /// checkout, decided by the developer on 2026-12-11). Empties already
  /// entered are capped at what the line now carries. A line whose packaging
  /// is not in [catalog] any more stays as it was; [unavailableIn] finds it.
  Cart refreshedFrom(List<SellablePackaging> catalog) {
    final byId = {for (final p in catalog) p.packagingId: p};
    return copyWith(
      lines: [
        for (final line in lines)
          if (byId[line.packaging.packagingId] case final fresh?)
            _withPackaging(line, fresh)
          else
            line,
      ],
    );
  }

  /// The indexes of the lines whose packaging [catalog] no longer sells:
  /// deactivated, deleted, or made purchase-only after it was added.
  Set<int> unavailableIn(List<SellablePackaging> catalog) {
    final ids = {for (final p in catalog) p.packagingId};
    return {
      for (var i = 0; i < lines.length; i++)
        if (!ids.contains(lines[i].packaging.packagingId)) i,
    };
  }

  /// What is left after [sold] was recorded: lines added while the sale was
  /// saving stay, and a line that grew keeps only what it grew by (PR #10
  /// review, suggestion 1). Lines are one per packaging, so the packaging
  /// identifies them.
  Cart without(Cart sold) {
    final soldById = {
      for (final line in sold.lines) line.packaging.packagingId: line.quantity,
    };
    final left = <CartLine>[];
    for (final line in lines) {
      final remaining =
          line.quantity - (soldById[line.packaging.packagingId] ?? 0);
      if (remaining > 0) {
        left.add(
          remaining == line.quantity
              ? line
              : Cart(lines: [line]).setQuantity(0, remaining).lines.single,
        );
      }
    }
    return Cart(lines: left);
  }

  static CartLine _withPackaging(CartLine line, SellablePackaging packaging) {
    final updated = line.copyWith(packaging: packaging);
    return updated.copyWith(
      exchanged: {
        for (final entry in line.exchanged.entries)
          if (updated.carriedFor(entry.key) > 0)
            entry.key: _min(entry.value, updated.carriedFor(entry.key)),
      },
    );
  }

  /// The packagings' lines, surcharge included, without deposits.
  int get merchandiseTotal =>
      lines.fold(0, (total, line) => total + line.subtotal);

  /// One charge per returnable type, in the order the types first appear —
  /// BR-35.
  List<DepositCharge> get depositCharges {
    final charges = <String, DepositCharge>{};
    for (final line in lines) {
      for (final deposit in line.packaging.deposits) {
        final id = deposit.returnableProductId;
        final carried = deposit.quantity * line.quantity;
        final exchanged = line.exchangedFor(id);
        final current = charges[id];
        charges[id] = current == null
            ? DepositCharge(
                deposit: deposit,
                carried: carried,
                exchanged: exchanged,
              )
            : current.copyWith(
                carried: current.carried + carried,
                exchanged: current.exchanged + exchanged,
              );
      }
    }
    return charges.values.toList();
  }

  int get depositTotal =>
      depositCharges.fold(0, (total, charge) => total + charge.subtotal);

  /// What the customer pays: contents, surcharges and deposits. Discount is
  /// switched off (BR-26), so this is also the sale's subtotal.
  int get total => merchandiseTotal + depositTotal;

  /// Base units of [productId] the whole cart takes out — what BR-23 compares
  /// with the stock on hand, since two lines may be the same product.
  int baseQuantityOf(String productId) => lines
      .where((line) => line.packaging.productId == productId)
      .fold(0, (total, line) => total + line.baseQuantity);

  Cart _replace(int index, CartLine line) =>
      copyWith(lines: [...lines]..[index] = line);

  static int _min(int a, int b) => a < b ? a : b;
}

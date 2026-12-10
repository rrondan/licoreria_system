import 'package:freezed_annotation/freezed_annotation.dart';

part 'product.freezed.dart';

/// The inventory unit — the thing you count.
///
/// One type for row and entity (ADR-0023): drift does not generate a row class for
/// `products`, it uses this one, through `@UseRowClass` on the table. That removes
/// an entire mapping layer whose only observed effect in the reference project was
/// four pairs of identical classes and a convention followed 1 time out of 21.
///
/// This file imports nothing but `freezed_annotation`. It does not know drift
/// exists; the `@UseRowClass` annotation lives on the table, pointing here.
///
/// **Every field is `required`, the nullable ones included.** `required int?
/// deletedAt`, never `int? deletedAt`. Nullability describes the column; `required`
/// describes the constructor, and they answer different questions. Drift's generated
/// mapper calls this constructor by name, so a column that loses its field fails at
/// `flutter analyze` with `missing_required_argument` — but only for `required`
/// parameters. An optional one would be filled with its default and the column
/// dropped in silence.
///
/// Stock is always carried in **base units** (BR-01), and money is always `int`
/// céntimos (prohibition 3). The same brand in a returnable bottle and in a can are
/// two different products, not variants of one (BR-07).
@freezed
sealed class Product with _$Product {
  const factory Product({
    required String id,
    required String name,
    required String categoryId,

    /// A **derived cache** of `SUM(stock_movements.base_quantity)`, updated in the
    /// same transaction that inserts the movement (BR-60, INV-18). The movements
    /// are the truth; this is the shortcut. `recalculateStock()` rebuilds it.
    ///
    /// It goes negative, and that is deliberate: negative stock means goods left
    /// without being recorded, which is information the shopkeeper needs rather
    /// than an error to hide (BR-23).
    required int currentStock,

    /// Below or at this level the product appears in the restocking panel (BR-64).
    required int reorderLevel,

    /// Céntimos per base unit, weighted average, recomputed only on purchase
    /// (BR-61). Never negative — INV-20.
    required int averageCost,

    /// `true` if this product *is* a returnable: a bottle or a crate with a
    /// deposit of its own (BR-30). Returnables are excluded from the POS grid by
    /// this flag, not by lacking a sellable packaging.
    required bool isReturnable,

    /// Whether the chilled toggle appears at all (BR-17). A returnable is never
    /// chillable — INV-06.
    required bool isChillable,

    /// Inactive hides the product from the POS and keeps its history.
    /// Distinct from [deletedAt], which is deletion.
    required bool isActive,

    /// Created by the assistant mid-sale and not yet saved by the administrator
    /// in the product form (BR-114). The catalog marks it so she finds it.
    required bool pendingReview,

    /// Who created it. Null for products that predate users (schema v3) and for
    /// seeded ones.
    required String? createdByUserId,

    required int createdAt,
    required int updatedAt,
    required int? deletedAt,
  }) = _Product;

  const Product._();

  /// BR-64: an **active** product at or below its reorder level goes in the
  /// restocking panel, and in the catalog's "Por reponer" filter. Zero and
  /// negative stock qualify; an inactive product never does, because nobody
  /// restocks what the store has stopped selling.
  bool get needsRestock => isActive && currentStock <= reorderLevel;
}

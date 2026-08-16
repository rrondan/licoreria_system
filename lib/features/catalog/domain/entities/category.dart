import 'package:freezed_annotation/freezed_annotation.dart';

part 'category.freezed.dart';

/// A catalog grouping for the POS grid — *"categoría"*.
///
/// The names are shopkeeper-facing content entered at runtime, in Spanish:
/// `Cerveza`, `Ron`, `Gaseosa`, `Agua`, `Envases`. They are **data, not
/// identifiers**, which is why nothing in the code switches on them.
///
/// Single type for row and entity (ADR-0023); every field `required`, nullables
/// included.
@freezed
sealed class Category with _$Category {
  const factory Category({
    required String id,

    /// Unique among live categories. Enforced by a partial unique index rather
    /// than by a check in Dart, following `docs/domain/01-data-model.md`.
    required String name,

    /// Display order in the POS grid. The shopkeeper puts what sells most first,
    /// and that is worth more to her than alphabetical order.
    required int sortOrder,

    required int createdAt,
    required int updatedAt,
    required int? deletedAt,
  }) = _Category;
}

import 'package:freezed_annotation/freezed_annotation.dart';

part 'packaging_returnable.freezed.dart';

/// One returnable a packaging implies — BR-31.
///
/// A bridge row rather than a column, because a crate of beer involves **two**
/// distinct returnables: 12 bottles and 1 crate. `01-data-model.md` names the
/// table `packaging_returnables`; this entity mirrors it 1:1, the same as
/// `Product`, `Packaging` and `Category` mirror theirs (ADR-0023).
///
/// **INV-08 is split across two mechanisms**, decided at `schemaVersion` 2
/// (2026-08-16): that [returnableProductId] points at a product with
/// `isReturnable = true` is code, in the repository, because it looks at another
/// table; that the same returnable is not repeated within one [packagingId] is a
/// partial unique index, because conditional uniqueness is what an index reaches
/// before code does.
///
/// Added to `docs/product/02-glossary.md` on 2026-08-16, when Phase 1 needed a
/// domain type for the first time — Phase 0 only ever read the table's raw drift
/// row, if it read it at all.
///
/// Single type for row and entity (ADR-0023); every field `required`, nullables
/// included.
@freezed
sealed class PackagingReturnable with _$PackagingReturnable {
  const factory PackagingReturnable({
    required String id,
    required String packagingId,

    /// Must reference a product with `isReturnable = true` — INV-08's code half.
    required String returnableProductId,

    /// How many units of that returnable the packaging implies: 12 bottles, 1
    /// crate, for `Pilsen 650ml → Jaba x12`.
    required int quantity,

    required int createdAt,
    required int updatedAt,
    required int? deletedAt,
  }) = _PackagingReturnable;
}

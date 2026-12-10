import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/auth/permission.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/usecase/usecase.dart';
import 'package:licoreria_system/core/utils/id_generator.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging_type.dart';
import 'package:licoreria_system/features/catalog/domain/entities/product.dart';
import 'package:licoreria_system/features/catalog/domain/entities/product_with_packagings.dart';
import 'package:licoreria_system/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/save_product_usecase.dart';

part 'quick_add_product_usecase.freezed.dart';

/// Creates a product from an unknown scanned barcode — BR-93.
///
/// This is the orchestration a one-line forward could not do (prohibition 8):
/// it takes the handful of fields the quick-add form asks for and assembles a
/// **complete** [Product] and its factor-1 [Packaging] — every field the full
/// form would otherwise ask for, defaulted (not returnable, zero stock, zero
/// reorder level) so that scanning through the shop never stalls on a field
/// that does not matter yet. `isChillable` and its surcharge are the one
/// exception carried through in full: most of what this store sells is drunk
/// cold, and leaving it out would mean revisiting every product later
/// (2026-08-16 decision).
///
/// Delegates to [SaveProductUseCase] rather than the repository directly, so
/// the two products this system can create — from the full form and from a
/// scan — are validated by exactly one piece of code.
///
/// **Checks for a deactivated match first — 2026-08-16.** INV-04's partial
/// unique index on `barcode` filters by `deleted_at IS NULL`, not
/// `is_active`: a *deactivated* packaging still reserves its barcode forever,
/// on purpose (deactivating is reversible, and a freed barcode would let a
/// second, unrelated packaging silently take over the code the first one
/// still legitimately owns). That collides with bulk-load's own undo, which
/// deactivates rather than deletes: undo a product, then scan the same code
/// again — as she is likely to do immediately, correcting the same misread —
/// and a naive insert would hit the raw `UNIQUE` constraint. [call] looks the
/// barcode up first and **reactivates** the existing match instead of
/// attempting a duplicate insert; a barcode still held by an *active*
/// packaging is rejected with a message naming the product, not the
/// constraint.
@injectable
class QuickAddProductUseCase
    implements UseCase<ProductWithPackagings, QuickAddProductParams> {
  const QuickAddProductUseCase(
    this._repository,
    this._saveProduct,
    this._currentUser,
  );

  final CatalogRepository _repository;
  final SaveProductUseCase _saveProduct;
  final CurrentUser _currentUser;

  @override
  Future<Result<ProductWithPackagings, AppError>> call(
    QuickAddProductParams params,
  ) async {
    final barcode = params.barcode.trim();
    if (barcode.isNotEmpty) {
      final lookup = await _repository.findByBarcode(barcode);
      switch (lookup) {
        case Error(:final error):
          return Error(error);
        case Success(:final data) when data != null:
          return _reviveOrReject(data, barcode);
        case Success():
        // No match — falls through to creating a genuinely new product.
      }
    }

    // No barcode is `null`, never `''`. INV-04's unique index exempts only
    // NULL, so an empty string would count as a real code and the second
    // barcode-less product would hit the UNIQUE constraint (PR #1 review,
    // 2026-12-08). The packaging dialog already normalises the same way.
    return _createNew(params, barcode: barcode.isEmpty ? null : barcode);
  }

  /// The barcode already belongs to a product. If it — or the specific
  /// packaging holding this code — was deactivated, bring it back rather
  /// than fail; a live one is a real duplicate and gets rejected with a
  /// message that names it, not a translated constraint code.
  Future<Result<ProductWithPackagings, AppError>> _reviveOrReject(
    ProductWithPackagings existing,
    String barcode,
  ) async {
    // Reactivating is a catalog edit, not a creation: BR-114 lets the
    // assistant create, and nothing more.
    final denied = _currentUser.deny(
      Permission.editCatalog,
      context: 'QuickAddProductUseCase',
    );
    final needsWrite =
        !existing.product.isActive ||
        existing.packagings.any((p) => p.barcode == barcode && !p.isActive);
    if (denied != null && needsWrite) return Error(denied);

    if (!existing.product.isActive) {
      final result = await _repository.setProductActive(
        existing.product.id,
        isActive: true,
      );
      return result.map((_) => existing);
    }

    final packaging = existing.packagings.firstWhere(
      (p) => p.barcode == barcode,
      orElse: () => existing.packagings.first,
    );
    if (!packaging.isActive) {
      final result = await _repository.setPackagingActive(
        packaging.id,
        isActive: true,
      );
      return result.map((_) => existing);
    }

    return Error(
      AppError.business(
        // `String.replaceAll` rather than `AppStrings.replace`: the latter
        // lives in `core/constants/`, outside what `domain/` may import, and
        // one placeholder does not earn a second import for the same job.
        message: CatalogStrings.quickAddBarcodeAlreadyActive.replaceAll(
          '{name}',
          existing.product.name,
        ),
        code: 'BR-04',
        context: 'QuickAddProductUseCase',
      ),
    );
  }

  Future<Result<ProductWithPackagings, AppError>> _createNew(
    QuickAddProductParams params, {
    required String? barcode,
  }) {
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    final productId = IdGenerator.newId();

    final product = Product(
      id: productId,
      name: params.name,
      categoryId: params.categoryId,
      currentStock: 0,
      reorderLevel: 0,
      averageCost: 0,
      isReturnable: false,
      isChillable: params.isChillable,
      isActive: true,
      // BR-114: what the assistant creates waits for the administrator.
      pendingReview: !_currentUser.can(Permission.editCatalog),
      createdByUserId: _currentUser.value?.id,
      createdAt: now,
      updatedAt: now,
      deletedAt: null,
    );

    final basePackaging = Packaging(
      id: IdGenerator.newId(),
      productId: productId,
      name: CatalogStrings.defaultPackagingName,
      factor: 1,
      barcode: barcode,
      price: params.price,
      chilledSurcharge: params.isChillable ? params.chilledSurcharge : null,
      type: PackagingType.both,
      isDefault: true,
      isActive: true,
      createdAt: now,
      updatedAt: now,
      deletedAt: null,
    );

    return _saveProduct(
      SaveProductParams(
        product: product,
        isNew: true,
        packagings: [basePackaging],
        returnableLinksByPackagingId: const {},
      ),
    );
  }
}

@freezed
sealed class QuickAddProductParams with _$QuickAddProductParams {
  const factory QuickAddProductParams({
    required String barcode,
    required String name,
    required String categoryId,
    required int price,
    required bool isChillable,
    int? chilledSurcharge,
  }) = _QuickAddProductParams;
}

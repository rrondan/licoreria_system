import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/auth/permission.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/usecase/usecase.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging_returnable.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging_type.dart';
import 'package:licoreria_system/features/catalog/domain/entities/product.dart';
import 'package:licoreria_system/features/catalog/domain/entities/product_with_packagings.dart';
import 'package:licoreria_system/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/product_name_rule.dart';

part 'save_product_usecase.freezed.dart';

/// Creates or updates a product with its packagings — the product form's save
/// action, whole (BR-01 through BR-07).
///
/// This is not a one-line forward (prohibition 8): it validates the shape of
/// the whole aggregate before the repository ever opens a transaction, which
/// is the real reason it exists as a use case rather than the BLoC calling
/// `CatalogRepository.saveProduct` directly.
///
/// **What it checks, and why it and not `CatalogRepositoryImpl`** — ADR-0004
/// rule 2 puts business validation in the use case, and every one of these
/// needs [SaveProductParams.product] and [SaveProductParams.packagings]
/// together, which this class has and the database schema cannot see across
/// as a single `CHECK`:
///
/// - **Names** — the product's and every packaging's are trimmed and not
///   blank ([ProductNameRule]), and stored trimmed.
/// - **INV-02** — at least one packaging has `factor == 1`. The row `CHECK`s
///   in `packagings` cannot express "at least one row exists"; only code can.
/// - **INV-01** — exactly one *active* packaging is the default. The partial
///   unique index only guarantees "at most one"; "at least one" is this.
/// - **INV-05** — no packaging has a `chilledSurcharge` unless the product is
///   `isChillable`.
/// - **INV-07** — if the product `isReturnable`, its factor-1 packaging (the
///   one INV-02 requires to exist) is not purchase-only and has a price: it is
///   the packaging whose price *is* the deposit (BR-30).
///
/// What it does **not** check: INV-08's first clause, that a linked
/// `returnableProductId` is actually a returnable. That needs a live query
/// against `products`, which only the repository can do without duplicating
/// the read.
///
/// **Who may save — BR-110, BR-113, BR-114.** The administrator may save
/// anything, and saving clears the pending-review mark: that is how she
/// confirms a product the assistant created. The assistant may only *create* a
/// product, and only one marked pending review — the mid-sale path that
/// `QuickAddProductUseCase` takes. Anything else is refused here even if a
/// stale screen let it through. A new product records who created it.
@injectable
class SaveProductUseCase
    implements UseCase<ProductWithPackagings, SaveProductParams> {
  const SaveProductUseCase(this._repository, this._currentUser);

  final CatalogRepository _repository;
  final CurrentUser _currentUser;

  @override
  Future<Result<ProductWithPackagings, AppError>> call(
    SaveProductParams params,
  ) async {
    final canEdit = _currentUser.can(Permission.editCatalog);
    final isPendingCreation = params.isNew && params.product.pendingReview;
    if (!canEdit && !isPendingCreation) {
      return Error(
        _currentUser.deny(
          Permission.editCatalog,
          context: 'SaveProductUseCase',
        )!,
      );
    }

    // The forms refuse a blank name under its field (ADR-0039); this is the
    // check behind them, which a caller skipping a form would otherwise pass.
    // Names are stored trimmed, the product's as much as each packaging's.
    final productName = ProductNameRule.check(
      params.product.name,
      context: _context,
    );
    if (productName.error case final error?) return Error(error);
    final product = params.product.copyWith(name: productName.name!);

    final packagings = <Packaging>[];
    for (final packaging in params.packagings) {
      final checked = ProductNameRule.check(packaging.name, context: _context);
      if (checked.error case final error?) return Error(error);
      packagings.add(packaging.copyWith(name: checked.name!));
    }

    final error = _validate(product, packagings);
    if (error != null) return Error(error);

    return _repository.saveProduct(
      product: _stamped(product, isNew: params.isNew, canEdit: canEdit),
      isNew: params.isNew,
      packagings: packagings,
      returnableLinksByPackagingId: params.returnableLinksByPackagingId,
    );
  }

  static const String _context = 'SaveProductUseCase';

  /// The product as it should be stored: reviewed when the administrator
  /// saves it, and with its creator on the way in.
  Product _stamped(
    Product product, {
    required bool isNew,
    required bool canEdit,
  }) {
    return product.copyWith(
      pendingReview: canEdit ? false : product.pendingReview,
      createdByUserId: isNew
          ? product.createdByUserId ?? _currentUser.value?.id
          : product.createdByUserId,
    );
  }

  AppError? _validate(Product product, List<Packaging> packagings) {
    final baseCandidates = packagings.where((p) => p.factor == 1).toList();
    if (baseCandidates.isEmpty) {
      return const AppError.validation(
        message: CatalogStrings.validationMissingBasePackaging,
        code: 'INV-02',
        context: 'SaveProductUseCase',
      );
    }

    final activeDefaults = packagings
        .where((p) => p.isActive && p.isDefault)
        .length;
    if (activeDefaults != 1) {
      return const AppError.validation(
        message: CatalogStrings.validationExactlyOneDefault,
        code: 'INV-01',
        context: 'SaveProductUseCase',
      );
    }

    final surchargeOnNonChillable =
        !product.isChillable &&
        packagings.any((p) => (p.chilledSurcharge ?? 0) != 0);
    if (surchargeOnNonChillable) {
      return const AppError.validation(
        message: CatalogStrings.validationSurchargeNeedsChillable,
        code: 'INV-05',
        context: 'SaveProductUseCase',
      );
    }

    if (product.isReturnable) {
      final basePackaging = baseCandidates.first;
      final missingDeposit =
          basePackaging.type == PackagingType.purchase ||
          basePackaging.price == null;
      if (missingDeposit) {
        return const AppError.validation(
          message: CatalogStrings.validationReturnableNeedsDeposit,
          code: 'INV-07',
          context: 'SaveProductUseCase',
        );
      }
    }

    return null;
  }
}

@freezed
sealed class SaveProductParams with _$SaveProductParams {
  const factory SaveProductParams({
    required Product product,
    required bool isNew,
    required List<Packaging> packagings,
    required Map<String, List<PackagingReturnable>>
    returnableLinksByPackagingId,
  }) = _SaveProductParams;
}

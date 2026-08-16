part of 'product_form_bloc.dart';

@freezed
sealed class ProductFormEvent with _$ProductFormEvent {
  const factory ProductFormEvent.opened(String productId) = ProductFormOpened;

  const factory ProductFormEvent.catalogUpdated(
    List<ProductWithPackagings> products,
  ) = ProductFormCatalogUpdated;

  const factory ProductFormEvent.categoriesUpdated(List<Category> categories) =
      ProductFormCategoriesUpdated;

  const factory ProductFormEvent.nameChanged(String name) =
      ProductFormNameChanged;

  const factory ProductFormEvent.categorySelected(String categoryId) =
      ProductFormCategorySelected;

  const factory ProductFormEvent.reorderLevelChanged(int reorderLevel) =
      ProductFormReorderLevelChanged;

  const factory ProductFormEvent.returnableToggled(bool isReturnable) =
      ProductFormReturnableToggled;

  const factory ProductFormEvent.chillableToggled(bool isChillable) =
      ProductFormChillableToggled;

  /// The packaging dialog's result — a new packaging or an edited existing
  /// one, plus the complete returnable-link set it should have. Not
  /// persisted yet; see the class doc.
  const factory ProductFormEvent.packagingSaved(
    Packaging packaging,
    List<PackagingReturnable> returnableLinks,
  ) = ProductFormPackagingSaved;

  /// Immediate — calls the repository directly. See the class doc for why
  /// this is the one draft mutation that does not wait for
  /// [ProductFormSubmitted].
  const factory ProductFormEvent.packagingActiveToggled(
    String packagingId,
    bool isActive,
  ) = ProductFormPackagingActiveToggled;

  const factory ProductFormEvent.submitted() = ProductFormSubmitted;
}

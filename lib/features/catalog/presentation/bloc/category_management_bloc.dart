import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/catalog/domain/entities/category.dart';
import 'package:licoreria_system/features/catalog/domain/entities/product_with_packagings.dart';
import 'package:licoreria_system/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/create_category_usecase.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/rename_category_usecase.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/reorder_categories_usecase.dart';

part 'category_management_bloc.freezed.dart';
part 'category_management_event.dart';
part 'category_management_state.dart';

/// Category management — create, rename, reorder. **No delete** (2026-08-16
/// decision): `categories` is catalog structure, seeded once and expected to
/// stay put, not store data the shopkeeper churns through. If a real need for
/// removing one shows up, it is a schema decision (`/drift-migration`) made
/// with evidence, not built speculatively now.
///
/// Reads the repository directly; its three commands go through use cases.
/// Until 2026-12-09 they went to the repository too, since none of them
/// validated beyond it. With ADR-0036 each one checks the role (BR-113), and
/// the name check moved into the use cases with it (PR #5 review B1).
@injectable
class CategoryManagementBloc
    extends Bloc<CategoryManagementEvent, CategoryManagementState> {
  CategoryManagementBloc(
    this._repository,
    this._createCategory,
    this._renameCategory,
    this._reorderCategories,
  ) : super(const CategoryManagementState.loading()) {
    on<CategoryManagementOpened>(_onOpened);
    on<CategoryManagementCategoriesUpdated>(_onCategoriesUpdated);
    on<CategoryManagementCatalogUpdated>(_onCatalogUpdated);
    on<CategoryManagementCreateRequested>(_onCreateRequested);
    on<CategoryManagementRenameRequested>(_onRenameRequested);
    on<CategoryManagementReordered>(_onReordered);
  }

  final CatalogRepository _repository;
  final CreateCategoryUseCase _createCategory;
  final RenameCategoryUseCase _renameCategory;
  final ReorderCategoriesUseCase _reorderCategories;

  StreamSubscription<List<Category>>? _subscription;
  StreamSubscription<List<ProductWithPackagings>>? _catalogSubscription;

  /// The latest counts, kept apart from the state so a categories emission
  /// arriving first does not lose them, nor they it.
  Map<String, int> _productCounts = const {};

  Future<void> _onOpened(
    CategoryManagementOpened event,
    Emitter<CategoryManagementState> emit,
  ) async {
    await _subscription?.cancel();
    await _catalogSubscription?.cancel();
    _subscription = _repository.watchCategories().listen(
      (categories) =>
          add(CategoryManagementEvent.categoriesUpdated(categories)),
    );
    _catalogSubscription = _repository.watchCatalog().listen(
      (products) => add(CategoryManagementEvent.catalogUpdated(products)),
    );
  }

  void _onCategoriesUpdated(
    CategoryManagementCategoriesUpdated event,
    Emitter<CategoryManagementState> emit,
  ) {
    emit(
      CategoryManagementState.ready(
        categories: event.categories,
        productCounts: _productCounts,
      ),
    );
  }

  void _onCatalogUpdated(
    CategoryManagementCatalogUpdated event,
    Emitter<CategoryManagementState> emit,
  ) {
    final counts = <String, int>{};
    for (final entry in event.products) {
      final id = entry.product.categoryId;
      counts[id] = (counts[id] ?? 0) + 1;
    }
    _productCounts = counts;
    if (state case final CategoryManagementReady ready) {
      emit(ready.copyWith(productCounts: counts));
    }
  }

  Future<void> _onCreateRequested(
    CategoryManagementCreateRequested event,
    Emitter<CategoryManagementState> emit,
  ) async {
    final current = state;
    if (current is! CategoryManagementReady) return;

    final result = await _createCategory(
      CreateCategoryParams(
        name: event.name,
        sortOrder: current.categories.length,
      ),
    );
    switch (result) {
      case Success():
        emit(
          current.copyWith(
            errorMessage: null,
            saveToken: current.saveToken + 1,
          ),
        );
      case Error(:final error):
        emit(current.copyWith(errorMessage: error.message));
    }
  }

  Future<void> _onRenameRequested(
    CategoryManagementRenameRequested event,
    Emitter<CategoryManagementState> emit,
  ) async {
    final current = state;
    if (current is! CategoryManagementReady) return;

    final result = await _renameCategory(
      RenameCategoryParams(categoryId: event.id, name: event.name),
    );
    switch (result) {
      case Success():
        emit(
          current.copyWith(
            errorMessage: null,
            saveToken: current.saveToken + 1,
          ),
        );
      case Error(:final error):
        emit(current.copyWith(errorMessage: error.message));
    }
  }

  Future<void> _onReordered(
    CategoryManagementReordered event,
    Emitter<CategoryManagementState> emit,
  ) async {
    final current = state;
    if (current is! CategoryManagementReady) return;

    final result = await _reorderCategories(
      ReorderCategoriesParams(orderedIds: event.orderedIds),
    );
    if (result case Error(:final error)) {
      emit(current.copyWith(errorMessage: error.message));
    }
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    await _catalogSubscription?.cancel();
    return super.close();
  }
}

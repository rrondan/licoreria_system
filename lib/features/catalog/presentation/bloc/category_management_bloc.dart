import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/utils/id_generator.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/domain/entities/category.dart';
import 'package:licoreria_system/features/catalog/domain/repositories/catalog_repository.dart';

part 'category_management_bloc.freezed.dart';
part 'category_management_event.dart';
part 'category_management_state.dart';

/// Category management — create, rename, reorder. **No delete** (2026-08-16
/// decision): `categories` is catalog structure, seeded once and expected to
/// stay put, not store data the shopkeeper churns through. If a real need for
/// removing one shows up, it is a schema decision (`/drift-migration`) made
/// with evidence, not built speculatively now.
///
/// Talks to the repository directly, same as `CatalogBloc` (Phase 0's
/// precedent): none of these three operations validate or orchestrate beyond
/// what the repository already does, so a use case here would be exactly the
/// one-line forward prohibition 8 forbids.
@injectable
class CategoryManagementBloc
    extends Bloc<CategoryManagementEvent, CategoryManagementState> {
  CategoryManagementBloc(this._repository)
    : super(const CategoryManagementState.loading()) {
    on<CategoryManagementOpened>(_onOpened);
    on<CategoryManagementCategoriesUpdated>(_onCategoriesUpdated);
    on<CategoryManagementCreateRequested>(_onCreateRequested);
    on<CategoryManagementRenameRequested>(_onRenameRequested);
    on<CategoryManagementReordered>(_onReordered);
  }

  final CatalogRepository _repository;

  StreamSubscription<List<Category>>? _subscription;

  Future<void> _onOpened(
    CategoryManagementOpened event,
    Emitter<CategoryManagementState> emit,
  ) async {
    await _subscription?.cancel();
    _subscription = _repository.watchCategories().listen(
      (categories) =>
          add(CategoryManagementEvent.categoriesUpdated(categories)),
    );
  }

  void _onCategoriesUpdated(
    CategoryManagementCategoriesUpdated event,
    Emitter<CategoryManagementState> emit,
  ) {
    emit(CategoryManagementState.ready(categories: event.categories));
  }

  Future<void> _onCreateRequested(
    CategoryManagementCreateRequested event,
    Emitter<CategoryManagementState> emit,
  ) async {
    final current = state;
    if (current is! CategoryManagementReady) return;

    // A blank name used to reach the database as-is (PR #1 review).
    final name = event.name.trim();
    if (name.isEmpty) {
      emit(
        current.copyWith(
          errorMessage: CatalogStrings.categoryValidationNameRequired,
        ),
      );
      return;
    }

    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    final category = Category(
      id: IdGenerator.newId(),
      name: name,
      sortOrder: current.categories.length,
      createdAt: now,
      updatedAt: now,
      deletedAt: null,
    );

    final result = await _repository.createCategory(category);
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

    final name = event.name.trim();
    if (name.isEmpty) {
      emit(
        current.copyWith(
          errorMessage: CatalogStrings.categoryValidationNameRequired,
        ),
      );
      return;
    }

    final result = await _repository.renameCategory(event.id, name);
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

    final result = await _repository.reorderCategories(event.orderedIds);
    if (result case Error(:final error)) {
      emit(current.copyWith(errorMessage: error.message));
    }
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}

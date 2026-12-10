import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/auth/permission.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/usecase/usecase.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/catalog/domain/repositories/catalog_repository.dart';

part 'reorder_categories_usecase.freezed.dart';

/// Saves the order she dragged the categories into.
///
/// Reserved for the administrator (BR-113). Not in the PR #5 review's list of
/// four; found while closing it.
@injectable
class ReorderCategoriesUseCase
    implements UseCase<void, ReorderCategoriesParams> {
  const ReorderCategoriesUseCase(this._repository, this._currentUser);

  final CatalogRepository _repository;
  final CurrentUser _currentUser;

  @override
  Future<Result<void, AppError>> call(ReorderCategoriesParams params) async {
    final refused = _currentUser.deny(
      Permission.editCatalog,
      context: 'ReorderCategoriesUseCase',
    );
    if (refused != null) return Error(refused);

    return _repository.reorderCategories(params.orderedIds);
  }
}

@freezed
sealed class ReorderCategoriesParams with _$ReorderCategoriesParams {
  const factory ReorderCategoriesParams({required List<String> orderedIds}) =
      _ReorderCategoriesParams;
}

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/auth/permission.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/usecase/usecase.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/category_name_rule.dart';

part 'rename_category_usecase.freezed.dart';

/// Renames a category. Checks who asks (BR-113, PR #5 review B1) and the name.
@injectable
class RenameCategoryUseCase implements UseCase<void, RenameCategoryParams> {
  const RenameCategoryUseCase(this._repository, this._currentUser);

  final CatalogRepository _repository;
  final CurrentUser _currentUser;

  static const String _context = 'RenameCategoryUseCase';

  @override
  Future<Result<void, AppError>> call(RenameCategoryParams params) async {
    final refused = _currentUser.deny(
      Permission.editCatalog,
      context: _context,
    );
    if (refused != null) return Error(refused);

    final checked = CategoryNameRule.check(params.name, context: _context);
    if (checked.error case final error?) return Error(error);

    return _repository.renameCategory(params.categoryId, checked.name!);
  }
}

@freezed
sealed class RenameCategoryParams with _$RenameCategoryParams {
  const factory RenameCategoryParams({
    required String categoryId,
    required String name,
  }) = _RenameCategoryParams;
}

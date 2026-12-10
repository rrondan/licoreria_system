import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/auth/permission.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/usecase/usecase.dart';
import 'package:licoreria_system/core/utils/id_generator.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/catalog/domain/entities/category.dart';
import 'package:licoreria_system/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/category_name_rule.dart';

part 'create_category_usecase.freezed.dart';

/// Adds a category at the end of the list, from category management.
///
/// Checks who asks (BR-113, PR #5 review B1) and the name, then builds the row
/// with a new id and timestamps — which the BLoC used to do itself.
@injectable
class CreateCategoryUseCase implements UseCase<Category, CreateCategoryParams> {
  const CreateCategoryUseCase(this._repository, this._currentUser);

  final CatalogRepository _repository;
  final CurrentUser _currentUser;

  static const String _context = 'CreateCategoryUseCase';

  @override
  Future<Result<Category, AppError>> call(CreateCategoryParams params) async {
    final refused = _currentUser.deny(
      Permission.editCatalog,
      context: _context,
    );
    if (refused != null) return Error(refused);

    final checked = CategoryNameRule.check(params.name, context: _context);
    if (checked.error case final error?) return Error(error);

    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    return _repository.createCategory(
      Category(
        id: IdGenerator.newId(),
        name: checked.name!,
        sortOrder: params.sortOrder,
        createdAt: now,
        updatedAt: now,
        deletedAt: null,
      ),
    );
  }
}

@freezed
sealed class CreateCategoryParams with _$CreateCategoryParams {
  const factory CreateCategoryParams({
    required String name,

    /// Where it goes: after the categories that exist.
    required int sortOrder,
  }) = _CreateCategoryParams;
}

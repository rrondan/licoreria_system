import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/auth/permission.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/usecase/usecase.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/catalog/domain/repositories/catalog_repository.dart';

part 'set_packaging_active_usecase.freezed.dart';

/// Deactivates or reactivates one packaging, from the product form. INV-01's
/// promotion of another default happens in the repository's transaction.
///
/// Reserved for the administrator (BR-113, ADR-0036 decision 2; PR #5 review
/// B1).
@injectable
class SetPackagingActiveUseCase
    implements UseCase<void, SetPackagingActiveParams> {
  const SetPackagingActiveUseCase(this._repository, this._currentUser);

  final CatalogRepository _repository;
  final CurrentUser _currentUser;

  @override
  Future<Result<void, AppError>> call(SetPackagingActiveParams params) async {
    final refused = _currentUser.deny(
      Permission.editCatalog,
      context: 'SetPackagingActiveUseCase',
    );
    if (refused != null) return Error(refused);

    return _repository.setPackagingActive(
      params.packagingId,
      isActive: params.isActive,
    );
  }
}

@freezed
sealed class SetPackagingActiveParams with _$SetPackagingActiveParams {
  const factory SetPackagingActiveParams({
    required String packagingId,
    required bool isActive,
  }) = _SetPackagingActiveParams;
}

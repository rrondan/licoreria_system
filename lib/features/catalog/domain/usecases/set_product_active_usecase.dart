import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/auth/permission.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/usecase/usecase.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/catalog/domain/repositories/catalog_repository.dart';

part 'set_product_active_usecase.freezed.dart';

/// Deactivates or reactivates a product — the catalog's "Desactivar" and bulk
/// load's undo.
///
/// Reserved for the administrator (BR-113, ADR-0036 decision 2). The buttons
/// are hidden from the assistant; this is the line behind them, for the day a
/// screen she can open offers the action anyway (PR #5 review B1).
@injectable
class SetProductActiveUseCase implements UseCase<void, SetProductActiveParams> {
  const SetProductActiveUseCase(this._repository, this._currentUser);

  final CatalogRepository _repository;
  final CurrentUser _currentUser;

  @override
  Future<Result<void, AppError>> call(SetProductActiveParams params) async {
    final refused = _currentUser.deny(
      Permission.editCatalog,
      context: 'SetProductActiveUseCase',
    );
    if (refused != null) return Error(refused);

    return _repository.setProductActive(
      params.productId,
      isActive: params.isActive,
    );
  }
}

@freezed
sealed class SetProductActiveParams with _$SetProductActiveParams {
  const factory SetProductActiveParams({
    required String productId,
    required bool isActive,
  }) = _SetProductActiveParams;
}

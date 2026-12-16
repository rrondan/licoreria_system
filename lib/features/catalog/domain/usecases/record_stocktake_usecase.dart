import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/auth/permission.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/usecase/usecase.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/domain/repositories/catalog_repository.dart';

part 'record_stocktake_usecase.freezed.dart';

/// The stocktake of one product: she says how many units there are, and the
/// stock becomes that (BR-65). Answers the difference recorded.
///
/// Reserved for the administrator (BR-113): a count can hide a shortfall. The
/// button is hidden from the assistant; this is the line behind it.
@injectable
class RecordStocktakeUseCase implements UseCase<int, RecordStocktakeParams> {
  const RecordStocktakeUseCase(this._repository, this._currentUser);

  /// The most units one count takes. The dialog's field reads it too.
  static const int maxCountedUnits = 99999;

  final CatalogRepository _repository;
  final CurrentUser _currentUser;

  @override
  Future<Result<int, AppError>> call(RecordStocktakeParams params) async {
    final refused = _currentUser.deny(
      Permission.editCatalog,
      context: 'RecordStocktakeUseCase',
    );
    if (refused != null) return Error(refused);

    if (params.countedUnits < 0 || params.countedUnits > maxCountedUnits) {
      return const Error(
        AppError.validation(
          message: CatalogStrings.validationCountInvalid,
          code: 'BR-65',
          context: 'RecordStocktakeUseCase',
        ),
      );
    }

    return _repository.recordStocktake(params.productId, params.countedUnits);
  }
}

@freezed
sealed class RecordStocktakeParams with _$RecordStocktakeParams {
  const factory RecordStocktakeParams({
    required String productId,
    required int countedUnits,
  }) = _RecordStocktakeParams;
}

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/boleta/boleta.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/usecase/usecase.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/sales/constants/sales_strings.dart';
import 'package:licoreria_system/features/sales/domain/repositories/sales_repository.dart';

part 'save_boleta_usecase.freezed.dart';

/// Records, corrects or takes off the Boleta of a sale already made, from the
/// Ventas tab (BR-41, decided 2026-12-11). Both roles may, on any sale of the
/// open session: it documents the sale and changes nothing in it (BR-110).
///
/// Somebody has to be signed in (BR-112). The rest is checked inside the
/// transaction, against the stored sale and the book.
@injectable
class SaveBoletaUseCase implements UseCase<void, SaveBoletaParams> {
  const SaveBoletaUseCase(this._repository, this._currentUser);

  final SalesRepository _repository;
  final CurrentUser _currentUser;

  @override
  Future<Result<void, AppError>> call(SaveBoletaParams params) async {
    if (_currentUser.value == null) {
      return const Error(
        AppError.business(
          message: SalesStrings.signInRequired,
          code: 'BR-112',
          context: 'SaveBoletaUseCase',
        ),
      );
    }
    return _repository.saveBoleta(saleId: params.saleId, boleta: params.boleta);
  }
}

@freezed
sealed class SaveBoletaParams with _$SaveBoletaParams {
  const factory SaveBoletaParams({
    required String saleId,

    /// `null` takes off the one it has.
    required Boleta? boleta,
  }) = _SaveBoletaParams;
}

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/usecase/usecase.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/users/domain/entities/admin_with_recovery_code.dart';
import 'package:licoreria_system/features/users/domain/repositories/users_repository.dart';
import 'package:licoreria_system/features/users/domain/usecases/user_input_rules.dart';

part 'recover_admin_pin_usecase.freezed.dart';

/// "Olvidé mi PIN" — BR-116.
///
/// The code is normalized before anything else, because she wrote it on paper
/// and will type it back with or without the dashes, in either case.
///
/// Like [CreateFirstAdminUseCase], this does not sign her in: the new code is
/// shown first.
@injectable
class RecoverAdminPinUseCase
    implements UseCase<AdminWithRecoveryCode, RecoverAdminPinParams> {
  const RecoverAdminPinUseCase(this._repository);

  final UsersRepository _repository;

  static const String _context = 'RecoverAdminPinUseCase';

  @override
  Future<Result<AdminWithRecoveryCode, AppError>> call(
    RecoverAdminPinParams params,
  ) async {
    final code = UserInputRules.normalizeRecoveryCode(params.recoveryCode);
    final invalid =
        UserInputRules.recoveryCode(code, context: _context) ??
        UserInputRules.pin(params.newPin, context: _context);
    if (invalid != null) return Error(invalid);

    return _repository.recoverAdminPin(
      recoveryCode: code,
      newPin: params.newPin,
    );
  }
}

@freezed
sealed class RecoverAdminPinParams with _$RecoverAdminPinParams {
  const factory RecoverAdminPinParams({
    required String recoveryCode,
    required String newPin,
  }) = _RecoverAdminPinParams;

  const RecoverAdminPinParams._();

  /// The code and the PIN stay out of logs (PR #5 review S9).
  @override
  String toString() =>
      'RecoverAdminPinParams(recoveryCode: ****, newPin: ****)';
}

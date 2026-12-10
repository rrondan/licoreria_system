import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/auth/permission.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/usecase/usecase.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/users/domain/repositories/users_repository.dart';
import 'package:licoreria_system/features/users/domain/usecases/user_input_rules.dart';

part 'change_pin_usecase.freezed.dart';

/// The administrator sets a new PIN for any user, herself included.
///
/// An assistant who forgets theirs asks her; there is no recovery code for an
/// assistant (INV-25), because this is the recovery path.
@injectable
class ChangePinUseCase implements UseCase<void, ChangePinParams> {
  const ChangePinUseCase(this._repository, this._currentUser);

  final UsersRepository _repository;
  final CurrentUser _currentUser;

  static const String _context = 'ChangePinUseCase';

  @override
  Future<Result<void, AppError>> call(ChangePinParams params) async {
    final refused =
        _currentUser.deny(Permission.manageUsers, context: _context) ??
        UserInputRules.pin(params.pin, context: _context);
    if (refused != null) return Error(refused);

    return _repository.changePin(userId: params.userId, pin: params.pin);
  }
}

@freezed
sealed class ChangePinParams with _$ChangePinParams {
  const factory ChangePinParams({required String userId, required String pin}) =
      _ChangePinParams;
}

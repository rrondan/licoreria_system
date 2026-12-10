import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/auth/permission.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/usecase/usecase.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/users/constants/users_strings.dart';
import 'package:licoreria_system/features/users/domain/repositories/users_repository.dart';
import 'package:licoreria_system/features/users/domain/usecases/user_input_rules.dart';

part 'change_pin_usecase.freezed.dart';

/// The administrator sets a new PIN for a user.
///
/// An assistant who forgets theirs asks her; there is no recovery code for an
/// assistant (INV-25), because this is the recovery path.
///
/// **An administrator's PIN asks for her current one first — BR-118**, decided
/// 2026-12-09 from the PR #5 review. Otherwise anyone at the counter while she
/// is away could set it and keep her access. A wrong current PIN counts towards
/// BR-117's wait, like any other.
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

    final target = await _repository.findUser(params.userId);
    switch (target) {
      case Error():
        return target;
      case Success(data: final user) when user.isAdmin:
        final currentPin = params.currentPin;
        if (currentPin == null || currentPin.isEmpty) {
          return const Error(
            AppError.validation(
              message: UsersStrings.currentPinRequired,
              code: 'BR-118',
              context: _context,
            ),
          );
        }
        final verified = await _repository.verifyPin(
          userId: user.id,
          pin: currentPin,
        );
        if (verified case Error()) return verified;
      case Success():
        break;
    }

    return _repository.changePin(userId: params.userId, pin: params.pin);
  }
}

@freezed
sealed class ChangePinParams with _$ChangePinParams {
  const ChangePinParams._();

  const factory ChangePinParams({
    required String userId,
    required String pin,

    /// The target administrator's PIN now — BR-118. `null` for an assistant.
    String? currentPin,
  }) = _ChangePinParams;

  /// PINs stay out of logs (PR #5 review S9).
  @override
  String toString() => 'ChangePinParams(userId: $userId, pin: ****)';
}

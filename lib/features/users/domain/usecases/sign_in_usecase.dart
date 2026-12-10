import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/auth/user.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/usecase/usecase.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/users/domain/repositories/users_repository.dart';
import 'package:licoreria_system/features/users/domain/usecases/start_session_usecase.dart';
import 'package:licoreria_system/features/users/domain/usecases/user_input_rules.dart';

part 'sign_in_usecase.freezed.dart';

/// Signs a user in with their PIN — BR-111, BR-117.
///
/// Checks the PIN's shape before spending a hash on it, has the repository
/// verify it (which counts wrong ones and enforces the wait), and hands the
/// verified user to [StartSessionUseCase].
@injectable
class SignInUseCase implements UseCase<User, SignInParams> {
  const SignInUseCase(this._repository, this._startSession);

  final UsersRepository _repository;
  final StartSessionUseCase _startSession;

  @override
  Future<Result<User, AppError>> call(SignInParams params) async {
    final invalid = UserInputRules.pin(params.pin, context: 'SignInUseCase');
    if (invalid != null) return Error(invalid);

    final verified = await _repository.verifyPin(
      userId: params.userId,
      pin: params.pin,
    );
    return switch (verified) {
      Success(:final data) => _startSession(data),
      Error() => verified,
    };
  }
}

@freezed
sealed class SignInParams with _$SignInParams {
  const SignInParams._();

  const factory SignInParams({required String userId, required String pin}) =
      _SignInParams;

  /// The PIN stays out of logs (PR #5 review S9).
  @override
  String toString() => 'SignInParams(userId: $userId, pin: ****)';
}

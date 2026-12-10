import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/auth/user.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/usecase/usecase.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/users/domain/repositories/users_repository.dart';
import 'package:licoreria_system/features/users/domain/usecases/user_input_rules.dart';

part 'sign_in_usecase.freezed.dart';

/// Signs a user in with their PIN — BR-111.
///
/// Orchestrates two things the repository cannot: checking the PIN's shape before
/// spending a hash on it, and making the verified user the [CurrentUser] that the
/// rest of the app reads.
@injectable
class SignInUseCase implements UseCase<User, SignInParams> {
  const SignInUseCase(this._repository, this._currentUser);

  final UsersRepository _repository;
  final CurrentUser _currentUser;

  @override
  Future<Result<User, AppError>> call(SignInParams params) async {
    final invalid = UserInputRules.pin(params.pin, context: 'SignInUseCase');
    if (invalid != null) return Error(invalid);

    final result = await _repository.verifyPin(
      userId: params.userId,
      pin: params.pin,
    );
    if (result case Success(:final data)) _currentUser.signIn(data);
    return result;
  }
}

@freezed
sealed class SignInParams with _$SignInParams {
  const factory SignInParams({required String userId, required String pin}) =
      _SignInParams;
}

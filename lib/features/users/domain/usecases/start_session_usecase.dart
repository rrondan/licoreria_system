import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/auth/user.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/usecase/usecase.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/users/constants/users_strings.dart';

/// Makes [User] the one at the counter — the **only** way into [CurrentUser]
/// (PR #5 review S5).
///
/// Three paths end in a signed-in user: the PIN, the first administrator once
/// she has written her code down, and a recovered PIN. They used to call
/// `CurrentUser.signIn` from a use case and two BLoCs; a rule added to signing
/// in had two places to be forgotten. Now each path proves who it is in its own
/// way and then comes here.
///
/// Signing out stays a direct `CurrentUser.signOut()` from the user menu: it
/// has no rule, and a use case around it would only forward (prohibition 8).
@injectable
class StartSessionUseCase implements UseCase<User, User> {
  const StartSessionUseCase(this._currentUser);

  final CurrentUser _currentUser;

  @override
  Future<Result<User, AppError>> call(User user) async {
    if (!user.isActive) {
      return const Error(
        AppError.business(
          message: UsersStrings.userInactive,
          code: 'BR-111',
          context: 'StartSessionUseCase',
        ),
      );
    }
    _currentUser.signIn(user);
    return Success(user);
  }
}

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/auth/permission.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/usecase/usecase.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/users/constants/users_strings.dart';
import 'package:licoreria_system/features/users/domain/repositories/users_repository.dart';

part 'set_user_active_usecase.freezed.dart';

/// Deactivates or reactivates a user. Someone who leaves is deactivated, never
/// deleted: their sales keep pointing at them.
///
/// Two refusals live here and a third below: only the administrator may do it,
/// and nobody deactivates themselves — they would stay signed in as a user who can
/// no longer sign in. The repository adds INV-24, the last active administrator,
/// because only a transaction can see the whole table at once.
@injectable
class SetUserActiveUseCase implements UseCase<void, SetUserActiveParams> {
  const SetUserActiveUseCase(this._repository, this._currentUser);

  final UsersRepository _repository;
  final CurrentUser _currentUser;

  static const String _context = 'SetUserActiveUseCase';

  @override
  Future<Result<void, AppError>> call(SetUserActiveParams params) async {
    final denied = _currentUser.deny(Permission.manageUsers, context: _context);
    if (denied != null) return Error(denied);

    if (!params.isActive && params.userId == _currentUser.value?.id) {
      return const Error(
        AppError.business(
          message: UsersStrings.cannotDeactivateYourself,
          code: 'self',
          context: _context,
        ),
      );
    }

    return _repository.setUserActive(
      userId: params.userId,
      isActive: params.isActive,
    );
  }
}

@freezed
sealed class SetUserActiveParams with _$SetUserActiveParams {
  const factory SetUserActiveParams({
    required String userId,
    required bool isActive,
  }) = _SetUserActiveParams;
}

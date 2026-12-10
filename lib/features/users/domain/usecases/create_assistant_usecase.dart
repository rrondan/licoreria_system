import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/auth/permission.dart';
import 'package:licoreria_system/core/auth/user.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/usecase/usecase.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/users/domain/repositories/users_repository.dart';
import 'package:licoreria_system/features/users/domain/usecases/user_input_rules.dart';

part 'create_assistant_usecase.freezed.dart';

/// The administrator adds whoever helps at the counter — ADR-0036, BR-110.
///
/// PINs are not unique, and nothing here checks whether one is taken: sign-in
/// picks the user before the PIN, and saying "that PIN is in use" would reveal
/// someone else's (decided 2026-12-09).
@injectable
class CreateAssistantUseCase implements UseCase<User, CreateAssistantParams> {
  const CreateAssistantUseCase(this._repository, this._currentUser);

  final UsersRepository _repository;
  final CurrentUser _currentUser;

  static const String _context = 'CreateAssistantUseCase';

  @override
  Future<Result<User, AppError>> call(CreateAssistantParams params) async {
    final refused =
        _currentUser.deny(Permission.manageUsers, context: _context) ??
        UserInputRules.name(params.name, context: _context) ??
        UserInputRules.pin(params.pin, context: _context);
    if (refused != null) return Error(refused);

    return _repository.createAssistant(
      name: params.name.trim(),
      pin: params.pin,
    );
  }
}

@freezed
sealed class CreateAssistantParams with _$CreateAssistantParams {
  const factory CreateAssistantParams({
    required String name,
    required String pin,
  }) = _CreateAssistantParams;

  const CreateAssistantParams._();

  /// The PIN stays out of logs (PR #5 review S9).
  @override
  String toString() => 'CreateAssistantParams(name: $name, pin: ****)';
}

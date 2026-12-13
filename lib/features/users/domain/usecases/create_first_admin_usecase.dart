import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/auth/user.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/usecase/usecase.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/users/domain/entities/first_admin_draft.dart';
import 'package:licoreria_system/features/users/domain/repositories/users_repository.dart';
import 'package:licoreria_system/features/users/domain/usecases/user_input_rules.dart';

/// Creates the shopkeeper's user the first time the app opens — ADR-0036,
/// BR-116 — once she has written down the recovery code of the draft.
///
/// No permission check, because nobody can be signed in yet: the guard is the
/// repository's refusal when any user already exists, which is also what keeps
/// this screen from being a way to mint a second administrator later.
///
/// It does **not** sign her in: `StartSessionUseCase` is the only way in.
@injectable
class CreateFirstAdminUseCase implements UseCase<User, FirstAdminDraft> {
  const CreateFirstAdminUseCase(this._repository);

  final UsersRepository _repository;

  static const String _context = 'CreateFirstAdminUseCase';

  @override
  Future<Result<User, AppError>> call(FirstAdminDraft draft) async {
    // Stored without the dashes she reads it with, as a typed one is compared.
    final code = UserInputRules.normalizeRecoveryCode(draft.recoveryCode);
    final invalid =
        UserInputRules.name(draft.name, context: _context) ??
        UserInputRules.pin(draft.pin, context: _context) ??
        UserInputRules.recoveryCode(code, context: _context);
    if (invalid != null) return Error(invalid);

    return _repository.createFirstAdmin(
      name: draft.name.trim(),
      pin: draft.pin,
      recoveryCode: code,
    );
  }
}

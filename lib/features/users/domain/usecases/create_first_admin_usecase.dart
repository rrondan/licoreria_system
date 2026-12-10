import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/usecase/usecase.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/users/domain/entities/admin_with_recovery_code.dart';
import 'package:licoreria_system/features/users/domain/repositories/users_repository.dart';
import 'package:licoreria_system/features/users/domain/usecases/user_input_rules.dart';

part 'create_first_admin_usecase.freezed.dart';

/// Creates the shopkeeper's user the first time the app opens — ADR-0036, BR-116.
///
/// No permission check, because nobody can be signed in yet: the guard is the
/// repository's refusal when any user already exists, which is also what keeps
/// this screen from being a way to mint a second administrator later.
///
/// It does **not** sign her in. The recovery code is shown first, and signing in
/// waits until she says she wrote it down — otherwise the code would be one click
/// away from never being seen.
@injectable
class CreateFirstAdminUseCase
    implements UseCase<AdminWithRecoveryCode, CreateFirstAdminParams> {
  const CreateFirstAdminUseCase(this._repository);

  final UsersRepository _repository;

  static const String _context = 'CreateFirstAdminUseCase';

  @override
  Future<Result<AdminWithRecoveryCode, AppError>> call(
    CreateFirstAdminParams params,
  ) async {
    final invalid =
        UserInputRules.name(params.name, context: _context) ??
        UserInputRules.pin(params.pin, context: _context);
    if (invalid != null) return Error(invalid);

    return _repository.createFirstAdmin(
      name: params.name.trim(),
      pin: params.pin,
    );
  }
}

@freezed
sealed class CreateFirstAdminParams with _$CreateFirstAdminParams {
  const factory CreateFirstAdminParams({
    required String name,
    required String pin,
  }) = _CreateFirstAdminParams;

  const CreateFirstAdminParams._();

  /// The PIN stays out of logs (PR #5 review S9).
  @override
  String toString() => 'CreateFirstAdminParams(name: $name, pin: ****)';
}

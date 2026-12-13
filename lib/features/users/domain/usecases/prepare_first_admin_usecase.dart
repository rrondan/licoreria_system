import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/usecase/usecase.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/users/domain/entities/first_admin_draft.dart';
import 'package:licoreria_system/features/users/domain/repositories/users_repository.dart';
import 'package:licoreria_system/features/users/domain/usecases/user_input_rules.dart';

part 'prepare_first_admin_usecase.freezed.dart';

/// Checks the first administrator's name and PIN and issues her recovery code,
/// **without saving anything** — BR-116. `CreateFirstAdminUseCase` saves her
/// once the code is on paper.
@injectable
class PrepareFirstAdminUseCase
    implements UseCase<FirstAdminDraft, PrepareFirstAdminParams> {
  const PrepareFirstAdminUseCase(this._repository);

  final UsersRepository _repository;

  static const String _context = 'PrepareFirstAdminUseCase';

  @override
  Future<Result<FirstAdminDraft, AppError>> call(
    PrepareFirstAdminParams params,
  ) async {
    final invalid =
        UserInputRules.name(params.name, context: _context) ??
        UserInputRules.pin(params.pin, context: _context);
    if (invalid != null) return Error(invalid);

    final issued = await _repository.issueFirstRecoveryCode();
    return issued.map(
      (code) => FirstAdminDraft(
        name: params.name.trim(),
        pin: params.pin,
        recoveryCode: code,
      ),
    );
  }
}

@freezed
sealed class PrepareFirstAdminParams with _$PrepareFirstAdminParams {
  const factory PrepareFirstAdminParams({
    required String name,
    required String pin,
  }) = _PrepareFirstAdminParams;

  const PrepareFirstAdminParams._();

  /// The PIN stays out of logs (PR #5 review S9).
  @override
  String toString() => 'PrepareFirstAdminParams(name: $name, pin: ****)';
}

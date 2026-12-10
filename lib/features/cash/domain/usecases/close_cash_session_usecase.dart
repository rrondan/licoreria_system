import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/usecase/usecase.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_session.dart';
import 'package:licoreria_system/features/cash/domain/repositories/cash_repository.dart';
import 'package:licoreria_system/features/cash/domain/usecases/cash_input_rules.dart';

part 'close_cash_session_usecase.freezed.dart';

/// Closes the session with what she counted — F6, BR-72, BR-78.
///
/// The variance is never corrected: it is stored as `counted − expected`,
/// with her note if she wrote one. Either role may close (BR-110), and the
/// session records who did (BR-112).
@injectable
class CloseCashSessionUseCase
    implements UseCase<CashSession, CloseCashSessionParams> {
  const CloseCashSessionUseCase(this._repository, this._currentUser);

  final CashRepository _repository;
  final CurrentUser _currentUser;

  static const String _context = 'CloseCashSessionUseCase';

  @override
  Future<Result<CashSession, AppError>> call(
    CloseCashSessionParams params,
  ) async {
    final who = CashInputRules.signedInUser(_currentUser, context: _context);
    if (who.error case final error?) return Error(error);

    final invalid = CashInputRules.notNegative(
      params.countedAmount,
      context: _context,
    );
    if (invalid != null) return Error(invalid);

    final notes = params.notes?.trim();
    return _repository.closeSession(
      countedAmount: params.countedAmount,
      notes: notes == null || notes.isEmpty ? null : notes,
      userId: who.userId!,
    );
  }
}

@freezed
sealed class CloseCashSessionParams with _$CloseCashSessionParams {
  const factory CloseCashSessionParams({
    /// Céntimos, the one total she counted (BR-78).
    required int countedAmount,
    String? notes,
  }) = _CloseCashSessionParams;
}

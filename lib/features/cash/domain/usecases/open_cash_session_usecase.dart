import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/usecase/usecase.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_session.dart';
import 'package:licoreria_system/features/cash/domain/repositories/cash_repository.dart';
import 'package:licoreria_system/features/cash/domain/usecases/cash_input_rules.dart';

part 'open_cash_session_usecase.freezed.dart';

/// Opens the cash session with the opening float — F6, BR-70.
///
/// Either role may open it (BR-110), and the session records who did (BR-112).
/// A second open session is refused by the datasource and by INV-15's index.
@injectable
class OpenCashSessionUseCase
    implements UseCase<CashSession, OpenCashSessionParams> {
  const OpenCashSessionUseCase(this._repository, this._currentUser);

  final CashRepository _repository;
  final CurrentUser _currentUser;

  static const String _context = 'OpenCashSessionUseCase';

  @override
  Future<Result<CashSession, AppError>> call(
    OpenCashSessionParams params,
  ) async {
    final who = CashInputRules.signedInUser(_currentUser, context: _context);
    if (who.error case final error?) return Error(error);

    final invalid = CashInputRules.positive(
      params.openingFloat,
      context: _context,
    );
    if (invalid != null) return Error(invalid);

    return _repository.openSession(
      openingFloat: params.openingFloat,
      userId: who.userId!,
    );
  }
}

@freezed
sealed class OpenCashSessionParams with _$OpenCashSessionParams {
  /// [openingFloat] in céntimos, more than zero (BR-70, decided 2026-12-10).
  const factory OpenCashSessionParams({required int openingFloat}) =
      _OpenCashSessionParams;
}

import 'dart:async';

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/boleta/boleta.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/printing/receipt_printing.dart';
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
/// session records who did (BR-112). Then the closing summary prints (BR-74).
@injectable
class CloseCashSessionUseCase
    implements UseCase<CashSession, CloseCashSessionParams> {
  const CloseCashSessionUseCase(
    this._repository,
    this._currentUser,
    this._printing,
  );

  final CashRepository _repository;
  final CurrentUser _currentUser;
  final ReceiptPrinting _printing;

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
    final result = await _repository.closeSession(
      countedAmount: params.countedAmount,
      notes: notes == null || notes.isEmpty ? null : notes,
      userId: who.userId!,
      consolidatedBoleta: params.consolidatedBoleta,
    );
    // F6 step 6, after the commit and never awaited, as a sale's receipt: a
    // printer out of paper does not hold the close up (BR-90).
    if (result case Success(:final data)) {
      unawaited(_printing.printSessionClose(data.id));
    }
    return result;
  }
}

@freezed
sealed class CloseCashSessionParams with _$CloseCashSessionParams {
  const factory CloseCashSessionParams({
    /// Céntimos, the one total she counted (BR-78).
    required int countedAmount,
    String? notes,

    /// The day's consolidated Boleta, if she filled it in (BR-43).
    Boleta? consolidatedBoleta,
  }) = _CloseCashSessionParams;
}

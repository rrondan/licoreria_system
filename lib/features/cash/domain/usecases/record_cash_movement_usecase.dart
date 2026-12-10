import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/usecase/usecase.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_movement.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_movement_type.dart';
import 'package:licoreria_system/features/cash/domain/repositories/cash_repository.dart';
import 'package:licoreria_system/features/cash/domain/usecases/cash_input_rules.dart';

part 'record_cash_movement_usecase.freezed.dart';

/// A withdrawal or a cash deposit typed from the cash screen — BR-73, BR-77.
///
/// She types the amount as a positive number; the sign comes from the kind of
/// movement, here, so the screen never has to know that a withdrawal is stored
/// negative. Either role may record one (BR-110).
@injectable
class RecordCashMovementUseCase
    implements UseCase<CashMovement, RecordCashMovementParams> {
  const RecordCashMovementUseCase(this._repository, this._currentUser);

  final CashRepository _repository;
  final CurrentUser _currentUser;

  static const String _context = 'RecordCashMovementUseCase';

  @override
  Future<Result<CashMovement, AppError>> call(
    RecordCashMovementParams params,
  ) async {
    assert(
      CashMovementType.manual.contains(params.type),
      '${params.type} is written by its own operation, not by hand',
    );
    final who = CashInputRules.signedInUser(_currentUser, context: _context);
    if (who.error case final error?) return Error(error);

    final invalid =
        CashInputRules.positive(params.amount, context: _context) ??
        CashInputRules.reason(params.reason, context: _context);
    if (invalid != null) return Error(invalid);

    return _repository.recordMovement(
      type: params.type,
      amount: params.type == CashMovementType.withdrawal
          ? -params.amount
          : params.amount,
      reason: params.reason.trim(),
      userId: who.userId!,
      allowOverdraw: params.allowOverdraw,
    );
  }
}

@freezed
sealed class RecordCashMovementParams with _$RecordCashMovementParams {
  const factory RecordCashMovementParams({
    /// [CashMovementType.withdrawal] or [CashMovementType.cashDeposit].
    required CashMovementType type,

    /// Céntimos, positive, as she typed it.
    required int amount,
    required String reason,

    /// She confirmed a withdrawal larger than the expected cash (BR-77).
    @Default(false) bool allowOverdraw,
  }) = _RecordCashMovementParams;
}

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/auth/permission.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/usecase/usecase.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/customers/domain/repositories/customers_repository.dart';
import 'package:licoreria_system/features/customers/domain/usecases/customer_input_rules.dart';

part 'void_tab_movement_usecase.freezed.dart';

/// Voids a tab payment recorded by mistake (BR-83) or what was owed before
/// (BR-84), with a reason.
///
/// Who is voiding and what their role allows comes from here; everything about
/// the movement itself is checked inside the transaction, against the stored
/// row, as a sale's void is.
@injectable
class VoidTabMovementUseCase implements UseCase<void, VoidTabMovementParams> {
  const VoidTabMovementUseCase(this._repository, this._currentUser);

  final CustomersRepository _repository;
  final CurrentUser _currentUser;

  static const String _context = 'VoidTabMovementUseCase';

  @override
  Future<Result<void, AppError>> call(VoidTabMovementParams params) async {
    final who = CustomerInputRules.signedInUser(
      _currentUser,
      context: _context,
    );
    final refusal =
        who.error ??
        CustomerInputRules.reason(params.reason, context: _context);
    if (refusal != null) return Error(refusal);
    return _repository.voidMovement(
      movementId: params.movementId,
      reason: params.reason.trim(),
      userId: who.userId!,
      mayVoidOthers: _currentUser.can(Permission.voidOthersTabPayments),
      mayManageCustomers: _currentUser.can(Permission.manageCustomers),
      allowOverdraw: params.allowOverdraw,
    );
  }
}

@freezed
sealed class VoidTabMovementParams with _$VoidTabMovementParams {
  const factory VoidTabMovementParams({
    required String movementId,
    required String reason,

    /// She confirmed giving back more cash than the drawer should hold
    /// (BR-77).
    required bool allowOverdraw,
  }) = _VoidTabMovementParams;
}

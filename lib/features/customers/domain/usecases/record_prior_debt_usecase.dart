import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/auth/permission.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/usecase/usecase.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/customers/domain/repositories/customers_repository.dart';
import 'package:licoreria_system/features/customers/domain/usecases/customer_input_rules.dart';

part 'record_prior_debt_usecase.freezed.dart';

/// Records what a customer owed before the system, with where it comes from —
/// BR-84. Only the administrator.
@injectable
class RecordPriorDebtUseCase implements UseCase<void, RecordPriorDebtParams> {
  const RecordPriorDebtUseCase(this._repository, this._currentUser);

  final CustomersRepository _repository;
  final CurrentUser _currentUser;

  static const String _context = 'RecordPriorDebtUseCase';

  @override
  Future<Result<void, AppError>> call(RecordPriorDebtParams params) async {
    final who = CustomerInputRules.signedInUser(
      _currentUser,
      context: _context,
    );
    final refusal =
        who.error ??
        _currentUser.deny(Permission.manageCustomers, context: _context) ??
        CustomerInputRules.positive(params.amount, context: _context) ??
        CustomerInputRules.note(params.notes, context: _context);
    if (refusal != null) return Error(refusal);
    return _repository.recordPriorDebt(
      customerId: params.customerId,
      amount: params.amount,
      notes: params.notes.trim(),
      userId: who.userId!,
    );
  }
}

@freezed
sealed class RecordPriorDebtParams with _$RecordPriorDebtParams {
  const factory RecordPriorDebtParams({
    required String customerId,

    /// Céntimos, positive.
    required int amount,
    required String notes,
  }) = _RecordPriorDebtParams;
}

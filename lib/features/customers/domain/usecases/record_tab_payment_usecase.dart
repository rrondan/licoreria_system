import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/payments/payment_method.dart';
import 'package:licoreria_system/core/usecase/usecase.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/customers/constants/customers_strings.dart';
import 'package:licoreria_system/features/customers/domain/repositories/customers_repository.dart';
import 'package:licoreria_system/features/customers/domain/usecases/customer_input_rules.dart';

part 'record_tab_payment_usecase.freezed.dart';

/// Takes what a customer pays of their tab — BR-83. Either role may (BR-110);
/// who took it is recorded (BR-112).
///
/// What they owe and the open session are checked inside the transaction, by
/// the datasource.
@injectable
class RecordTabPaymentUseCase implements UseCase<void, RecordTabPaymentParams> {
  const RecordTabPaymentUseCase(this._repository, this._currentUser);

  final CustomersRepository _repository;
  final CurrentUser _currentUser;

  static const String _context = 'RecordTabPaymentUseCase';

  @override
  Future<Result<void, AppError>> call(RecordTabPaymentParams params) async {
    final who = CustomerInputRules.signedInUser(
      _currentUser,
      context: _context,
    );
    final refusal =
        who.error ??
        CustomerInputRules.positive(params.amount, context: _context);
    if (refusal != null) return Error(refusal);
    if (!PaymentMethod.settling.contains(params.method)) {
      return const Error(
        AppError.validation(
          message: CustomersStrings.methodInvalid,
          code: 'method',
          context: _context,
        ),
      );
    }
    return _repository.recordPayment(
      customerId: params.customerId,
      amount: params.amount,
      method: params.method,
      userId: who.userId!,
    );
  }
}

@freezed
sealed class RecordTabPaymentParams with _$RecordTabPaymentParams {
  const factory RecordTabPaymentParams({
    required String customerId,

    /// Céntimos, positive.
    required int amount,

    /// One of [PaymentMethod.settling].
    required PaymentMethod method,
  }) = _RecordTabPaymentParams;
}

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/auth/permission.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/usecase/usecase.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/customers/constants/customers_strings.dart';
import 'package:licoreria_system/features/customers/domain/entities/customer.dart';
import 'package:licoreria_system/features/customers/domain/repositories/customers_repository.dart';
import 'package:licoreria_system/features/customers/domain/usecases/customer_input_rules.dart';

part 'save_customer_usecase.freezed.dart';

/// Registers a customer or edits one: the name, the phone, whether they may
/// take a tab and its limit — BR-80, BR-82. Only the administrator.
@injectable
class SaveCustomerUseCase implements UseCase<Customer, SaveCustomerParams> {
  const SaveCustomerUseCase(this._repository, this._currentUser);

  final CustomersRepository _repository;
  final CurrentUser _currentUser;

  static const String _context = 'SaveCustomerUseCase';

  @override
  Future<Result<Customer, AppError>> call(SaveCustomerParams params) async {
    final refusal =
        _currentUser.deny(Permission.manageCustomers, context: _context) ??
        CustomerInputRules.name(params.name, context: _context);
    if (refusal != null) return Error(refusal);
    if (params.creditLimit < 0) {
      return const Error(
        AppError.validation(
          message: CustomersStrings.amountInvalid,
          code: 'creditLimit',
          context: _context,
        ),
      );
    }
    return _repository.saveCustomer(
      id: params.id,
      name: params.name.trim(),
      phone: CustomerInputRules.optional(params.phone),
      tabEnabled: params.tabEnabled,
      creditLimit: params.creditLimit,
      notes: CustomerInputRules.optional(params.notes),
    );
  }
}

@freezed
sealed class SaveCustomerParams with _$SaveCustomerParams {
  const factory SaveCustomerParams({
    /// `null` registers a new one.
    required String? id,
    required String name,
    required String phone,
    required bool tabEnabled,

    /// Céntimos, `0` for none.
    required int creditLimit,
    required String notes,
  }) = _SaveCustomerParams;
}

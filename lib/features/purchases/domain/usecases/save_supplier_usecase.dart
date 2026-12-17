import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/auth/permission.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/usecase/usecase.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/purchases/domain/entities/supplier.dart';
import 'package:licoreria_system/features/purchases/domain/repositories/suppliers_repository.dart';
import 'package:licoreria_system/features/purchases/domain/usecases/supplier_input_rules.dart';

part 'save_supplier_usecase.freezed.dart';

/// Registers a supplier or edits one: the name, the RUC, the phone and a note
/// — BR-127. Only the administrator. Returns the supplier saved, so the
/// purchase can choose it before the list shows it.
@injectable
class SaveSupplierUseCase implements UseCase<Supplier, SaveSupplierParams> {
  const SaveSupplierUseCase(this._repository, this._currentUser);

  final SuppliersRepository _repository;
  final CurrentUser _currentUser;

  static const String _context = 'SaveSupplierUseCase';

  @override
  Future<Result<Supplier, AppError>> call(SaveSupplierParams params) async {
    final refusal =
        _currentUser.deny(Permission.manageSuppliers, context: _context) ??
        SupplierInputRules.name(params.name, context: _context) ??
        SupplierInputRules.ruc(params.ruc, context: _context);
    if (refusal != null) return Error(refusal);
    return _repository.saveSupplier(
      id: params.id,
      name: params.name.trim(),
      ruc: SupplierInputRules.optional(params.ruc),
      phone: SupplierInputRules.optional(params.phone),
      notes: SupplierInputRules.optional(params.notes),
    );
  }
}

/// What she typed in the supplier dialog.
@freezed
sealed class SaveSupplierParams with _$SaveSupplierParams {
  const factory SaveSupplierParams({
    /// `null` registers a new one.
    required String? id,
    required String name,
    required String ruc,
    required String phone,
    required String notes,
  }) = _SaveSupplierParams;
}

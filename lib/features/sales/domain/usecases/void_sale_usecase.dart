import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/auth/permission.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/usecase/usecase.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/sales/constants/sales_strings.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale.dart';
import 'package:licoreria_system/features/sales/domain/repositories/sales_repository.dart';

part 'void_sale_usecase.freezed.dart';

/// Voids a sale of the open session — F7, BR-24.
///
/// Checked here, before the transaction: someone is signed in (BR-112), the
/// sale is not voided already, there is a reason (INV-13), and the user may
/// void it — their own, or anyone's for an administrator (BR-110). What
/// depends on the moment — the open session, its business day, the cash in
/// the drawer — is checked inside the transaction, by the datasource.
@injectable
class VoidSaleUseCase implements UseCase<void, VoidSaleParams> {
  const VoidSaleUseCase(this._repository, this._currentUser);

  final SalesRepository _repository;
  final CurrentUser _currentUser;

  static const String _context = 'VoidSaleUseCase';

  @override
  Future<Result<void, AppError>> call(VoidSaleParams params) async {
    final user = _currentUser.value;
    if (user == null) {
      return const Error(
        AppError.business(
          message: SalesStrings.signInRequired,
          code: 'BR-112',
          context: _context,
        ),
      );
    }
    final sale = params.sale;
    if (sale.isVoided) {
      return Error(
        AppError.business(
          message: AppStrings.replace(SalesStrings.alreadyVoided, {
            'number': '${sale.receiptNumber}',
          }),
          code: 'BR-24',
          context: _context,
        ),
      );
    }
    if (!canVoid(sale, _currentUser)) {
      return const Error(
        AppError.business(
          message: SalesStrings.cannotVoidOthers,
          code: 'BR-110',
          context: _context,
        ),
      );
    }
    final reason = params.reason.trim();
    if (reason.isEmpty) {
      return const Error(
        AppError.validation(
          message: SalesStrings.voidReasonRequired,
          code: 'INV-13',
          context: _context,
        ),
      );
    }
    return _repository.voidSale(
      saleId: sale.id,
      reason: reason,
      userId: user.id,
      allowOverdraw: params.allowOverdraw,
    );
  }

  /// BR-110: whether the signed-in user may void [sale] — their own, or any
  /// for an administrator. The list uses it to show the button or say why
  /// not, so the screen and this check never disagree.
  static bool canVoid(Sale sale, CurrentUser currentUser) {
    final user = currentUser.value;
    if (user == null) return false;
    return sale.userId == user.id ||
        currentUser.can(Permission.voidOthersSales);
  }
}

@freezed
sealed class VoidSaleParams with _$VoidSaleParams {
  const factory VoidSaleParams({
    required Sale sale,
    required String reason,

    /// She confirmed a cash refund larger than the expected cash (BR-77, as
    /// for a withdrawal).
    required bool allowOverdraw,
  }) = _VoidSaleParams;
}

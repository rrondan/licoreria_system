import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/auth/permission.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/usecase/usecase.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/sales/constants/sales_strings.dart';
import 'package:licoreria_system/features/sales/domain/repositories/sales_repository.dart';

part 'void_sale_usecase.freezed.dart';

/// Voids a sale of the open session — F7, BR-24.
///
/// Who is voiding comes from here: the signed-in user (BR-112) and whether
/// their role may void someone else's sale (BR-110). The reason is trimmed
/// and must not be blank (INV-13).
///
/// Everything about the sale itself — whose it is, whether it is voided
/// already, a tab part, the open session, its business day, the cash in the
/// drawer — is checked inside the transaction, against the stored rows (PR
/// #11 review, suggestion 3): nothing a caller passes in can stand for them.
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
      saleId: params.saleId,
      reason: reason,
      userId: user.id,
      mayVoidOthers: _currentUser.can(Permission.voidOthersSales),
      allowOverdraw: params.allowOverdraw,
    );
  }
}

@freezed
sealed class VoidSaleParams with _$VoidSaleParams {
  const factory VoidSaleParams({
    required String saleId,
    required String reason,

    /// She confirmed a cash refund larger than the expected cash (BR-77, as
    /// for a withdrawal).
    required bool allowOverdraw,
  }) = _VoidSaleParams;
}

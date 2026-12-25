import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/auth/permission.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/inventory/stock_exit_type.dart';
import 'package:licoreria_system/core/license/license_status.dart';
import 'package:licoreria_system/core/license/licensing.dart';
import 'package:licoreria_system/core/usecase/usecase.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/stock_exit_rules.dart';

part 'record_stock_exit_usecase.freezed.dart';

/// Merchandise of one product that left without a sale: shrinkage, own use or
/// an external withdrawal (BR-62, BR-63). Answers the product's stock after it.
///
/// Reserved for the administrator (BR-113): an exit can hide a shortfall. The
/// button is hidden from the assistant; this is the line behind it.
///
/// What was paid for an external withdrawal needs a license for this PC, as a
/// sale does (BR-128). With nothing paid, no exit does.
@injectable
class RecordStockExitUseCase implements UseCase<int, RecordStockExitParams> {
  const RecordStockExitUseCase(
    this._repository,
    this._currentUser,
    this._licensing,
  );

  final CatalogRepository _repository;
  final CurrentUser _currentUser;
  final Licensing _licensing;

  static const String _context = 'RecordStockExitUseCase';

  @override
  Future<Result<int, AppError>> call(RecordStockExitParams params) async {
    final refused = _currentUser.deny(
      Permission.editCatalog,
      context: _context,
    );
    if (refused != null) return Error(refused);

    // Only an external withdrawal is paid for (BR-63).
    final amount = params.type == StockExitType.externalWithdrawal
        ? params.amount
        : null;
    final invalid =
        StockExitRules.units(params.units, context: _context) ??
        StockExitRules.reason(params.reason, context: _context) ??
        (amount == null
            ? null
            : StockExitRules.amount(amount, context: _context));
    if (invalid != null) return Error(invalid);

    if (amount != null) {
      final unlicensed = _refusalFor(await _licensing.check());
      if (unlicensed != null) return Error(unlicensed);
    }

    return _repository.recordStockExit(
      productId: params.productId,
      type: params.type,
      units: params.units,
      reason: params.reason.trim(),
      amount: amount,
      userId: _currentUser.value!.id,
    );
  }

  /// Why the license does not let it take money, or `null` when it does.
  static AppError? _refusalFor(LicenseStatus status) {
    final message = switch (status) {
      LicenseNone() ||
      LicenseExpired() => CatalogStrings.stockExitLicenseMissing,
      LicenseClockBehind() => CatalogStrings.stockExitClockBehind,
      LicenseUnreadable() => CatalogStrings.stockExitLicenseUnreadable,
      LicenseNotRequired() ||
      LicenseActive() ||
      LicenseExpiring() ||
      LicenseGrace() => null,
    };
    if (message == null) return null;
    return AppError.business(
      message: message,
      code: 'BR-128',
      context: _context,
    );
  }
}

@freezed
sealed class RecordStockExitParams with _$RecordStockExitParams {
  const factory RecordStockExitParams({
    required String productId,
    required StockExitType type,

    /// Base units, positive: the movement is stored negative.
    required int units,
    required String reason,

    /// Céntimos paid in cash for an external withdrawal. `null` is nothing.
    required int? amount,
  }) = _RecordStockExitParams;
}

import 'dart:async';

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/boleta/boleta.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/constants/tab_strings.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/license/license_status.dart';
import 'package:licoreria_system/core/license/licensing.dart';
import 'package:licoreria_system/core/payments/payment_method.dart';
import 'package:licoreria_system/core/printing/receipt_printing.dart';
import 'package:licoreria_system/core/usecase/usecase.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/sales/constants/sales_strings.dart';
import 'package:licoreria_system/features/sales/domain/entities/cart.dart';
import 'package:licoreria_system/features/sales/domain/entities/cart_line.dart';
import 'package:licoreria_system/features/sales/domain/entities/recorded_sale.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_payment.dart';
import 'package:licoreria_system/features/sales/domain/repositories/sales_repository.dart';

part 'record_sale_usecase.freezed.dart';

/// Checks a sale before it reaches the transaction — BR-21's "validate".
///
/// What it refuses never gets as far as the database: an empty cart, a line
/// with no quantity, more empties than the line carries (BR-33),
/// payments that do not add up to the total exactly (BR-22, INV-10), and a tab
/// part with no customer (INV-23). Both roles sell, on the tab too (BR-110);
/// who did it is recorded (BR-112).
///
/// Selling needs a license for this PC, checked last, so that a sale that could
/// not be recorded anyway says its own reason (BR-128).
///
/// What depends on the moment — an open session of today (BR-20, BR-76), the
/// next receipt number (BR-25), the Boleta against the book and the
/// thresholds (BR-41, INV-14), and whether the customer may take a charge
/// (BR-80) — is checked inside the transaction, by the datasource.
@injectable
class RecordSaleUseCase implements UseCase<RecordedSale, RecordSaleParams> {
  const RecordSaleUseCase(
    this._repository,
    this._currentUser,
    this._printing,
    this._licensing,
  );

  final SalesRepository _repository;
  final CurrentUser _currentUser;
  final ReceiptPrinting _printing;
  final Licensing _licensing;

  static const String _context = 'RecordSaleUseCase';

  @override
  Future<Result<RecordedSale, AppError>> call(RecordSaleParams params) async {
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

    final invalid = _checkCart(params.cart) ?? _checkPayments(params);
    if (invalid != null) return Error(invalid);

    final unlicensed = _refusalFor(await _licensing.check());
    if (unlicensed != null) return Error(unlicensed);

    final result = await _repository.recordSale(
      cart: params.cart,
      payments: params.payments,
      userId: user.id,
      boleta: params.boleta,
      customerId: params.customerId,
    );
    // BR-21's last step, after the commit and never awaited: the receipt is
    // queued, and a printer out of paper does not hold the sale up
    // (prohibition 10, BR-90).
    if (result case Success(:final data)) {
      unawaited(_printing.printSale(data.id, change: params.change));
    }
    return result;
  }

  /// Why the license does not let it sell, or `null` when it does.
  static AppError? _refusalFor(LicenseStatus status) {
    final message = switch (status) {
      LicenseNone() || LicenseExpired() => SalesStrings.licenseMissing,
      LicenseClockBehind() => SalesStrings.licenseClockBehind,
      LicenseUnreadable() => SalesStrings.licenseUnreadable,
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

  AppError? _checkCart(Cart cart) {
    if (cart.isEmpty) {
      return const AppError.validation(
        message: SalesStrings.cartEmpty,
        code: 'cart',
        context: _context,
      );
    }
    for (final line in cart.lines) {
      if (line.quantity < 1) {
        return const AppError.validation(
          message: SalesStrings.quantityInvalid,
          code: 'quantity',
          context: _context,
        );
      }
      // PR #10 review, B2: checked here as well as in the field, so a key held
      // on "+" or digits typed before a scan never reach the transaction.
      if (line.quantity > CartLine.maxQuantity) {
        return AppError.validation(
          message: AppStrings.replace(SalesStrings.quantityTooLarge, {
            'max': Money.formatQuantity(CartLine.maxQuantity),
          }),
          code: 'quantity',
          context: _context,
        );
      }
      for (final entry in line.exchanged.entries) {
        if (entry.value < 0 || entry.value > line.carriedFor(entry.key)) {
          return const AppError.validation(
            message: SalesStrings.exchangeTooMany,
            code: 'BR-33',
            context: _context,
          );
        }
      }
    }
    // Each line is capped, so the product cannot overflow; the total still
    // can pass what an amount may be (Money.maxCentimos), and is refused.
    if (cart.total > Money.maxCentimos) {
      return AppError.validation(
        message: AppStrings.replace(SalesStrings.totalTooLarge, {
          'max': Money.format(Money.maxCentimos),
        }),
        code: 'total',
        context: _context,
      );
    }
    return null;
  }

  AppError? _checkPayments(RecordSaleParams params) {
    final payments = params.payments;
    if (payments.isEmpty ||
        payments.any(
          (p) => p.amount <= 0 || !PaymentMethod.offered.contains(p.method),
        )) {
      return const AppError.validation(
        message: SalesStrings.paymentInvalid,
        code: 'amount',
        context: _context,
      );
    }
    final paid = payments.fold(0, (total, p) => total + p.amount);
    if (paid != params.cart.total) {
      return const AppError.validation(
        message: SalesStrings.paymentsDoNotBalance,
        code: 'BR-22',
        context: _context,
      );
    }
    if (SalePayment.tabPartOf(payments) > 0 && params.customerId == null) {
      return const AppError.validation(
        message: TabStrings.customerRequired,
        code: 'INV-23',
        context: _context,
      );
    }
    return null;
  }
}

@freezed
sealed class RecordSaleParams with _$RecordSaleParams {
  const factory RecordSaleParams({
    required Cart cart,

    /// What each method applies to the sale; their sum is the total (BR-22).
    required List<SalePayment> payments,

    /// Céntimos given back from the cash. Never stored (BR-22): it is only
    /// printed on the receipt.
    required int change,

    /// The one she filled in for this sale, if any (BR-41).
    Boleta? boleta,

    /// Whose tab the [PaymentMethod.tab] part goes on (INV-23).
    String? customerId,
  }) = _RecordSaleParams;
}

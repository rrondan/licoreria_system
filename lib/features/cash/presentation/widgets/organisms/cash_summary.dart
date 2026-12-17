import 'package:flutter/material.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/features/cash/constants/cash_strings.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_movement_type.dart';
import 'package:licoreria_system/features/cash/domain/entities/open_cash_session.dart';
import 'package:licoreria_system/features/cash/presentation/widgets/molecules.dart';

/// How the expected cash adds up: the opening float, each kind of movement,
/// and the total (BR-71). Shown on the cash screen and in the close dialog, so
/// both read the same lines.
class CashSummary extends StatelessWidget {
  const CashSummary({required this.session, this.onSeeSales, super.key});

  final OpenCashSession session;

  /// Opens the Ventas tab, where each sale is (UX review, 2026-12-11). `null`
  /// hides the link, as in the close dialog, which cannot leave the screen.
  final VoidCallback? onSeeSales;

  @override
  Widget build(BuildContext context) {
    final sales = session.totalOf(CashMovementType.sale);
    final deposits = session.totalOf(CashMovementType.cashDeposit);
    final externalWithdrawals = session.totalOf(
      CashMovementType.externalWithdrawal,
    );
    final withdrawals = session.totalOf(CashMovementType.withdrawal);
    final tabPayments = session.totalOf(CashMovementType.tabPayment);
    final voids = session.totalOf(CashMovementType.voidSale);
    final others =
        session.expectedAmount -
        session.session.openingFloat -
        sales -
        deposits -
        externalWithdrawals -
        withdrawals -
        tabPayments -
        voids;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        CashTotalRow(
          label: CashStrings.openingFloat,
          amount: session.session.openingFloat,
        ),
        CashTotalRow(
          label: AppStrings.replace(CashStrings.cashSalesCount, {
            'count': '${session.cashSaleCount}',
          }),
          amount: sales,
          action: onSeeSales == null
              ? null
              : TextButton(
                  onPressed: onSeeSales,
                  child: const Text(CashStrings.seeSales),
                ),
        ),
        // Only when a customer paid their tab in cash (BR-81).
        if (tabPayments != 0)
          CashTotalRow(label: CashStrings.tabPayments, amount: tabPayments),
        CashTotalRow(label: CashStrings.deposits, amount: deposits),
        // Only when goods handed out away from the counter were paid in cash
        // (BR-63).
        if (externalWithdrawals != 0)
          CashTotalRow(
            label: CashStrings.externalWithdrawals,
            amount: externalWithdrawals,
          ),
        CashTotalRow(label: CashStrings.withdrawals, amount: withdrawals),
        // The cash of a voided sale or tab payment leaving the drawer (BR-24,
        // BR-83), only when there is one.
        if (voids != 0) CashTotalRow(label: CashStrings.voids, amount: voids),
        if (others != 0)
          CashTotalRow(label: CashStrings.otherMovements, amount: others),
        const Divider(),
        CashTotalRow(
          label: CashStrings.expectedAmount,
          amount: session.expectedAmount,
          isStrong: true,
        ),
      ],
    );
  }
}

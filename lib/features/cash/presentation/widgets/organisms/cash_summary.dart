import 'package:flutter/material.dart';
import 'package:licoreria_system/features/cash/constants/cash_strings.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_movement_type.dart';
import 'package:licoreria_system/features/cash/domain/entities/open_cash_session.dart';
import 'package:licoreria_system/features/cash/presentation/widgets/molecules.dart';

/// How the expected cash adds up: the opening float, each kind of movement,
/// and the total (BR-71). Shown on the cash screen and in the close dialog, so
/// both read the same lines.
class CashSummary extends StatelessWidget {
  const CashSummary({required this.session, super.key});

  final OpenCashSession session;

  @override
  Widget build(BuildContext context) {
    final sales = session.totalOf(CashMovementType.sale);
    final deposits = session.totalOf(CashMovementType.cashDeposit);
    final withdrawals = session.totalOf(CashMovementType.withdrawal);
    final others =
        session.expectedAmount -
        session.session.openingFloat -
        sales -
        deposits -
        withdrawals;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        CashTotalRow(
          label: CashStrings.openingFloat,
          amount: session.session.openingFloat,
        ),
        CashTotalRow(label: CashStrings.cashSales, amount: sales),
        CashTotalRow(label: CashStrings.deposits, amount: deposits),
        CashTotalRow(label: CashStrings.withdrawals, amount: withdrawals),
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

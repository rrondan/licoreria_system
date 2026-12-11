import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/features/cash/constants/cash_strings.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_movement.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_movement_type.dart';

/// One movement of the session: when, what, why, who, and how much (BR-112).
class CashMovementRow extends StatelessWidget {
  const CashMovementRow({
    required this.movement,
    required this.userName,
    this.receiptNumber,
    super.key,
  });

  final CashMovement movement;
  final String userName;

  /// The sale a void reverses, so the row names it ("Venta N° 12").
  final int? receiptNumber;

  static String labelOf(CashMovementType type) => switch (type) {
    CashMovementType.sale => CashStrings.typeSale,
    CashMovementType.voidSale => CashStrings.typeVoid,
    CashMovementType.withdrawal => CashStrings.typeWithdrawal,
    CashMovementType.cashDeposit => CashStrings.typeDeposit,
    CashMovementType.tabPayment => CashStrings.typeTabPayment,
    CashMovementType.returnableRefund => CashStrings.typeReturnableRefund,
    CashMovementType.externalWithdrawal => CashStrings.typeExternalWithdrawal,
  };

  @override
  Widget build(BuildContext context) {
    final time = DateFormat.Hm().format(
      DateTime.fromMillisecondsSinceEpoch(movement.occurredAt),
    );
    final isOut = movement.amount < 0;
    return Padding(
      padding: AppSpacing.listRowPadding,
      child: Row(
        children: [
          SizedBox(
            width: AppSpacing.compactColumnWidth,
            child: Text(time, style: AppTextStyles.bodySecondary),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(switch ((movement.type, receiptNumber)) {
                  (CashMovementType.voidSale, final int number) =>
                    AppStrings.replace(CashStrings.typeVoidOfSale, {
                      'number': '$number',
                    }),
                  _ => labelOf(movement.type),
                }, style: AppTextStyles.bodyStrong),
                Text(
                  [
                    if (movement.reason case final reason?) reason,
                    userName,
                  ].join(AppStrings.detailSeparator),
                  style: AppTextStyles.caption,
                ),
              ],
            ),
          ),
          Text(
            Money.format(movement.amount),
            style: AppTextStyles.price.copyWith(
              color: isOut ? AppColors.danger : AppColors.success,
            ),
          ),
        ],
      ),
    );
  }
}

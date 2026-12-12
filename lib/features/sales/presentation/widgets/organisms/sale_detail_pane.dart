import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/constants/payment_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/features/sales/constants/sales_strings.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_line.dart';

import 'package:licoreria_system/features/sales/presentation/widgets/atoms.dart';
import 'package:licoreria_system/features/sales/presentation/widgets/molecules.dart';

/// The detail of the sale picked in the Ventas list: its lines as sold
/// (BR-100), its payments, "Reimprimir ticket", and "Anular venta" — or why
/// she cannot (BR-110, BR-76). A voided sale says when, by whom and why
/// (INV-13).
class SaleDetailPane extends StatelessWidget {
  const SaleDetailPane({
    required this.sale,
    required this.whyCannotVoid,
    required this.isVoiding,
    required this.onVoid,
    required this.isReprinting,
    required this.onReprint,
    required this.isSavingBoleta,
    required this.onBoleta,
    super.key,
  });

  /// `null` when nothing is listed.
  final Sale? sale;

  /// Shown in place of the button; `null` when she may void it.
  final String? whyCannotVoid;
  final bool isVoiding;
  final VoidCallback onVoid;
  final bool isReprinting;

  /// "Reimprimir ticket", on a completed sale (ADR-0027).
  final VoidCallback onReprint;
  final bool isSavingBoleta;

  /// Records or corrects the Boleta of a completed sale (BR-41).
  final VoidCallback onBoleta;

  static String _time(int millis) =>
      DateFormat.Hm().format(DateTime.fromMillisecondsSinceEpoch(millis));

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: AppSpacing.detailPaneWidth,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(left: BorderSide(color: AppColors.border)),
        ),
        child: switch (sale) {
          null => const Center(
            child: Padding(
              padding: AppSpacing.paddingXl,
              child: Text(
                SalesStrings.pickSale,
                style: AppTextStyles.bodySecondary,
                textAlign: TextAlign.center,
              ),
            ),
          ),
          final Sale shown => _detail(shown),
        },
      ),
    );
  }

  Widget _detail(Sale sale) {
    final reason = whyCannotVoid;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            padding: AppSpacing.paddingXl,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      AppStrings.replace(SalesStrings.saleTitle, {
                        'number': '${sale.receiptNumber}',
                      }),
                      style: AppTextStyles.sectionTitle,
                    ),
                  ),
                  if (sale.isVoided)
                    const SaleChip.danger(label: SalesStrings.voidedChip),
                ],
              ),
              AppSpacing.verticalXxs,
              Text(
                AppStrings.replace(SalesStrings.soldAtBy, {
                  'time': _time(sale.occurredAt),
                  'name': sale.userName,
                }),
                style: AppTextStyles.bodySecondary,
              ),
              if (sale.isVoided) ...[
                AppSpacing.verticalMd,
                Container(
                  padding: AppSpacing.paddingMd,
                  decoration: const BoxDecoration(
                    color: AppColors.dangerSurface,
                    borderRadius: AppSpacing.borderRadiusMd,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppStrings.replace(SalesStrings.voidedAtBy, {
                          'time': _time(sale.voidedAt ?? sale.occurredAt),
                          'name': sale.voidedByName ?? '',
                        }),
                        style: AppTextStyles.bodyStrong,
                      ),
                      Text(
                        AppStrings.replace(SalesStrings.voidReasonShown, {
                          'reason': sale.voidReason ?? '',
                        }),
                        style: AppTextStyles.body,
                      ),
                    ],
                  ),
                ),
              ],
              AppSpacing.verticalLg,
              for (final line in sale.lines) _SoldLine(line: line),
              const Divider(),
              const Text(
                SalesStrings.detailPayments,
                style: AppTextStyles.label,
              ),
              AppSpacing.verticalXs,
              for (final payment in sale.payments)
                SummaryRow(
                  label: PaymentStrings.of(payment.method),
                  amount: payment.amount,
                ),
              if (sale.customerName case final name? when sale.tabPart > 0)
                Text(
                  AppStrings.replace(SalesStrings.saleCustomer, {'name': name}),
                  style: AppTextStyles.bodyStrong,
                ),
              const Divider(),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      SalesStrings.total,
                      style: AppTextStyles.bodyStrong,
                    ),
                  ),
                  Text(Money.format(sale.total), style: AppTextStyles.price),
                ],
              ),
              if (sale.boleta case final boleta?) ...[
                const Divider(),
                Text(
                  boleta.customerIdNumber == null
                      ? AppStrings.replace(SalesStrings.boletaShown, {
                          'boleta': boleta.label,
                        })
                      : AppStrings.replace(SalesStrings.boletaShownWithId, {
                          'boleta': boleta.label,
                          'id': boleta.customerIdNumber!,
                        }),
                  style: AppTextStyles.bodyStrong,
                ),
              ],
            ],
          ),
        ),
        if (!sale.isVoided)
          Padding(
            padding: AppSpacing.paddingXl,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                OutlinedButton.icon(
                  onPressed: isSavingBoleta ? null : onBoleta,
                  icon: const Icon(Icons.receipt_long_outlined),
                  label: Text(
                    sale.boleta == null
                        ? SalesStrings.boletaRecord
                        : SalesStrings.boletaCorrect,
                  ),
                ),
                AppSpacing.verticalMd,
                OutlinedButton.icon(
                  onPressed: isReprinting ? null : onReprint,
                  icon: const Icon(Icons.print_outlined),
                  label: const Text(SalesStrings.reprintAction),
                ),
                AppSpacing.verticalMd,
                if (reason != null)
                  Text(reason, style: AppTextStyles.bodySecondary)
                else
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.danger,
                    ),
                    onPressed: isVoiding ? null : onVoid,
                    icon: const Icon(Icons.block),
                    label: Text(
                      isVoiding
                          ? SalesStrings.voiding
                          : SalesStrings.voidAction,
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// A line as it was sold: quantity, names, surcharge or deposit, subtotal.
class _SoldLine extends StatelessWidget {
  const _SoldLine({required this.line});

  final SaleLine line;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: AppSpacing.stepperFieldWidth,
            child: Text(
              Money.formatQuantity(line.packagingQuantity),
              style: AppTextStyles.quantity,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(line.productName, style: AppTextStyles.body),
                Text(line.packagingName, style: AppTextStyles.caption),
                if (line.appliedChilledSurcharge > 0)
                  const SaleChip.chilled(label: SalesStrings.barChill),
                if (line.isReturnableLine)
                  const SaleChip.deposit(label: SalesStrings.depositBadge),
              ],
            ),
          ),
          AppSpacing.horizontalMd,
          Text(Money.format(line.subtotal), style: AppTextStyles.price),
        ],
      ),
    );
  }
}

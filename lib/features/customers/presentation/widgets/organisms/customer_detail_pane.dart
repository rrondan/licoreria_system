import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/features/customers/constants/customers_strings.dart';
import 'package:licoreria_system/features/customers/domain/entities/customer.dart';
import 'package:licoreria_system/features/customers/domain/entities/tab_movement.dart';
import 'package:licoreria_system/features/customers/presentation/forms/customer_labels.dart';
import 'package:licoreria_system/features/customers/presentation/widgets/molecules.dart';

/// The customer picked in the list: what they owe and their limit (BR-82),
/// "Cobrar fiado", and their history. Editing and "Deuda anterior" only show
/// to whoever may (BR-110, BR-113).
class CustomerDetailPane extends StatelessWidget {
  const CustomerDetailPane({
    required this.customer,
    required this.movements,
    required this.mayManage,
    required this.whyNoPayment,
    required this.canVoid,
    required this.whyCannotVoid,
    required this.isSaving,
    required this.onPayment,
    required this.onEdit,
    required this.onPriorDebt,
    required this.onVoid,
    super.key,
  });

  /// `null` when nobody is listed.
  final Customer? customer;

  /// Newest first; `null` until it has been read.
  final List<TabMovement>? movements;
  final bool mayManage;

  /// Shown under "Cobrar fiado", which is off; `null` when it can be taken.
  final String? whyNoPayment;
  final bool Function(TabMovement) canVoid;
  final String? Function(TabMovement) whyCannotVoid;
  final bool isSaving;
  final VoidCallback onPayment;
  final VoidCallback onEdit;
  final VoidCallback onPriorDebt;
  final ValueChanged<TabMovement> onVoid;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: AppSpacing.detailPaneWidth,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(left: BorderSide(color: AppColors.border)),
        ),
        child: switch (customer) {
          null => const Center(
            child: Padding(
              padding: AppSpacing.paddingXl,
              child: Text(
                CustomersStrings.pickCustomer,
                style: AppTextStyles.bodySecondary,
                textAlign: TextAlign.center,
              ),
            ),
          ),
          final Customer shown => _detail(shown),
        },
      ),
    );
  }

  Widget _detail(Customer customer) {
    final history = movements;
    return ListView(
      // Another customer's history starts from the top.
      key: ValueKey(customer.id),
      padding: AppSpacing.paddingXl,
      children: [
        Text(customer.name, style: AppTextStyles.sectionTitle),
        if (customer.phone case final phone?)
          Text(phone, style: AppTextStyles.bodySecondary),
        if (customer.notes case final notes?)
          Text(notes, style: AppTextStyles.bodySecondary),
        AppSpacing.verticalMd,
        _Balance(customer: customer),
        if (!customer.tabEnabled) ...[
          AppSpacing.verticalSm,
          Text(
            CustomerLabels.tabNotAllowed(customer.tabBalance),
            style: AppTextStyles.bodySecondary,
          ),
          if (mayManage)
            const Text(
              CustomersStrings.priorDebtNeedsTab,
              style: AppTextStyles.bodySecondary,
            ),
        ],
        AppSpacing.verticalLg,
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            if (customer.tabBalance > 0)
              FilledButton.icon(
                onPressed: isSaving || whyNoPayment != null ? null : onPayment,
                icon: const Icon(Icons.payments_outlined),
                label: const Text(CustomersStrings.recordPayment),
              ),
            if (mayManage) ...[
              OutlinedButton.icon(
                onPressed: isSaving ? null : onEdit,
                icon: const Icon(Icons.edit_outlined),
                label: const Text(CustomersStrings.edit),
              ),
              OutlinedButton(
                // An earlier debt is more on the tab (BR-80).
                onPressed: isSaving || !customer.tabEnabled
                    ? null
                    : onPriorDebt,
                child: const Text(CustomersStrings.recordPriorDebt),
              ),
            ],
          ],
        ),
        if (whyNoPayment case final reason? when customer.tabBalance > 0) ...[
          AppSpacing.verticalSm,
          Text(reason, style: AppTextStyles.bodySecondary),
        ],
        AppSpacing.verticalLg,
        const Text(CustomersStrings.history, style: AppTextStyles.label),
        const Divider(),
        if (history != null && history.isEmpty) ...[
          AppSpacing.verticalXs,
          const Text(
            CustomersStrings.noHistory,
            style: AppTextStyles.bodySecondary,
          ),
        ],
        for (final movement in history ?? const <TabMovement>[]) ...[
          TabMovementRow(
            movement: movement,
            whyCannotVoid: whyCannotVoid(movement),
            onVoid: !isSaving && canVoid(movement)
                ? () => onVoid(movement)
                : null,
          ),
          const Divider(),
        ],
      ],
    );
  }
}

/// What they owe, the figure the screen is for: warning once over the limit.
class _Balance extends StatelessWidget {
  const _Balance({required this.customer});

  final Customer customer;

  @override
  Widget build(BuildContext context) {
    final isOver = customer.isOverLimit;
    return Container(
      padding: AppSpacing.paddingLg,
      decoration: BoxDecoration(
        color: isOver ? AppColors.warningSurface : AppColors.surfaceMuted,
        borderRadius: AppSpacing.borderRadiusLg,
        border: Border.all(
          color: isOver ? AppColors.warning : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.xxs,
        children: [
          Text(
            CustomerLabels.balance(customer.tabBalance),
            style: AppTextStyles.label,
          ),
          Text(
            Money.format(customer.tabBalance.abs()),
            style: AppTextStyles.figureXL,
          ),
          if (CustomerLabels.limit(customer) case final limit?)
            Text(
              limit,
              style: isOver
                  ? AppTextStyles.bodyStrong.copyWith(color: AppColors.warning)
                  : AppTextStyles.bodySmall,
            ),
        ],
      ),
    );
  }
}

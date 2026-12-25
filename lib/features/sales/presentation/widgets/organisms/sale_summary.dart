import 'package:flutter/material.dart';
import 'package:licoreria_system/core/cash/selling_status.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/features/sales/constants/sales_strings.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_payment.dart';
import 'package:licoreria_system/features/sales/presentation/bloc/sale_bloc.dart';
import 'package:licoreria_system/features/sales/presentation/forms/license_labels.dart';
import 'package:licoreria_system/features/sales/presentation/forms/sale_labels.dart';
import 'package:licoreria_system/features/sales/presentation/widgets/atoms.dart';
import 'package:licoreria_system/features/sales/presentation/widgets/molecules.dart';

/// The right-hand column (2026-12-10 redesign): the total on dark, read from
/// across the counter; what it is made of; Cobrar, which always says why when
/// it is off; and the last sale with its change while the cart is empty.
class SaleSummary extends StatelessWidget {
  const SaleSummary({
    required this.state,
    required this.onCheckoutRequested,
    super.key,
  });

  final SaleReady state;
  final VoidCallback onCheckoutRequested;

  @override
  Widget build(BuildContext context) {
    final cart = state.cart;
    // It scrolls rather than push Cobrar off a 768 px screen.
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [
          _Total(total: cart.total, counts: SaleLabels.counts(cart)),
          _Breakdown(state: state),
          _Checkout(state: state, onPressed: onCheckoutRequested),
          if (state.lastSale case final sale? when cart.isEmpty)
            _LastSale(
              number: sale.receiptNumber,
              change: state.lastChange ?? 0,
              onTab: SalePayment.tabPartOf(state.lastPayments),
              received:
                  sale.total -
                  SalePayment.tabPartOf(state.lastPayments) +
                  (state.lastChange ?? 0),
              method: state.lastPayments.isEmpty
                  ? null
                  : SaleLabels.payments(state.lastPayments),
            ),
        ],
      ),
    );
  }
}

class _Total extends StatelessWidget {
  const _Total({required this.total, required this.counts});

  final int total;
  final String counts;

  @override
  Widget build(BuildContext context) {
    final onDark = AppTextStyles.label.copyWith(color: AppColors.textOnDark);
    return Container(
      padding: AppSpacing.paddingLg,
      decoration: const BoxDecoration(
        color: AppColors.n900,
        borderRadius: AppSpacing.borderRadiusLg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.xxs,
        children: [
          Text(SalesStrings.totalToCharge, style: onDark),
          Text(
            Money.format(total),
            style: AppTextStyles.figureXL.copyWith(color: AppColors.n0),
          ),
          Text(
            counts,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textOnDark,
            ),
          ),
        ],
      ),
    );
  }
}

class _Breakdown extends StatelessWidget {
  const _Breakdown({required this.state});

  final SaleReady state;

  @override
  Widget build(BuildContext context) {
    final cart = state.cart;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppSpacing.borderRadiusLg,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          SummaryRow(
            label: SalesStrings.merchandise,
            amount: cart.merchandiseTotal,
          ),
          // BR-35: one deposit per returnable type.
          for (final charge in cart.depositCharges)
            if (charge.charged > 0)
              SummaryRow(
                label: AppStrings.replace(SalesStrings.depositLine, {
                  'name': charge.deposit.returnableName,
                  'count': '${charge.charged}',
                }),
                amount: charge.subtotal,
                isDeposit: true,
              ),
        ],
      ),
    );
  }
}

class _Checkout extends StatelessWidget {
  const _Checkout({required this.state, required this.onPressed});

  final SaleReady state;
  final VoidCallback onPressed;

  /// Why Cobrar is off, or `null` when it is on. Saving shows nothing: it
  /// lasts a moment.
  String? get _reason {
    if (state.cart.isEmpty) return SalesStrings.reasonEmpty;
    if (state.unavailableLines.isNotEmpty) {
      return SalesStrings.reasonUnavailable;
    }
    final license = state.license;
    // Not known yet: it lasts a moment.
    if (license == null) return null;
    if (LicenseLabels.reason(license) case final reason?) return reason;
    return switch (state.sellingStatus) {
      SellingNoOpenSession() => SalesStrings.reasonNoSession,
      SellingEarlierDaySession(:final businessDay, :final daysBehind) =>
        SaleLabels.earlierDayReason(businessDay, daysBehind),
      SellingOpen() || null => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final enabled = state.canCheckout;
    final reason = _reason;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.xs,
      children: [
        ExcludeFocus(
          child: FilledButton(
            onPressed: enabled ? onPressed : null,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(AppSpacing.xxxl),
              disabledBackgroundColor: AppColors.disabledSurface,
              disabledForegroundColor: AppColors.textSecondary,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: AppSpacing.sm,
              children: [
                const Text(SalesStrings.checkout),
                KeyCap(SalesStrings.keyF12, onPrimary: enabled),
              ],
            ),
          ),
        ),
        Text(
          reason ?? SalesStrings.checkoutOrEnter,
          textAlign: TextAlign.center,
          style: reason == null
              ? AppTextStyles.caption
              : AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

class _LastSale extends StatelessWidget {
  const _LastSale({
    required this.number,
    required this.change,
    required this.onTab,
    required this.received,
    required this.method,
  });

  final int number;
  final int change;

  /// What went on the customer's tab.
  final int onTab;

  /// What the customer handed over, by whatever method: nothing when it all
  /// went on the tab.
  final int received;
  final String? method;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: AppSpacing.paddingLg,
      decoration: BoxDecoration(
        color: AppColors.successSurface,
        borderRadius: AppSpacing.borderRadiusLg,
        border: Border.all(color: AppColors.success),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.xxs,
        children: [
          Row(
            spacing: AppSpacing.sm,
            children: [
              const Icon(
                Icons.check_circle,
                color: AppColors.success,
                size: AppSpacing.xl - AppSpacing.xxs,
              ),
              Expanded(
                child: Text(
                  AppStrings.replace(SalesStrings.lastSale, {
                    'number': '$number',
                  }),
                  style: AppTextStyles.cardTitle.copyWith(
                    color: AppColors.success,
                  ),
                ),
              ),
            ],
          ),
          if (received > 0) ...[
            Text(
              SalesStrings.change,
              style: AppTextStyles.label.copyWith(color: AppColors.textPrimary),
            ),
            Text(Money.format(change), style: AppTextStyles.figureXL),
          ],
          if (onTab > 0)
            Text(
              AppStrings.replace(SalesStrings.lastOnTab, {
                'amount': Money.format(onTab),
              }),
              style: AppTextStyles.cardTitle,
            ),
          if (method case final method? when received > 0)
            Text(
              AppStrings.replace(SalesStrings.lastReceived, {
                'amount': Money.format(received),
                'method': method,
              }),
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textPrimary,
              ),
            ),
        ],
      ),
    );
  }
}

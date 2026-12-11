import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/features/sales/constants/sales_strings.dart';
import 'package:licoreria_system/features/sales/presentation/widgets/molecules/key_hint.dart';

/// The keys that act on the selected line, under it and only under it: + −,
/// F3, F2, F4, Supr (2026-12-10 redesign). Each one is also the mouse's
/// button, so the rows carry no − + × of their own.
///
/// F2 shows only when the packaging offers chilling (BR-17), F4 only when it
/// carries returnables.
class LineKeyBar extends StatelessWidget {
  const LineKeyBar({
    required this.isChilled,
    required this.offersChilled,
    required this.carriesReturnables,
    required this.onIncreased,
    required this.onDecreased,
    required this.onQuantityRequested,
    required this.onChilledToggled,
    required this.onExchangeRequested,
    required this.onRemoved,
    super.key,
  });

  final bool isChilled;
  final bool offersChilled;
  final bool carriesReturnables;
  final VoidCallback onIncreased;
  final VoidCallback onDecreased;
  final VoidCallback onQuantityRequested;
  final VoidCallback onChilledToggled;
  final VoidCallback onExchangeRequested;
  final VoidCallback onRemoved;

  static const TextStyle _style = AppTextStyles.bodySmall;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: AppSpacing.tableRowHeight),
      padding: const EdgeInsets.only(
        left: AppSpacing.lg + AppSpacing.xxs,
        right: AppSpacing.lg,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surfaceMuted,
        border: Border(top: BorderSide(color: AppColors.divider)),
      ),
      child: Row(
        children: [
          // On a narrow window the keys wrap rather than overflow.
          Expanded(
            child: Wrap(
              spacing: AppSpacing.lg,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    KeyHint(
                      keys: const [SalesStrings.keyPlus],
                      onTap: onIncreased,
                      style: _style,
                    ),
                    KeyHint(
                      keys: const [SalesStrings.keyMinus],
                      label: SalesStrings.barQuantity,
                      onTap: onDecreased,
                      style: _style,
                    ),
                  ],
                ),
                KeyHint(
                  keys: const [SalesStrings.keyF3],
                  label: SalesStrings.barTypeQuantity,
                  onTap: onQuantityRequested,
                  style: _style,
                ),
                if (offersChilled)
                  KeyHint(
                    keys: const [SalesStrings.keyF2],
                    label: isChilled
                        ? SalesStrings.barUnchill
                        : SalesStrings.barChill,
                    onTap: onChilledToggled,
                    style: _style,
                  ),
                if (carriesReturnables)
                  KeyHint(
                    keys: const [SalesStrings.keyF4],
                    label: SalesStrings.barEmpties,
                    onTap: onExchangeRequested,
                    style: _style,
                  ),
              ],
            ),
          ),
          KeyHint(
            keys: const [SalesStrings.keyDelete],
            label: SalesStrings.barRemove,
            onTap: onRemoved,
            style: _style,
          ),
        ],
      ),
    );
  }
}

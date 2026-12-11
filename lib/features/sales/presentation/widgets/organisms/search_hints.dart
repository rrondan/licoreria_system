import 'package:flutter/material.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/features/sales/constants/sales_strings.dart';
import 'package:licoreria_system/features/sales/presentation/widgets/molecules.dart';

/// One row of keys under the field: what applies everywhere, and F1 for the
/// rest. It replaces the keyboard help that took half the right-hand column
/// (2026-12-10 redesign). While name results show, it names their keys.
class SearchHints extends StatelessWidget {
  const SearchHints({required this.isSearching, super.key});

  final bool isSearching;

  @override
  Widget build(BuildContext context) {
    const separator = Text(
      AppStrings.detailSeparator,
      style: AppTextStyles.caption,
    );
    // One line, always: the cart under it must not move when the hints
    // change with the search. What does not fit is cut, never wrapped.
    return SizedBox(
      height: AppSpacing.keyCapHeight,
      child: Wrap(
        clipBehavior: Clip.hardEdge,
        spacing: AppSpacing.xs,
        runSpacing: AppSpacing.xxs,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: isSearching
            ? const [
                KeyHint(
                  keys: [SalesStrings.keyUp, SalesStrings.keyDown],
                  label: SalesStrings.hintResult,
                ),
                separator,
                KeyHint(
                  keys: [SalesStrings.keyEnter],
                  label: SalesStrings.hintAddHighlighted,
                ),
              ]
            : const [
                KeyHint(
                  keys: [SalesStrings.keyEnter],
                  label: SalesStrings.hintAdd,
                ),
                separator,
                KeyHint(
                  keys: [SalesStrings.keyQuantity],
                  label: SalesStrings.hintQuantity,
                ),
                separator,
                KeyHint(
                  keys: [SalesStrings.keyUp, SalesStrings.keyDown],
                  label: SalesStrings.hintLine,
                ),
                separator,
                KeyHint(
                  keys: [SalesStrings.keyF1],
                  label: SalesStrings.hintAllKeys,
                ),
              ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/features/sales/constants/sales_strings.dart';
import 'package:licoreria_system/features/sales/domain/entities/sellable_packaging.dart';
import 'package:licoreria_system/features/sales/presentation/widgets/molecules.dart';

/// What the name filter found (BR-08). It floats over the cart rather than
/// push it down, so the cart does not jump while she types (2026-12-10
/// redesign). The bar on top says how many, and what Enter will add.
class SearchResults extends StatelessWidget {
  const SearchResults({
    required this.query,
    required this.results,
    required this.highlighted,
    required this.quantity,
    required this.onPicked,
    super.key,
  });

  final String query;
  final List<SellablePackaging> results;
  final int highlighted;

  /// What Enter adds: the `6*` typed in front, or 1.
  final int quantity;
  final ValueChanged<SellablePackaging> onPicked;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppSpacing.borderRadiusMd,
        border: Border.all(color: AppColors.borderStrong),
      ),
      child: results.isEmpty
          ? Padding(
              padding: AppSpacing.paddingMd,
              child: Text(
                AppStrings.replace(SalesStrings.noResults, {'query': query}),
                style: AppTextStyles.bodySecondary,
              ),
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Bar(count: results.length, query: query, quantity: quantity),
                // Within whatever room the cart leaves below the field.
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: results.length,
                    itemBuilder: (context, index) => SearchResultRow(
                      packaging: results[index],
                      isHighlighted: index == highlighted,
                      onPicked: () => onPicked(results[index]),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.count,
    required this.query,
    required this.quantity,
  });

  final int count;
  final String query;
  final int quantity;

  @override
  Widget build(BuildContext context) {
    final style = AppTextStyles.caption.copyWith(
      color: AppColors.textSecondary,
    );
    return Container(
      height: AppSpacing.resultsHeaderHeight,
      padding: AppSpacing.horizontalPaddingLg,
      decoration: const BoxDecoration(
        color: AppColors.surfaceMuted,
        border: Border(bottom: BorderSide(color: AppColors.divider)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              count == 1
                  ? AppStrings.replace(SalesStrings.resultsCountOne, {
                      'query': query,
                    })
                  : AppStrings.replace(SalesStrings.resultsCount, {
                      'count': '$count',
                      'query': query,
                    }),
              style: style,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          KeyHint(
            keys: const [SalesStrings.keyEnter],
            label: AppStrings.replace(SalesStrings.resultsAdd, {
              'count': '$quantity',
            }),
            style: style,
          ),
          Text(AppStrings.detailSeparator, style: style),
          KeyHint(
            keys: const [SalesStrings.keyEsc],
            label: SalesStrings.resultsClose,
            style: style,
          ),
        ],
      ),
    );
  }
}

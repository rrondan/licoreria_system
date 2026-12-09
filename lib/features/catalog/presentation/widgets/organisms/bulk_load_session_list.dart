import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/domain/entities/product_with_packagings.dart';
import 'package:licoreria_system/features/catalog/presentation/widgets/atoms.dart';

/// Bulk load's side pane: what this session has added, newest first, with
/// undo above it (ADR-0038).
///
/// Walking a shelf, she scans a dozen products in a row; the list is how she
/// sees she has not skipped one or saved one twice, without leaving the
/// screen. The newest row is marked "Último" because that is the one "Deshacer
/// último" removes — the button says what it will do, the mark says to what.
class BulkLoadSessionList extends StatelessWidget {
  const BulkLoadSessionList({
    required this.entries,
    required this.canUndo,
    required this.onUndo,
    super.key,
  });

  /// Newest first.
  final List<ProductWithPackagings> entries;
  final bool canUndo;
  final VoidCallback onUndo;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: AppSpacing.detailPaneWidth,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppSpacing.borderRadiusLg,
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: AppSpacing.listRowPadding,
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      CatalogStrings.bulkLoadSessionTitle,
                      style: AppTextStyles.cardTitle,
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: canUndo ? onUndo : null,
                    icon: const Icon(Icons.undo),
                    label: const Text(CatalogStrings.bulkLoadUndo),
                  ),
                ],
              ),
            ),
            const Divider(),
            Expanded(
              child: entries.isEmpty
                  ? const Padding(
                      padding: AppSpacing.paddingXl,
                      child: Text(
                        CatalogStrings.bulkLoadSessionEmpty,
                        style: AppTextStyles.bodySecondary,
                      ),
                    )
                  : ListView.separated(
                      itemCount: entries.length,
                      separatorBuilder: (_, _) => const Divider(),
                      itemBuilder: (context, index) => _SessionRow(
                        key: ValueKey(entries[index].product.id),
                        entry: entries[index],
                        isLatest: index == 0 && canUndo,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SessionRow extends StatelessWidget {
  const _SessionRow({required this.entry, required this.isLatest, super.key});

  final ProductWithPackagings entry;
  final bool isLatest;

  @override
  Widget build(BuildContext context) {
    final price = entry.packagings
        .where((packaging) => packaging.factor == 1)
        .firstOrNull
        ?.price;

    return Container(
      height: AppSpacing.formRowHeight,
      padding: AppSpacing.horizontalPaddingLg,
      color: isLatest ? AppColors.selectedSurface : null,
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    entry.product.name,
                    style: AppTextStyles.bodyStrong,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (isLatest) ...[
                  AppSpacing.horizontalSm,
                  const InfoChip(label: CatalogStrings.bulkLoadLatest),
                ],
              ],
            ),
          ),
          AppSpacing.horizontalMd,
          Text(
            price == null ? CatalogStrings.noValue : Money.format(price),
            style: AppTextStyles.price,
          ),
        ],
      ),
    );
  }
}

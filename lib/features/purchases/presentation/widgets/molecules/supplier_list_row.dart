import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/features/purchases/constants/purchases_strings.dart';
import 'package:licoreria_system/features/purchases/domain/entities/supplier.dart';

/// One supplier on "Proveedores" — BR-127: the name, the RUC, the phone, and
/// "Editar". What it does not have reads "—".
class SupplierListRow extends StatelessWidget {
  const SupplierListRow({
    required this.supplier,
    required this.onEdit,
    super.key,
  });

  final Supplier supplier;

  /// `null` while a save runs.
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: AppSpacing.listRowPadding,
      child: Row(
        spacing: AppSpacing.md,
        children: [
          Expanded(
            flex: 3,
            child: Text(
              supplier.name,
              style: AppTextStyles.bodyStrong,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          SizedBox(
            width: AppSpacing.numericColumnWidth,
            child: Text(
              supplier.ruc ?? PurchasesStrings.noValue,
              style: AppTextStyles.bodySecondary,
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              supplier.phone ?? PurchasesStrings.noValue,
              style: AppTextStyles.bodySecondary,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          TextButton(
            onPressed: onEdit,
            child: const Text(PurchasesStrings.editSupplierAction),
          ),
        ],
      ),
    );
  }
}

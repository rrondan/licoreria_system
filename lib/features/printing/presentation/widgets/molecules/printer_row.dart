import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/features/printing/constants/printing_strings.dart';

/// One of Windows' printers: "En uso", or "Usar esta".
class PrinterRow extends StatelessWidget {
  const PrinterRow({
    required this.name,
    required this.isSelected,
    required this.onSelected,
    super.key,
  });

  final String name;
  final bool isSelected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: AppSpacing.verticalPaddingSm,
      child: Row(
        children: [
          Icon(isSelected ? Icons.print : Icons.print_outlined),
          AppSpacing.horizontalMd,
          Expanded(
            child: Text(
              name,
              style: isSelected ? AppTextStyles.bodyStrong : AppTextStyles.body,
            ),
          ),
          if (isSelected)
            const Text(PrintingStrings.inUse, style: AppTextStyles.badge)
          else
            TextButton(
              onPressed: onSelected,
              child: const Text(PrintingStrings.useThis),
            ),
        ],
      ),
    );
  }
}

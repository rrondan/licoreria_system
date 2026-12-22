import 'package:flutter/material.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/features/reports/constants/reports_strings.dart';

/// Where the exported files are, with the button that opens their folder.
class ExportNotice extends StatelessWidget {
  const ExportNotice({
    required this.folder,
    required this.folderError,
    required this.onOpenFolder,
    super.key,
  });

  /// Its full path.
  final String folder;

  /// Why it did not open, if it did not.
  final String? folderError;
  final VoidCallback onOpenFolder;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(
                AppStrings.replace(ReportsStrings.exported, {'folder': folder}),
                style: AppTextStyles.bodyStrong,
              ),
            ),
            AppSpacing.horizontalMd,
            TextButton.icon(
              onPressed: onOpenFolder,
              icon: const Icon(Icons.folder_open_outlined),
              label: const Text(ReportsStrings.openFolder),
            ),
          ],
        ),
        if (folderError case final error?)
          Text(error, style: AppTextStyles.error),
      ],
    );
  }
}

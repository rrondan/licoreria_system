import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/features/backup/constants/backup_strings.dart';
import 'package:licoreria_system/features/backup/domain/entities/usb_drive.dart';
import 'package:licoreria_system/features/backup/presentation/usb_drive_label.dart';

/// One of several sticks, and "Copiar aquí".
class UsbDriveRow extends StatelessWidget {
  const UsbDriveRow({required this.drive, required this.onChosen, super.key});

  final UsbDrive drive;
  final VoidCallback onChosen;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: AppSpacing.verticalPaddingSm,
      child: Row(
        children: [
          const Icon(Icons.usb),
          AppSpacing.horizontalMd,
          Expanded(
            child: Text(
              drive.displayName,
              style: AppTextStyles.body,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          AppSpacing.horizontalMd,
          OutlinedButton(
            onPressed: onChosen,
            child: const Text(BackupStrings.copyHere),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/features/users/constants/users_strings.dart';
import 'package:licoreria_system/features/users/presentation/widgets/atoms.dart';

/// The recovery code, shown once, and the button that says she wrote it down
/// (BR-116). There is no way past this panel except that button.
class RecoveryCodePanel extends StatelessWidget {
  const RecoveryCodePanel({
    required this.code,
    required this.onAcknowledged,
    this.isSaving = false,
    this.errorMessage,
    super.key,
  });

  final String code;
  final VoidCallback onAcknowledged;
  final bool isSaving;
  final String? errorMessage;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          UsersStrings.recoveryCodeExplanation,
          style: AppTextStyles.body,
        ),
        AppSpacing.verticalLg,
        RecoveryCodeText(code: code),
        if (errorMessage case final message?) ...[
          AppSpacing.verticalMd,
          Text(message, style: AppTextStyles.error),
        ],
        AppSpacing.verticalXl,
        FilledButton(
          onPressed: isSaving ? null : onAcknowledged,
          child: Text(
            isSaving
                ? UsersStrings.saving
                : UsersStrings.recoveryCodeAcknowledged,
          ),
        ),
      ],
    );
  }
}

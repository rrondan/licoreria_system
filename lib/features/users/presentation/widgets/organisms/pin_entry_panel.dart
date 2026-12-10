import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:licoreria_system/core/auth/user.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/features/users/constants/users_strings.dart';
import 'package:licoreria_system/features/users/presentation/widgets/atoms.dart';
import 'package:licoreria_system/features/users/presentation/widgets/molecules.dart';

/// Typing the PIN of the user just picked: dots, the pad, and the ways back.
///
/// The physical keyboard works as well as the pad — digits and Backspace — since
/// the counter PC has one and a mouse on a pad is slow. Escape goes back to the
/// list of names.
class PinEntryPanel extends StatelessWidget {
  const PinEntryPanel({
    required this.user,
    required this.pinLength,
    required this.filled,
    required this.isChecking,
    required this.onDigit,
    required this.onDelete,
    this.errorMessage,
    this.onBack,
    this.onForgotPin,
    super.key,
  });

  final User user;
  final int pinLength;
  final int filled;
  final bool isChecking;
  final String? errorMessage;
  final ValueChanged<String> onDigit;
  final VoidCallback onDelete;

  /// `null` when there is no one else to pick.
  final VoidCallback? onBack;

  /// Offered for an administrator only — BR-116.
  final VoidCallback? onForgotPin;

  static final RegExp _digit = RegExp(r'^\d$');

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent || isChecking) return KeyEventResult.ignored;
    final character = event.character;
    if (character != null && _digit.hasMatch(character)) {
      onDigit(character);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.backspace) {
      onDelete();
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.escape && onBack != null) {
      onBack!();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      autofocus: true,
      onKeyEvent: _onKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            AppStrings.replace(UsersStrings.enterPinFor, {'name': user.name}),
            style: AppTextStyles.sectionTitle,
            textAlign: TextAlign.center,
          ),
          AppSpacing.verticalLg,
          PinDots(length: pinLength, filled: filled),
          AppSpacing.verticalSm,
          Text(
            isChecking ? UsersStrings.checkingPin : errorMessage ?? '',
            style: isChecking
                ? AppTextStyles.bodySecondary
                : AppTextStyles.error,
            textAlign: TextAlign.center,
          ),
          AppSpacing.verticalLg,
          PinPad(onDigit: onDigit, onDelete: onDelete, enabled: !isChecking),
          AppSpacing.verticalLg,
          Wrap(
            alignment: WrapAlignment.center,
            spacing: AppSpacing.md,
            children: [
              if (onBack != null)
                TextButton(
                  onPressed: isChecking ? null : onBack,
                  child: const Text(UsersStrings.chooseAnotherUser),
                ),
              if (onForgotPin != null)
                TextButton(
                  onPressed: isChecking ? null : onForgotPin,
                  child: const Text(UsersStrings.forgotPin),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

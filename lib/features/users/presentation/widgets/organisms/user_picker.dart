import 'package:flutter/material.dart';
import 'package:licoreria_system/core/auth/user.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';

/// "¿Quién atiende?" — one button per active user, name first, role under it.
class UserPicker extends StatelessWidget {
  const UserPicker({required this.users, required this.onPicked, super.key});

  final List<User> users;
  final ValueChanged<String> onPicked;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, user) in users.indexed) ...[
          if (index > 0) AppSpacing.verticalSm,
          OutlinedButton(
            key: ValueKey(user.id),
            onPressed: () => onPicked(user.id),
            style: OutlinedButton.styleFrom(padding: AppSpacing.paddingLg),
            child: Row(
              children: [
                Icon(
                  user.isAdmin ? Icons.badge_outlined : Icons.person_outline,
                ),
                AppSpacing.horizontalMd,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(user.name, style: AppTextStyles.bodyStrong),
                      Text(
                        user.isAdmin
                            ? AppStrings.roleAdmin
                            : AppStrings.roleAssistant,
                        style: AppTextStyles.caption,
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

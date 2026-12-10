import 'package:flutter/material.dart';
import 'package:licoreria_system/core/auth/user.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/features/users/constants/users_strings.dart';

/// One user in the administrator's list: name, role, and the two actions.
///
/// Her own row, and the last active administrator's, cannot be deactivated —
/// the use case and INV-24 refuse them too — so the button is not offered
/// rather than offered and refused (BR-113). The page decides [canDeactivate].
class UserRow extends StatelessWidget {
  const UserRow({
    required this.user,
    required this.isSelf,
    required this.canDeactivate,
    required this.onChangePin,
    required this.onActiveToggled,
    super.key,
  });

  final User user;
  final bool isSelf;

  /// Whether "Desactivar"/"Reactivar" is offered on this row.
  final bool canDeactivate;
  final VoidCallback onChangePin;
  final ValueChanged<bool> onActiveToggled;

  @override
  Widget build(BuildContext context) {
    final muted = !user.isActive;
    return SizedBox(
      height: AppSpacing.listItemHeight,
      child: Padding(
        padding: AppSpacing.listRowPadding,
        child: Row(
          children: [
            Icon(
              user.isAdmin ? Icons.badge_outlined : Icons.person_outline,
              color: muted ? AppColors.textMuted : AppColors.textSecondary,
            ),
            AppSpacing.horizontalMd,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    isSelf ? '${user.name} ${UsersStrings.you}' : user.name,
                    style: muted
                        ? AppTextStyles.bodyStrong.copyWith(
                            color: AppColors.textMuted,
                          )
                        : AppTextStyles.bodyStrong,
                  ),
                  Text(
                    [
                      if (user.isAdmin)
                        AppStrings.roleAdmin
                      else
                        AppStrings.roleAssistant,
                      if (muted) UsersStrings.inactive,
                    ].join(AppStrings.detailSeparator),
                    style: AppTextStyles.caption,
                  ),
                ],
              ),
            ),
            OutlinedButton(
              onPressed: onChangePin,
              child: const Text(UsersStrings.changePin),
            ),
            if (canDeactivate) ...[
              AppSpacing.horizontalSm,
              OutlinedButton(
                onPressed: () => onActiveToggled(!user.isActive),
                child: Text(
                  user.isActive
                      ? UsersStrings.deactivate
                      : UsersStrings.reactivate,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

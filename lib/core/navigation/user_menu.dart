import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/auth/permission.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';

/// Who is at the counter, and "Cambiar usuario" — BR-111.
///
/// Lives in `core/` because every screen's bar carries it, and features do not
/// import each other. "Usuarios" is listed for the administrator only (BR-113).
///
/// Signing out does not navigate: the router hears the current user change and
/// takes the screen to the sign-in by itself.
class UserMenu extends StatelessWidget {
  const UserMenu({required this.currentUser, super.key});

  final CurrentUser currentUser;

  @override
  Widget build(BuildContext context) {
    final user = currentUser.value;
    if (user == null) return const SizedBox.shrink();
    return PopupMenuButton<VoidCallback>(
      tooltip: AppStrings.switchUser,
      onSelected: (action) => action(),
      itemBuilder: (context) => [
        if (currentUser.can(Permission.manageUsers))
          PopupMenuItem(
            value: () => context.go('/users'),
            child: const ListTile(
              leading: Icon(Icons.group_outlined),
              title: Text(AppStrings.manageUsers),
            ),
          ),
        PopupMenuItem(
          value: currentUser.signOut,
          child: const ListTile(
            leading: Icon(Icons.logout),
            title: Text(AppStrings.switchUser),
          ),
        ),
      ],
      child: Chip(
        avatar: Icon(
          user.isAdmin ? Icons.badge_outlined : Icons.person_outline,
        ),
        label: Text.rich(
          TextSpan(
            text: user.name,
            style: AppTextStyles.bodyStrong,
            children: [
              TextSpan(
                text:
                    ' · ${user.isAdmin ? AppStrings.roleAdmin : AppStrings.roleAssistant}',
                style: AppTextStyles.caption,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

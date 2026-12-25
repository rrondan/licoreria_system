import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/auth/permission.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/navigation/app_shell.dart';
import 'package:licoreria_system/core/navigation/leave_questions.dart';

/// Who is at the counter, and "Cambiar usuario" — BR-111.
///
/// Lives in `core/` because every screen's bar carries it, and features do not
/// import each other. Every screen it lists is the administrator's (BR-113),
/// except "Licencia", which both roles open (BR-128).
///
/// Signing out does not navigate: the router hears the current user change and
/// takes the screen to the sign-in by itself.
///
/// Both ways ask first what they would drop: signing out, every page with
/// something half done; another screen, the one open in Catálogo, where they
/// all open (D47).
class UserMenu extends StatelessWidget {
  const UserMenu({
    required this.currentUser,
    required this.leaveQuestions,
    super.key,
  });

  final CurrentUser currentUser;
  final LeaveQuestions leaveQuestions;

  Future<void> _open(BuildContext context, String location) async {
    if (!await leaveQuestions.mayReplace(AppShell.catalogTab)) return;
    if (context.mounted) context.go(location);
  }

  Future<void> _switchUser() async {
    if (await leaveQuestions.maySignOut()) currentUser.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final user = currentUser.value;
    if (user == null) return const SizedBox.shrink();
    return PopupMenuButton<VoidCallback>(
      tooltip: AppStrings.switchUser,
      onSelected: (action) => action(),
      itemBuilder: (_) => [
        if (currentUser.can(Permission.manageUsers))
          PopupMenuItem(
            value: () => _open(context, '/users'),
            child: const ListTile(
              leading: Icon(Icons.group_outlined),
              title: Text(AppStrings.manageUsers),
            ),
          ),
        if (currentUser.can(Permission.configurePrinter))
          PopupMenuItem(
            value: () => _open(context, '/printer'),
            child: const ListTile(
              leading: Icon(Icons.print_outlined),
              title: Text(AppStrings.printerSettings),
            ),
          ),
        if (currentUser.can(Permission.editStore))
          PopupMenuItem(
            value: () => _open(context, '/store'),
            child: const ListTile(
              leading: Icon(Icons.storefront_outlined),
              title: Text(AppStrings.storeData),
            ),
          ),
        if (currentUser.can(Permission.manageBackups))
          PopupMenuItem(
            value: () => _open(context, '/backup'),
            child: const ListTile(
              leading: Icon(Icons.save_outlined),
              title: Text(AppStrings.backup),
            ),
          ),
        PopupMenuItem(
          value: () => _open(context, '/license'),
          child: const ListTile(
            leading: Icon(Icons.vpn_key_outlined),
            title: Text(AppStrings.license),
          ),
        ),
        if (currentUser.can(Permission.viewReports))
          PopupMenuItem(
            value: () => _open(context, '/reports'),
            child: const ListTile(
              leading: Icon(Icons.bar_chart),
              title: Text(AppStrings.reports),
            ),
          ),
        PopupMenuItem(
          value: _switchUser,
          child: const ListTile(
            leading: Icon(Icons.logout),
            title: Text(AppStrings.switchUser),
          ),
        ),
      ],
      // On the shell's dark bar: the name in n0, the role in n100, an n400
      // edge (ADR-0037, the 2026-12-10 amendment measures all three).
      child: Container(
        height: AppSpacing.xxl,
        padding: AppSpacing.horizontalPaddingMd,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: AppSpacing.borderRadiusMd,
          border: Border.all(color: AppColors.borderStrong),
        ),
        child: Text.rich(
          TextSpan(
            text: user.name,
            style: AppTextStyles.bodyStrong.copyWith(color: AppColors.n0),
            children: [
              TextSpan(
                text:
                    '${AppStrings.detailSeparator}'
                    '${user.isAdmin ? AppStrings.roleAdmin : AppStrings.roleAssistant}',
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.textOnDark,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

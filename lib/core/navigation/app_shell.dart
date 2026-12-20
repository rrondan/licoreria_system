import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/design_system/widgets/tocapu_stripe.dart';
import 'package:licoreria_system/core/navigation/leave_questions.dart';

/// The persistent shell of Phase 2 — ADR-0013. A dark bar with the six
/// sections, the copies that are missing and the receipts not printed (when
/// there are any), the cash session and who is at the counter, then the tocapu
/// stripe, then the section itself.
///
/// Each tab is a branch of a `StatefulShellRoute`, so it keeps its state: a
/// cart half built survives a trip to Catálogo and back. The tabs are out of
/// the keyboard's Tab order: the sale's one field keeps the focus, and no key
/// switches tabs yet (an open question in `docs/plan/status.md`).
class AppShell extends StatelessWidget {
  const AppShell({
    required this.navigationShell,
    required this.leaveQuestions,
    required this.backupStatus,
    required this.printStatus,
    required this.cashStatus,
    required this.userMenu,
    super.key,
  });

  /// Venta's place among the branches. Quick add is pushed over it.
  static const int saleTab = 0;

  /// Catálogo's place among the branches. The user menu's screens and the
  /// copies' open in it, over whatever it shows.
  static const int catalogTab = 1;

  final StatefulNavigationShell navigationShell;

  /// What the pages ask before the bar drops their half-done work.
  final LeaveQuestions leaveQuestions;

  /// A copy that failed or is due (BR-125), from the `backup` feature by way of
  /// the router. Empty while all is well.
  final Widget backupStatus;

  /// The receipts not printed, from the `printing` feature by way of the
  /// router. Empty while every receipt prints.
  final Widget printStatus;

  /// The cash session, from the `cash` feature by way of the router.
  final Widget cashStatus;

  /// Who is at the counter and "Cambiar usuario".
  final Widget userMenu;

  /// Tapping the open tab again goes back to its first screen, which drops the
  /// one over it: that one is asked first (D47.2).
  ///
  /// A screen pushed over it, as quick add over a sale, is popped: `go` would
  /// take it away without an answer to whoever pushed it, and the sale would
  /// wait for it for good, unable to charge.
  Future<void> _openTab(BuildContext context, int index) async {
    final isOpen = index == navigationShell.currentIndex;
    if (isOpen && !await leaveQuestions.mayReplace(index)) return;
    if (!context.mounted) return;
    final router = GoRouter.of(context);
    if (isOpen &&
        router.routerDelegate.currentConfiguration.last
            is ImperativeRouteMatch) {
      router.pop();
    }
    navigationShell.goBranch(index, initialLocation: isOpen);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ShellBar(
            currentIndex: navigationShell.currentIndex,
            onTabSelected: (index) => _openTab(context, index),
            backupStatus: backupStatus,
            printStatus: printStatus,
            cashStatus: cashStatus,
            userMenu: userMenu,
          ),
          const TocapuStripe(),
          Expanded(
            child: LeaveQuestionsScope(
              questions: leaveQuestions,
              child: navigationShell,
            ),
          ),
        ],
      ),
    );
  }
}

/// The dark bar itself, without the router, for widget tests.
///
/// n900 under everything; tabs in n100, the open one n0 and bold with a corn
/// line under it. Corn is a fill here, never text (ADR-0037).
@visibleForTesting
class ShellBar extends StatelessWidget {
  const ShellBar({
    required this.currentIndex,
    required this.onTabSelected,
    required this.cashStatus,
    required this.userMenu,
    this.backupStatus = const SizedBox.shrink(),
    this.printStatus = const SizedBox.shrink(),
    super.key,
  });

  /// In the order of the router's branches.
  static const List<String> tabs = [
    AppStrings.tabSale,
    AppStrings.tabCatalog,
    AppStrings.tabCash,
    AppStrings.tabSales,
    AppStrings.tabCustomers,
    AppStrings.tabPurchases,
  ];

  final int currentIndex;
  final ValueChanged<int> onTabSelected;

  /// These two draw their own gap after them when they show: they are empty
  /// most of the time.
  final Widget backupStatus;
  final Widget printStatus;
  final Widget cashStatus;
  final Widget userMenu;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.n900,
      child: SizedBox(
        height: AppSpacing.tabBarHeight,
        child: Padding(
          padding: AppSpacing.horizontalPaddingLg,
          child: Row(
            children: [
              const Text(AppStrings.brand, style: AppTextStyles.brand),
              AppSpacing.horizontalXl,
              for (final (index, label) in tabs.indexed)
                _Tab(
                  label: label,
                  isActive: index == currentIndex,
                  onTap: () => onTabSelected(index),
                ),
              const Spacer(),
              backupStatus,
              printStatus,
              cashStatus,
              AppSpacing.horizontalLg,
              userMenu,
            ],
          ),
        ),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  final String label;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ExcludeFocus(
      child: Semantics(
        selected: isActive,
        button: true,
        child: InkWell(
          onTap: onTap,
          hoverColor: AppColors.n800,
          child: Container(
            height: AppSpacing.tabBarHeight,
            padding: AppSpacing.horizontalPaddingLg,
            alignment: Alignment.center,
            // In front, so the line takes no room and the label does not move.
            foregroundDecoration: isActive
                ? const BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: AppColors.corn,
                        width: AppSpacing.tabIndicatorHeight,
                      ),
                    ),
                  )
                : null,
            child: Text(
              label,
              style: isActive
                  ? AppTextStyles.tab.copyWith(
                      color: AppColors.n0,
                      fontWeight: FontWeight.w700,
                    )
                  : AppTextStyles.tab,
            ),
          ),
        ),
      ),
    );
  }
}

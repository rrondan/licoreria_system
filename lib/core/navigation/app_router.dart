import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/presentation/pages/bulk_load_page.dart';
import 'package:licoreria_system/features/catalog/presentation/pages/catalog_page.dart';
import 'package:licoreria_system/features/catalog/presentation/pages/category_management_page.dart';
import 'package:licoreria_system/features/catalog/presentation/pages/product_form_page.dart';
import 'package:licoreria_system/features/catalog/presentation/pages/quick_add_page.dart';

/// The application's only navigation mechanism — ADR-0013.
///
/// Phase 1 forces the adoption the ADR predicted: `catalog`'s read-only screen
/// was Phase 0's only screen, so `main.dart` used `home:` and there was nothing
/// to route between. The product form is the second screen, and rule 1 —
/// **every screen is declared here, no exceptions** — starts applying from this
/// commit on.
///
/// No `StatefulShellRoute` yet: that is for the persistent sidebar/top-menu
/// shell the ADR itself defers to Phase 2, once there is more than one section
/// to switch between. A flat route list is the whole mechanism Phase 1 needs.
///
/// Packaging edits are **not** routes (rule 4): they are a `showDialog` over the
/// product form, because they do not change context and must be cancellable
/// back to exactly where the shopkeeper was — the same reasoning the ADR gives
/// for checkout and session-close dialogs in Phase 2.
///
/// **Every catalog sub-screen is a child of `/`, never a sibling.** With
/// `context.go`, the page stack is built from the route *tree*: a sibling route
/// yields a one-page stack, so the `AppBar` has nothing to pop and draws no back
/// button — the shopkeeper was stranded in quick add and category management
/// with no way out short of saving (found in the first Windows walkthrough,
/// 2026-12-08). As children, `go('/categories')` yields `[catalog, categories]`:
/// the back button appears on its own, and bulk load's `PopScope` exit
/// confirmation finally has a pop to guard. The URLs are unchanged.
final GoRouter appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const CatalogPage(),
      routes: [
        GoRoute(
          path: 'products/new',
          builder: (context, state) => QuickAddPage(
            initialBarcode: state.uri.queryParameters['barcode'],
          ),
        ),
        GoRoute(
          path: 'products/:id/edit',
          builder: (context, state) =>
              ProductFormPage(productId: state.pathParameters['id']),
        ),
        GoRoute(
          path: 'categories',
          builder: (context, state) => const CategoryManagementPage(),
        ),
        GoRoute(
          path: 'bulk-load',
          builder: (context, state) => const BulkLoadPage(),
        ),
      ],
    ),
  ],
  // Tokens and centralized strings, never hardcoded text or Colors.red — rule 7
  // corrects the one thing the reference project's errorBuilder got wrong.
  errorBuilder: (context, state) => Scaffold(
    body: Center(
      child: Padding(
        padding: AppSpacing.pagePadding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              CatalogStrings.routeNotFoundTitle,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            AppSpacing.verticalMd,
            const Text(CatalogStrings.routeNotFoundMessage),
            AppSpacing.verticalLg,
            FilledButton(
              onPressed: () => context.go('/'),
              child: const Text(CatalogStrings.goToCatalog),
            ),
          ],
        ),
      ),
    ),
  ),
);

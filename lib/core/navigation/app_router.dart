import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/auth/permission.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/navigation/needs_administrator_screen.dart';
import 'package:licoreria_system/core/navigation/user_menu.dart';
import 'package:licoreria_system/features/cash/presentation/pages/cash_page.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/presentation/pages/bulk_load_page.dart';
import 'package:licoreria_system/features/catalog/presentation/pages/catalog_page.dart';
import 'package:licoreria_system/features/catalog/presentation/pages/category_management_page.dart';
import 'package:licoreria_system/features/catalog/presentation/pages/product_form_page.dart';
import 'package:licoreria_system/features/catalog/presentation/pages/quick_add_page.dart';
import 'package:licoreria_system/features/users/presentation/pages/create_admin_page.dart';
import 'package:licoreria_system/features/users/presentation/pages/recover_pin_page.dart';
import 'package:licoreria_system/features/users/presentation/pages/sign_in_page.dart';
import 'package:licoreria_system/features/users/presentation/pages/users_page.dart';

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
///
/// **Signing in — Phase 2 (ADR-0036, BR-111).** Nothing but the three screens
/// in [signedOutLocations] opens until someone is signed in; [appRedirect] sends
/// everything else to `/sign-in`, and sends a signed-in user away from those
/// three. The router listens to [CurrentUser], so signing in or "Cambiar
/// usuario" moves the screen without any page navigating itself.
///
/// **Screens reserved for the administrator** are wrapped by `restricted`: an
/// assistant who reaches one by a stale route sees "Necesita al administrador"
/// instead of the data (BR-113). The buttons that lead there are hidden too,
/// and the use cases check the role a third time.
///
/// Built by a function rather than held in a global, because it needs the
/// [CurrentUser] and `getIt` is not called from here (ADR-0005 rule 5):
/// `main()` resolves it and passes it in.
GoRouter buildAppRouter(CurrentUser currentUser) {
  Widget restricted(Permission permission, Widget page) =>
      currentUser.can(permission) ? page : const NeedsAdministratorScreen();

  return GoRouter(
    initialLocation: '/',
    refreshListenable: _StreamListenable(currentUser.changes),
    redirect: (context, state) =>
        appRedirect(currentUser, state.matchedLocation),
    routes: [
      GoRoute(
        path: '/sign-in',
        builder: (context, state) => const SignInPage(),
      ),
      GoRoute(
        path: '/setup',
        builder: (context, state) => const CreateAdminPage(),
      ),
      GoRoute(
        path: '/recover',
        builder: (context, state) => const RecoverPinPage(),
      ),
      GoRoute(
        path: '/',
        builder: (context, state) => CatalogPage(
          canEdit: currentUser.can(Permission.editCatalog),
          cashStatus: const CashStatusEntry(),
          userMenu: UserMenu(currentUser: currentUser),
        ),
        routes: [
          GoRoute(
            path: 'products/new',
            builder: (context, state) => restricted(
              Permission.editCatalog,
              QuickAddPage(
                initialBarcode: state.uri.queryParameters['barcode'],
              ),
            ),
          ),
          GoRoute(
            path: 'products/:id/edit',
            builder: (context, state) => restricted(
              Permission.editCatalog,
              ProductFormPage(productId: state.pathParameters['id']),
            ),
          ),
          GoRoute(
            path: 'categories',
            builder: (context, state) => restricted(
              Permission.editCatalog,
              const CategoryManagementPage(),
            ),
          ),
          GoRoute(
            path: 'bulk-load',
            builder: (context, state) =>
                restricted(Permission.editCatalog, const BulkLoadPage()),
          ),
          // Both roles open, record and close the cash session (BR-110).
          GoRoute(path: 'cash', builder: (context, state) => const CashPage()),
          GoRoute(
            path: 'users',
            builder: (context, state) => restricted(
              Permission.manageUsers,
              UsersPage(currentUserId: currentUser.value?.id),
            ),
          ),
        ],
      ),
    ],
    // Tokens and centralized strings, never hardcoded text or Colors.red — rule
    // 7 corrects the one thing the reference project's errorBuilder got wrong.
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
}

/// The screens that open before anyone is signed in.
const Set<String> signedOutLocations = {'/sign-in', '/setup', '/recover'};

/// Where [location] should go instead, or `null` to stay — BR-111.
///
/// Signed out: anywhere but [signedOutLocations] goes to `/sign-in`.
/// Signed in: those three go to the catalog.
@visibleForTesting
String? appRedirect(CurrentUser currentUser, String location) {
  final isOpen = signedOutLocations.contains(location);
  if (!currentUser.isSignedIn) return isOpen ? null : '/sign-in';
  return isOpen ? '/' : null;
}

/// Adapts [CurrentUser.changes] to the `Listenable` `refreshListenable` wants.
/// [CurrentUser] stays pure Dart so `domain/` can read it.
class _StreamListenable extends ChangeNotifier {
  _StreamListenable(Stream<Object?> stream) {
    _subscription = stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<Object?> _subscription;

  @override
  void dispose() {
    unawaited(_subscription.cancel());
    super.dispose();
  }
}

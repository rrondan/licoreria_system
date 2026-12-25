import 'dart:async';

// Flutter has a page of that name, for the licenses of its packages.
import 'package:flutter/material.dart' hide LicensePage;
import 'package:go_router/go_router.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/auth/permission.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/navigation/app_shell.dart';
import 'package:licoreria_system/core/navigation/leave_questions.dart';
import 'package:licoreria_system/core/navigation/needs_administrator_screen.dart';
import 'package:licoreria_system/core/navigation/user_menu.dart';
import 'package:licoreria_system/core/store/store_presence.dart';
import 'package:licoreria_system/features/backup/presentation/pages/backup_page.dart';
import 'package:licoreria_system/features/backup/presentation/pages/backup_status_entry.dart';
import 'package:licoreria_system/features/cash/presentation/pages/cash_page.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/presentation/pages/bulk_load_page.dart';
import 'package:licoreria_system/features/catalog/presentation/pages/catalog_page.dart';
import 'package:licoreria_system/features/catalog/presentation/pages/category_management_page.dart';
import 'package:licoreria_system/features/catalog/presentation/pages/product_form_page.dart';
import 'package:licoreria_system/features/catalog/presentation/pages/quick_add_page.dart';
import 'package:licoreria_system/features/customers/presentation/pages/customers_page.dart';
import 'package:licoreria_system/features/license/presentation/pages/license_page.dart';
import 'package:licoreria_system/features/printing/presentation/pages/print_status_entry.dart';
import 'package:licoreria_system/features/printing/presentation/pages/printer_settings_page.dart';
import 'package:licoreria_system/features/purchases/presentation/pages/purchase_page.dart';
import 'package:licoreria_system/features/purchases/presentation/pages/suppliers_page.dart';
import 'package:licoreria_system/features/reports/presentation/pages/reports_page.dart';
import 'package:licoreria_system/features/sales/presentation/pages/sale_page.dart';
import 'package:licoreria_system/features/sales/presentation/pages/sales_list_page.dart';
import 'package:licoreria_system/features/store/presentation/pages/store_settings_page.dart';
import 'package:licoreria_system/features/store/presentation/pages/store_setup_page.dart';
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
/// **The persistent shell (Phase 2, 2026-12-10).** The `StatefulShellRoute` the
/// ADR deferred to Phase 2 arrived with the third section: Venta, Catálogo,
/// Caja, Ventas (F7, 2026-12-11), Clientes (F9, 2026-12-12) and Compras (F5,
/// 2026-12-16) are its branches, under [AppShell]'s dark bar. Compras has one
/// sub-screen, "Proveedores" (`/purchases/suppliers`), its child as the
/// catalog's sub-screens are children of `/`. Each branch keeps its own stack and state, so leaving a half-built
/// sale for the catalog and coming back finds the cart as it was. The catalog
/// is still the home screen (`/`). Sign-in, setup and recovery stay outside
/// the shell: nobody is at the counter yet.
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
/// **Signing in — Phase 2 (ADR-0036, BR-111).** Nothing but the screens in
/// [signedOutLocations] opens until someone is signed in; [appRedirect] sends
/// everything else to `/sign-in`, and sends a signed-in user away from them.
/// The router listens to [CurrentUser], so signing in or "Cambiar usuario"
/// moves the screen without any page navigating itself.
///
/// **First-run setup — Phase 3 (F10).** Sign-in goes to `/setup` when there are
/// no users, and [appRedirect] starts it on the store's data while there is
/// none: [StorePresence] is where it is asked. The two steps belong to two
/// features, so they are joined here.
///
/// **Screens reserved for the administrator** are wrapped by `restricted`: an
/// assistant who reaches one by a stale route sees "Necesita al administrador"
/// instead of the data (BR-113). The buttons that lead there are hidden too,
/// and the use cases check the role a third time.
///
/// Built by a function rather than held in a global, because it needs the
/// [CurrentUser] and the [StorePresence], and `getIt` is not called from here
/// (ADR-0005 rule 5): `main()` resolves them and passes them in.
GoRouter buildAppRouter(CurrentUser currentUser, StorePresence storePresence) {
  final leaveQuestions = LeaveQuestions();

  Widget restricted(Permission permission, Widget page) =>
      currentUser.can(permission) ? page : const NeedsAdministratorScreen();

  return GoRouter(
    initialLocation: '/',
    refreshListenable: _StreamListenable(currentUser.changes),
    redirect: (context, state) =>
        appRedirect(currentUser, storePresence, state.matchedLocation),
    routes: [
      GoRoute(
        path: '/sign-in',
        builder: (context, state) => const SignInPage(),
      ),
      GoRoute(
        path: '/setup',
        builder: (context, state) =>
            CreateAdminPage(onBack: () => context.go('/setup/store')),
      ),
      GoRoute(
        path: '/setup/store',
        builder: (context, state) => StoreSetupPage(
          // Signed in, this is not the first run: the administrator goes to
          // the printer too, but is offered to open the cash session (BR-75).
          onSaved: () =>
              context.go(currentUser.isSignedIn ? '/printer' : '/setup'),
          // Signed out, this screen may stay open: it is where the first run
          // starts. So the sign-in has to be asked for, and after signing out,
          // or [appRedirect] would send the administrator back here.
          onSwitchUser: currentUser.isSignedIn
              ? () {
                  currentUser.signOut();
                  context.go('/sign-in');
                }
              : null,
        ),
      ),
      GoRoute(
        path: '/recover',
        builder: (context, state) => const RecoverPinPage(),
      ),
      // The persistent shell (ADR-0013, 2026-12-10): one branch per tab, each
      // keeping its own stack, so a cart half built survives a trip to the
      // catalog. Branch order is tab order: Venta, Catálogo, Caja, Ventas,
      // Clientes.
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) => AppShell(
          navigationShell: navigationShell,
          leaveQuestions: leaveQuestions,
          backupStatus: BackupStatusEntry(
            onOpen: currentUser.can(Permission.manageBackups)
                ? () async {
                    if (!await leaveQuestions.mayReplace(AppShell.catalogTab)) {
                      return;
                    }
                    if (context.mounted) context.go('/backup');
                  }
                : null,
          ),
          printStatus: const PrintStatusEntry(),
          cashStatus: CashStatusEntry(
            offersToOpen: state.uri.toString() != setupEndLocation,
          ),
          userMenu: UserMenu(
            currentUser: currentUser,
            leaveQuestions: leaveQuestions,
          ),
        ),
        branches: [
          StatefulShellBranch(
            routes: [
              // Both roles sell (BR-110). Quick add from a sale is open to
              // both too: BR-114 lets the assistant create the unknown
              // product, and the use case marks it pending review. It is
              // pushed over the sale and pops back to it, so the cart is
              // still there.
              GoRoute(
                path: '/sale',
                builder: (context, state) => const SalePage(),
                routes: [
                  GoRoute(
                    path: 'new-product',
                    builder: (context, state) => QuickAddPage(
                      initialBarcode: state.uri.queryParameters['barcode'],
                      returnsToSale: true,
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/',
                builder: (context, state) => CatalogPage(
                  canEdit: currentUser.can(Permission.editCatalog),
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
                    builder: (context, state) => restricted(
                      Permission.editCatalog,
                      const BulkLoadPage(),
                    ),
                  ),
                  GoRoute(
                    path: 'users',
                    builder: (context, state) => restricted(
                      Permission.manageUsers,
                      UsersPage(currentUserId: currentUser.value?.id),
                    ),
                  ),
                  // F10 steps 2 and 3, the administrator's (decided
                  // 2026-12-11).
                  GoRoute(
                    path: 'printer',
                    builder: (context, state) => restricted(
                      Permission.configurePrinter,
                      const PrinterSettingsPage(),
                    ),
                  ),
                  GoRoute(
                    path: 'store',
                    builder: (context, state) => restricted(
                      Permission.editStore,
                      const StoreSettingsPage(),
                    ),
                  ),
                  GoRoute(
                    path: 'backup',
                    builder: (context, state) => restricted(
                      Permission.manageBackups,
                      const BackupPage(),
                    ),
                  ),
                  // Both roles: either of them may load it (BR-128).
                  GoRoute(
                    path: 'license',
                    builder: (context, state) => const LicensePage(),
                  ),
                  GoRoute(
                    path: 'reports',
                    builder: (context, state) =>
                        restricted(Permission.viewReports, const ReportsPage()),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              // Both roles open, record and close the cash session (BR-110).
              GoRoute(
                path: '/cash',
                builder: (context, state) => const CashPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              // F7. Both roles see every sale of the session and void their
              // own; the administrator voids any (BR-110). The use case checks
              // who, so the route needs no restriction.
              GoRoute(
                path: '/sales',
                builder: (context, state) => const SalesListPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              // F9. Both roles see every customer and take tab payments; the
              // rest is the administrator's (BR-80, BR-113). The page hides
              // those buttons and the use cases check who.
              GoRoute(
                path: '/customers',
                builder: (context, state) => const CustomersPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              // F5. Both roles see the tab: the assistant records a purchase
              // with the administrator's PIN (BR-115), and the page shows her
              // only the authorization panel until then (BR-110). The page
              // creates its bloc, so "Cambiar usuario", which leaves the
              // shell, discards the purchase being written once she says so.
              GoRoute(
                path: '/purchases',
                builder: (context, state) => const PurchasePage(),
                routes: [
                  // BR-127: a child, so its back arrow pops to the purchase,
                  // which the branch keeps as she left it.
                  GoRoute(
                    path: 'suppliers',
                    builder: (context, state) => restricted(
                      Permission.manageSuppliers,
                      const SuppliersPage(),
                    ),
                  ),
                ],
              ),
            ],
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
const Set<String> signedOutLocations = {
  '/sign-in',
  '/setup',
  '/setup/store',
  '/recover',
};

/// Where the first-run setup ends: the printer, for her to choose it. The
/// query is what tells this entry from any other, so that the app does not
/// offer to open a cash session before there is anything to sell (BR-75).
@visibleForTesting
const String setupEndLocation = '/printer?after=setup';

/// Where [location] should go instead, or `null` to stay — BR-111, BR-121.
///
/// Signed out: anywhere but [signedOutLocations] goes to `/sign-in`, and the
/// setup starts on the store's data while there is none.
///
/// Signed in: those go to the catalog, but `/setup`, where the setup ends, goes
/// on to the printer. Without the store's data the administrator is asked for
/// it first; the assistant, who cannot capture it, sells meanwhile.
@visibleForTesting
String? appRedirect(
  CurrentUser currentUser,
  StorePresence storePresence,
  String location,
) {
  final isOpen = signedOutLocations.contains(location);
  final needsStore = !storePresence.isSetUp;
  if (!currentUser.isSignedIn) {
    if (!isOpen) return '/sign-in';
    return location == '/setup' && needsStore ? '/setup/store' : null;
  }
  if (needsStore && currentUser.can(Permission.editStore)) {
    return location == '/setup/store' ? null : '/setup/store';
  }
  if (location == '/setup' && currentUser.can(Permission.configurePrinter)) {
    return setupEndLocation;
  }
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

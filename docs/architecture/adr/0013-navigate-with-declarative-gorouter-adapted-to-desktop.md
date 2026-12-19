# ADR-0013: Navigate with declarative GoRouter, adapted to desktop

Status: Accepted
Date: 2026-08-12

> It was *Proposed* while it was believed to depend on a pending UX decision (fixed sidebar vs top
> menu vs tabs). It does not: the seven rules below hold with any of the three, because all of them
> are implemented as a `StatefulShellRoute` and only the navigation widget passed as `builder`
> changes. The concrete visual choice is made when building Phase 2 and does **not** require a new
> ADR.

## Context

A desktop POS navigates differently from a mobile app: one main work area (the sale), sections that
alternate (inventory, cash, reports, settings) and **modal dialogs** for one-off operations
(checkout, opening/closing the session, stock adjustment). There is no back gesture, there is a
keyboard and a mouse, and the window can be resized.

The reference project uses GoRouter, but its navigation solution is its weakest part and is not
transferable as-is. It has only 4 flat routes and, for the sections, it **reimplements a navigation
stack by hand** inside a single page: a `List<List<Widget>>` with its own `push`/`pop`, a
`ValueNotifier` to force rebuilds, an `IndexedStack` and a `PopScope`. **Two navigation systems**
coexist, and the inner screens of each section **have no URL** and no entry in the router.

## Decision

Use GoRouter as the **only** navigation mechanism, with these rules:

1. **Every** screen is declared in the router and has a route. Mounting screens outside the router
   via manual widget stacks is forbidden.
2. For the persistent layout (sidebar or top menu), a real **`ShellRoute`/`StatefulShellRoute`** is
   used, not a container page with a hand-rolled `IndexedStack`. `StatefulShellRoute` provides
   per-section state preservation, which is exactly what the reference project's manual stack was
   trying to achieve.
3. **All mobile machinery is removed**: `BottomNavigationBar`, `SystemChrome`, status bar
   configuration, `Platform.isIOS`, `SafeArea` as a general pattern. On desktop, navigation is a
   persistent side or top bar.
4. Operational **modal dialogs** (checkout, session close) are not navigation routes: they are
   `showDialog` over the current screen, because conceptually they do not change context and must be
   cancellable, returning focus exactly where it was. Exception: if an operation needs to be linkable
   or to survive a restart, then it is a route.
5. Guards are implemented in `redirect`. New rule: `redirect` **receives its dependencies injected**,
   it does not call `getIt` internally (ADR-0005, rule 5).
6. **Keyboard** navigation is a first-class requirement: shortcuts for the sections and for
   confirming/cancelling in modals. There is no precedent in the reference project; it is designed
   from scratch.
7. The `errorBuilder` with hardcoded text and colors is removed: the error screen uses tokens
   (ADR-0010) and centralized strings (ADR-0012).

### Amendment 2026-12-10 — the Phase 2 shell is built

Rule 2's persistent layout arrived with the sale screen, as the decision anticipated. What was
built, and why:

- **A `StatefulShellRoute.indexedStack` with three branches, in tab order: Venta (`/sale`),
  Catálogo (`/`), Caja (`/cash`).** Each branch keeps its own stack and state, so a cart half built
  survives a trip to the catalog and back (covered by `app_shell_test.dart`). `indexedStack` rather
  than a custom container: rule 2 exists to stop a hand-rolled `IndexedStack`.
- **`AppShell` (`lib/core/navigation/`) draws one dark bar over every signed-in screen:** the
  wordmark, the three tabs, the cash session's state and the user chip, then the tocapu stripe (its
  values are ADR-0037 §10's). Sign-in, setup and recovery stay outside the shell: nobody is at the
  counter yet.
- **The catalog stays the home screen** (`/`). Its sub-screens and "Usuarios" are still children of
  `/`, now inside the Catálogo branch, so they keep their back button to it. The tab roots (Venta,
  Catálogo, Caja) have no back arrow and no white bar of their own: the tab names them. A sub-screen
  keeps its white `AppBar`, with a plain line under it instead of the stripe.
- **Quick add from a sale (BR-93) lives in the Venta branch** (`/sale/new-product`). It is pushed
  over the sale and pops back to it with the cart intact.
- **Going to another section switches tab, it does not push.** "Ir a caja" on the sale's banner is
  `context.go('/cash')`. The sale's branch keeps its cart, so the old reason to push across sections
  is gone.
- **The tabs are out of the keyboard's Tab order.** The sale's one field keeps the focus (BR-92).
  Rule 6's section shortcuts are **not** built: F1 to F12 are taken on the sale screen, and the
  developer chose on 2026-12-10 to leave the keys open. It is an open question in
  `docs/plan/status.md`.

### Amendment 2026-12-11 — a fourth tab, Ventas

The sales list with voiding (F7) is the fourth branch, after Caja: **Ventas (`/sales`)**. The
developer chose on 2026-12-10 a tab of its own rather than a section inside Caja, because it is
looked at often. Both roles open it (BR-110): the void's "whose sale" check is the use case's, so
the route needs no restriction. Everything else in the amendment above holds for four tabs as for
three.

### Amendment 2026-12-12 — a fifth tab, Clientes

The customers and their tabs (F9) are the fifth branch, after Ventas: **Clientes (`/customers`)**.
The developer chose it on 2026-12-12. Both roles open it, because both take tab payments (BR-110);
registering and editing customers is the administrator's, so the page hides those buttons and the
use cases check who (BR-113).

### Amendment 2026-12-16 — a sixth tab, Compras, and its sub-screen

Merchandise intake (F5) is the sixth branch, after Clientes: **Compras (`/purchases`)**. The project
owner decided it on 2026-12-16 (spec merchandise-intake). Both roles open it: the assistant records
a purchase only with the administrator's PIN typed on the spot (BR-115), so the page shows them the
authorization panel until then, and the route needs no restriction. The page creates its own bloc,
so "Cambiar usuario", which leaves the shell, discards the purchase being written.

Compras has one sub-screen, **"Proveedores" (`/purchases/suppliers`)**, decided by the project owner
the same day (spec suppliers). It is a **child of `/purchases`**, as the catalog's sub-screens are
children of `/`, and the administrator opens it from a button at the end of the purchase's title
row. Its back arrow goes to `/purchases`, and the branch keeps the purchase being written as she
left it: its lines, its document and its supplier. It is the
administrator's alone: the route shows anyone else that it needs the administrator (BR-113). It is
not a seventh tab, because only a purchase uses suppliers and the bar holds six tabs at 1366×768
(ADR-0038).

Everything else in the 2026-12-10 amendment holds for six tabs as for three.

> **Note, 2026-12-19 — the bar asks before it drops a page's work.** A detail of the shell; the decision does not
> change. "Cambiar usuario" takes the whole shell away, and tapping the open tab, the user menu's screens and the
> copies' warning replace Catálogo's screen with `go`. None of them is a pop, so a page's `PopScope` never gets to
> ask. The pages with something to lose register their question with the shell (`LeaveQuestions`,
> `lib/core/navigation/leave_questions.dart`), and the bar asks it before it acts (BR-111, BR-115). go_router's
> `GoRoute.onExit` does not fit: it also runs when another tab opens, which keeps the page, and on "Cambiar
> usuario" it runs after the user has signed out. The one screen the open tab does pop is a pushed one, quick add:
> whoever pushed it waits for its answer, and `go` never gives it.

## Alternatives considered

**`Navigator` 1.0 with named routes and imperative `push`/`pop`.**
Rejected because navigation state ends up implicit in a mutable stack and redirections (for example,
blocking inventory if the cash session is closed) get scattered across the `push` calls. GoRouter
concentrates that logic in `redirect`. Honest trade-off: for a desktop app with no real deep
linking, much of GoRouter's value (URLs, deep links, web) goes unused, and `Navigator` would be
simpler. GoRouter is preferred for the centralized `redirect` and for continuity of patterns.

**Replicating the reference project's pattern: a container with `IndexedStack` and manual per-section
stacks.**
Explicitly rejected. It is the source of its worst defects: the container page accumulates 324 lines
(more than double the limit that project itself declared), mixes navigation with role logic and
status bar configuration, and leaves screens with no route and no URL — invisible to the router,
impossible to link and impossible to test in isolation. `StatefulShellRoute` solves the same problem
(preserving per-section state) as part of the router.

**No router: a single `Scaffold` with `setState` swapping the content.**
Rejected, although for a POS with one main screen it is defensible and would be the simplest option.
It is rejected because the secondary sections (reports, settings, history) and the conditional
guards would grow as `if`s inside `build`, and because it would lose any possibility of testing
navigation separately. Reconsiderable if the POS turned out to have literally one screen.

## Consequences

### Positive

- A single navigation system: the confusion of two coexisting mechanisms is not repeated.
- Every screen has a route, and is therefore reachable in tests and debuggable.
- `redirect` centralizes the guards (for example, not allowing sales with the session closed).
- `StatefulShellRoute` provides per-section state preservation with no in-house code, removing ~40
  lines of manual stack management.
- Removing the mobile machinery deletes code that on Windows is a no-op or simply inapplicable.

### Negative and accepted costs

- GoRouter is a dependency whose API has changed notably between major versions; an upgrade may
  require migration.
- For desktop with no deep linking, part of its complexity adds nothing: you pay the learning curve
  without using the main benefit.
- Rule 4 (modals outside the router) introduces **two ways** of showing UI and therefore a judgement
  call in each case. It is deliberate, but it is an exception to rule 1 and the criterion has to be
  documented.
- Keyboard navigation (rule 6) is new work with no precedent: focus management, shortcuts and their
  interaction with the barcode scanner, which behaves like a keyboard. There is a real risk of
  conflict between shortcuts and scanning; `docs/hardware/hid-scanner.md` defines the discrimination
  heuristic.
- `redirect` runs on every navigation: if it queries the database, it must be cheap or cached. In the
  reference project it queries preferences (synchronous and cheap); with drift it would need care.

## Empirical evidence

From the audited codebase:

**What is kept**
- A centralized `GoRouter` with a global `navigatorKey`, a guard in `redirect` with conditional
  redirection in both directions — the pattern replicated for "session open/closed" — and routes with
  a path parameter with typed extraction.
- A `Stream` → `Listenable` bridge wired as `refreshListenable`, so the router reacts to state
  changes. The mechanism is directly reusable for reacting to the cash session state.

**What is discarded, with its measured cost**
- A hand-rolled navigation stack (`List<List<Widget>>` with its own `push`/`pop`/`canPop`) plus a
  `ValueNotifier` + `ValueListenableBuilder` + `IndexedStack` to simulate the state preservation that
  `StatefulShellRoute` provides out of the box: ~40 lines of code the library already solves.
- A **324-line** container page mixing navigation, a `switch` over indices and roles,
  mobile-exclusive APIs (`dart:io`, `SystemChrome`, `Platform.isIOS`, status bar) and a
  `BottomNavigationBar` hidden on desktop.
- **2 screens with no route in the router**, mounted only by the manual stack: invisible, not
  linkable and not testable in isolation.
- An `errorBuilder` with hardcoded text and `Colors.red` (motivates rule 7) and a `getIt` call inside
  `redirect` (motivates rule 5).
- **The router has no tests at all**, even though the guard is critical logic (see ADR-0018).

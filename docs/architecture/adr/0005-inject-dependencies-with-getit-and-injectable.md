# ADR-0005: Inject dependencies with GetIt + Injectable in a single container

Status: Accepted
Date: 2026-08-12

## Context

The POS needs to assemble in one place: the drift database (one instance, opened at startup), the
DAOs, the repositories, the use cases, the BLoCs, the printer service (which owns a native resource)
and the preferences service. We also need to be able to **substitute** the printer and the database
with test doubles, given that development will probably not happen on Windows with the printer
plugged in.

The reference project uses `get_it` + `injectable` with 73 registrations and a single flat
container, no scopes. It works, and the consumption pattern
(`BlocProvider(create: (_) => getIt<XBloc>())`) is uniform across its 9 features.

## Decision

Use `get_it` as a service locator with `injectable` to generate registrations from annotations.

1. A **single global container**, no scopes. One process on one PC does not justify `pushNewScope`,
   environments or `@Named`.
2. `configureDependencies()` is invoked in `main()` **before** `runApp`.
3. Lifecycles, by component type:
   - `@lazySingleton` — repositories, datasources/DAOs, use cases, services (printer, logger,
     preferences).
   - `@singleton` + `@preResolve` — the drift database instance and preferences, which must be ready
     and open before the first frame.
   - `@injectable` (factory) — **every BLoC**: a new instance per screen, so no screen inherits
     another's state.
4. Consumption in the UI exclusively via `BlocProvider(create: (_) => getIt<XBloc>())`, and
   `context.read<XBloc>()` for subsequent events.
5. `getIt` is **not** called from inside widgets, from the router or from the domain layer:
   everything else receives its dependencies via the constructor.
6. `preferRelativeImports: false` in `@InjectableInit`, consistent with ADR-0001's absolute-imports
   rule.

## Alternatives considered

**Manual constructor injection, no container** (wiring the graph by hand in `main()`).
Rejected on graph size. In the reference project the generated graph is 518 lines and 73
registrations; by hand it would be an enormous file, edited on every new feature, with construction
order as a constant source of errors. It is the most honest alternative conceptually (no global
locator, everything explicit), which is why its spirit is preserved in rule 5: only the composition
root uses `getIt`.

**`provider`/`Riverpod` as the injection mechanism as well as state.**
Rejected because it would tie injection to the widget tree: `BuildContext` would be needed to obtain
a repository or the printer service, and that complicates access from code with no context (a
background sync task, database startup, handling the printer's native resource). With GetIt those
consumers do not need `BuildContext`.

**GetIt without Injectable** (manual registration inside a container).
Rejected because manually registering ~70 dependencies has to be kept in sync by hand with every
constructor that changes, and the compiler does not catch the drift until runtime. Accepted
trade-off: one more generator in the `build_runner` cycle (ADR-0016).

## Consequences

### Positive

- Substituting the printer or the database with a fake in a test is just registering another
  implementation: it makes testing the whole POS without hardware or Windows possible.
- The graph maintains itself: adding a parameter to a repository constructor requires editing no
  registration.
- BLoCs as `factory` avoid the hardest bug to diagnose in a register app: a screen reopening with
  the previous screen's state.
- Dependency access without `BuildContext`, needed for database startup and for phase 6 sync.

### Negative and accepted costs

- **GetIt is a service locator, not real dependency injection**: dependencies are not visible in the
  consumer's signature, and nothing prevents calling `getIt<X>()` from anywhere at compile time.
  Rule 5 is a convention, not a guarantee; the reference project already breaks it inside its
  router's `redirect`.
- Resolution failures are **runtime, not compile-time**: an unregistered dependency blows up when
  the screen opens. Partial mitigation: `@preResolve` failures happen at startup, not mid-sale.
- Mutable global state: in tests the container has to be reset between cases or state leaks.
- Risk of type collisions: if two features declare classes with the same name, registration depends
  on the generated import alias. In the reference project this is an **active** problem (4
  homonymous classes between two sibling features), mitigable with unique class names and by not
  duplicating slices.
- The flat container does not prevent a phase 6 dependency (Supabase) from being registered as an
  eager singleton and slowing startup; that needs watching.

## Empirical evidence

From the audited codebase:

**The pattern, and proof that a flat container suffices**
- **73 registrations generated across 518 lines**: 35 `@lazySingleton`, 37 `factory`, 1 `singleton`.
- **Zero `pushNewScope`, `@Named` or `@Environment` anywhere in the codebase**: the flat container
  was enough for 9 features, which supports rule 1.
- A module with `@preResolve` for the preferences instance, resolved before `runApp`: exactly the
  pattern the drift database will use.
- Registration against the interface rather than the implementation
  (`@LazySingleton(as: MyContract)`), applied uniformly.
- The `BlocProvider(create: (_) => getIt<XBloc>())` consumption pattern uniform across all 9
  features.

**What motivates rules 5 and 6**
- A `getIt<...>()` call inside the router's `redirect`, instead of receiving the dependency
  injected: rule 5 broken in the place with the most impact (it runs on every navigation).
- `preferRelativeImports: true` declared in the generator configuration, contradicting the project's
  own absolute-imports rule.
- 2 pairs of homonymous classes across features, distinguished only by the alias the tool generates.

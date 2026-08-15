# ADR-0002: Manage state with BLoC and Freezed sealed unions

Status: Accepted
Date: 2026-08-12

## Context

A point-of-sale UI is intrinsically a state machine whose transitions **must not** be confusable:
empty cart, cart with items, applying a discount, taking payment, sale persisted, receipt printed,
printing error with the sale already saved. A misrepresented state at a register means charging
twice or handing over goods without recording them.

There are also states that must **survive an error**: if the printer or the disk fails, the cart
cannot vanish from the screen.

The reference project uses `flutter_bloc` + `freezed` across 14 BLoCs and produced the best state
pattern in the whole codebase — a sealed state that preserves the previous data when an error
occurs — but also two inconsistencies: two handler styles coexist, and 19 of 32 events do not follow
the naming convention.

## Decision

Use `flutter_bloc` with events and states modelled as **Freezed sealed unions**, in separate files
`<feature>_event.dart` / `<feature>_state.dart` / `<feature>_bloc.dart`.

Concrete rules:

1. States and events are always `@freezed sealed class`. Never a state with boolean flags
   (`isLoading` + `hasError` + `data`) that permits impossible combinations.
2. The UI consumes state with **exhaustive switch expressions**; the compiler forces covering every
   variant. `.when(...)`/`.maybeWhen(...)` are forbidden in the UI: they hide the addition of a new
   variant and disable exhaustiveness checking.
3. **Typed handlers**: `on<ConcreteEvent>(_onConcreteEvent)`. The pattern of a single `on<Event>`
   with `event.when(...)` inside is forbidden.
4. Event names in the **past tense** (`saleConfirmed`, `productScanned`, `sessionClosed`), not
   imperative (`confirmSale`, `loadX`). An event is a fact that happened.
5. States representing a recoverable failure **carry the previous data**, following the reference
   project's `copyWithError` pattern, so an error never empties the screen.
6. The UI never receives an `AppError`: it receives an already-resolved `String` (see
   ADR-0003/ADR-0004).
7. BLoCs are registered as `factory` in the DI container (see ADR-0005).

## Alternatives considered

**Riverpod.**
Rejected for two concrete reasons, not preference. First: the pattern that adds the most value here
is the exhaustive sealed state, and that comes from Freezed, not the state manager — Riverpod does
not improve it. Second: there is no accumulated experience with Riverpod in this context, whereas
the reference project has 14 BLoCs in production and `bloc_test` already integrated into its suite.
Switching managers would mean discarding the only genuinely transferable asset (the state patterns)
to gain less boilerplate. The boilerplate cost is real and is accepted below. *(The reference
project opened this same discussion in its own decision record and left it unresolved; here it is
closed in favor of BLoC for continuity of patterns.)*

**`ChangeNotifier`/`Provider` with mutable state.**
Rejected because mutable state does not allow exhaustiveness: nothing prevents `isLoading == true`
and `error != null` at the same time, which is precisely the class of bug that at a register
translates into charging against an already-closed cart. It also makes testing transitions harder
(there is no sequence of states to verify, only an object that changed).

**`setState` with logic in the widgets.**
Rejected because it would make sale and cash-count logic impossible to test without building UI, and
because the reference project already shows the result of mixing logic and presentation: 6 of 9
pages exceed the line limit that project itself declared, the largest at 483.

## Consequences

### Positive

- The compiler makes it impossible to forget a state variant when adding a new one: exhaustive
  `switch`es fail at compile time, not at the register.
- `bloc_test` allows verifying the exact state sequence of a sale (`[charging, sold]`)
  declaratively.
- Strict logic/UI separation: the business logic of a sale is testable without widgets.
- The error data-preservation pattern (rule 5) gives a resilient UX that is already validated.
- BLoCs as `factory` prevent accidental shared state between screens.

### Negative and accepted costs

- **Considerable boilerplate**: 3 files and a codegen cycle per unit of state. With one developer
  that is a real daily cost.
- Depends on `build_runner`: a new state does not compile until regeneration (see ADR-0016).
- Rules 2, 3 and 4 are the ones the reference project broke most (19 of 32 events with imperative
  names; 6 pages using `.when(` in the UI; two handler styles coexisting). We assume they will
  degrade the same way without lint/review, which is why ADR-0019 is a prerequisite and not an
  extra.
- Risk of over-fragmentation: the reference project reached 4 BLoCs in a single feature, which
  scatters the logic. Mitigation: one BLoC per unit of interaction with its own state, not per
  visual section.

## Empirical evidence

From the audited codebase, across 14 BLoCs in production:

**The pattern adopted, and what worked there**
- A sealed union of 6 states whose error state carries the previous data (`previousItems`,
  `previousQuery`, `previousTabIndex`), so a failure shows the notice **without emptying the
  screen**. It is the direct origin of rule 5.
- Derived getters over the state, so the UI does not need to know its internal shape.
- Typed handlers (`on<ConcreteEvent>`) in the more mature features.
- BLoCs registered as `factory` in the DI container.

**What motivates enforcement of rules 2, 3 and 4**
- **19 of 32 events with imperative names** (`loadX`, `filterByTab`, `loadMore`, `refresh`) instead
  of the past tense.
- **6 pages** consuming state with `.when(`/`.maybeWhen(`, which disables exhaustiveness checking
  exactly where it matters most.
- **Two handler styles coexisting**: the typed one and the anti-pattern of a single `on<Event>` with
  `event.when(...)` inside, present in 2 BLoCs.

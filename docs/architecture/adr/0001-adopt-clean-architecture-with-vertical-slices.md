# ADR-0001: Adopt Clean Architecture with vertical slices per feature

Status: Accepted
Date: 2026-08-12

## Context

The liquor store POS will have clearly separable domains (catalog, sale/cart, inventory, cash and
cash count, session close, printing, and syncing in phase 6). We need a structure that can grow
feature by feature without each new capability forcing changes to the previous ones, and that keeps
the domain (business rules: stock, prices, cash reconciliation) verifiable without UI or a database.

A Flutter codebase audited before this project applies this structure across 7 complete features and
demonstrates two measurable things: the shape is predictable (locating code is mechanical) and
`test/` can mirror `lib/` file by file. It also demonstrates what happens when the rule is not
enforced: 12 files under `domain/` ended up importing Flutter, the design system or the `data/`
layer.

## Decision

Structure `lib/` into `core/` (cross-cutting) and `features/<slice>/` with three layers per slice:

```
features/<slice>/
  domain/       entities, repositories (contracts), usecases
  data/         models, datasources, repositories (implementations)
  presentation/ bloc, pages, widgets
  constants/    <slice>_strings.dart
```

Dependency rules, in strict order:

1. `domain/` is **pure Dart**: it may only import `core/error`, `core/utils/result`, `core/usecase`
   and `freezed_annotation`. **Forbidden** to import `flutter/*`, `core/design_system/*`, `data/*`
   or `presentation/*`.
2. `data/` may import `domain/` and `core/`.
3. `presentation/` may import `domain/` and `core/`. It may **not** import `data/`.
4. Features **do not import each other**. Anything shared by 2+ features is promoted to `core/`.
5. Imports are always absolute (`package:<app>/...`), never relative.
   **Amended 2026-12-11**, with no change to the rule: two cases it does not reach.
   - **A file outside `lib/`**, such as `test/support/`. Dart gives a `package:` path only to what is
     in `lib/`, so a test can import it no other way. What a test imports from `lib/` is absolute.
   - **A barrel's `export`** of the files in its own folder (`export 'atoms/amount_field.dart';`). It
     is not an import, and it never leaves the folder the barrel stands for.

Rules 1, 4 and 5 are verified with lints/CI (see ADR-0019), not only by human review.

## Alternatives considered

**Global horizontal layers** (`lib/domain/`, `lib/data/`, `lib/presentation/` with every feature
inside each one).
Rejected because every functional change forces editing three distant folders and coupling between
features becomes invisible: nothing distinguishes "two features use this entity" from "this entity
is private". The reference project already suffers that ambiguity even with vertical slices: a
search feature imports the main entity from another feature in 7 places because promoting it to
`core/` was never decided. With horizontal layers that problem would be the normal state, not the
exception.

**Simple layered architecture, with no domain layer** (BLoC → repository → drift, using drift's row
classes directly as the app's model).
Rejected because the POS business rules (can you sell without stock? can you take payment with the
session closed? how is change rounded?) would be scattered between BLoCs and widgets, where they
cannot be tested without building UI. It is cheaper at the start and tempting for a single-developer
project, but the cost shows up exactly where it hurts most: changing a tax or pricing rule without
being able to verify that cash reconciliation still works. Honest note: part of this alternative
stayed alive as an open question until ADR-0023 (whether the domain consumes drift types), but that
is a decision about *mapping*, not about *removing the layer*.

**Feature-first with no internal layers** (each feature a flat folder).
Rejected because beyond ~4 features the repository file and the BLoC file become indistinguishable
in the listing, and there is no point at which to enforce "the domain does not know the database" —
which is exactly the rule that will allow adding Supabase in phase 6 without a rewrite.

## Consequences

### Positive

- Adding Supabase in phase 6 means adding an implementation in `data/`, without touching `domain/`
  or `presentation/` (enables ADR-0006).
- Business rules are tested without Flutter or SQLite: fast, deterministic tests.
- The repeated structure allows scaffolding a new feature mechanically.
- `test/` mirrors `lib/`, so coverage gaps are visible by inspection.

### Negative and accepted costs

- More files and more ceremony per feature. In a single-developer project that is paid in initial
  speed: a trivial read crosses contract, implementation, datasource and use case.
- Real risk of **empty layers**: the reference project has 4 model/entity pairs with identical
  fields and no transformation at all, pure ceremony. Mitigated by the anti-ceremony rule of
  ADR-0023 (do not duplicate when there is no transformation) and by ADR-0007 (do not create use
  cases that only forward).
- Without automated enforcement the rule degrades: the reference project accumulated 12 domain
  purity violations despite having it documented. The cost of this decision includes setting up the
  ADR-0019 lints from the first commit.
- Deciding what gets promoted to `core/` and when requires continuous judgement; doing it late
  produces imports between features (13 in the reference project).

## Empirical evidence

From the audited codebase, across 316 hand-written Dart files and 22,000 non-generated lines:

**In favor of the structure**
- 7 features with all three layers implemented consistently; locating a file by its responsibility
  is mechanical.
- `test/` mirrors `lib/` file by file across 122 test files, so coverage gaps are visible without
  tooling.

**In favor of automated enforcement (rules 1, 4 and 5)**
- **12 domain purity violations**, despite the rule being documented. The worst case: a file under
  `domain/` importing Flutter and building a widget. Others: domain entities with a `Color` field,
  and repository contracts importing their own implementation.
- **13 imports between features**, including one feature taking another's text constants.
- **12 surviving relative imports**, 7 of them in the app entry point, despite a hook that was
  supposed to convert them automatically.
- A "feature" consisting of a single file, with no `domain/` and no `data/`: structure gets skipped
  when nothing verifies it.

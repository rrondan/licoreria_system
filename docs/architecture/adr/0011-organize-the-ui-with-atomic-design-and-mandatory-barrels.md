# ADR-0011: Organize the UI with Atomic Design and mandatory per-feature barrels

Status: Accepted
Date: 2026-08-12

## Context

The POS UI has components that repeat across many screens (product line, quantity field, cash action
button, total row, stock status chip) and others unique to a single screen (the sales grid, the
checkout modal, the receipt preview). With no classification rule, everything ends up in one folder
or duplicated between screens.

The reference project applies Atomic Design and its result is unevenly instructive: **barrel
discipline is perfect** (6 of 6 features with a `presentation/widgets/` have all their barrels
correct), while **classification by size failed completely**: 14 of 15 atoms exceed the declared
25-line limit, with cases of 153 and 130 lines, and there is an "atom" that is really a 92-line
card.

The conclusion: the level organization and the barrels contribute; the line limit as a
classification criterion does not.

## Decision

Organize widgets into levels with a criterion of **composition, not length**:

| Level | Location | Criterion |
|---|---|---|
| **Atoms** | `core/design_system/atoms/` | Indivisible element with no business logic: button, field, text, chip, icon. Composes no other in-house component. `const` constructor. |
| **Molecules** | `core/design_system/molecules/` | Composes 2+ atoms; may hold local UI state. No BLoC dependency. |
| **Organisms** | `features/<slice>/presentation/widgets/organisms/` | Feature-specific; **may** connect to a BLoC. |
| **Skeletons** | `.../widgets/skeletons/` | Loading placeholders, mirroring the real organism. |
| **Pages** | `.../presentation/pages/` | Composition + `BlocProvider`; delegates to organisms. |

Rules:

1. **Level criterion = composition and coupling, not line count.** An atom may run to 80 lines if it
   handles many visual states and composes nothing of its own. The reference project's 25-line limit
   is **removed** as inapplicable (93% of atoms violated it).
2. Promotion to `core/design_system/` happens **only** when 2+ features use it. Before that it lives
   in the feature.
3. **Mandatory barrels**: every `presentation/widgets/` has a `widgets.dart` re-exporting the
   sub-barrels `atoms.dart`, `molecules.dart`, `organisms.dart`, `skeletons.dart`. Pages import
   **only** the root barrel. This rule transfers as-is: it had 100% compliance.
4. Widgets contain **no** literal text (ADR-0012) and no design values (ADR-0010).
5. A widget never imports from another feature. If it needs to, it is promoted to `core/` (rule 2).
6. Pages stay thin: they compose and provide the BLoC. Instead of a rigid numeric limit, the
   operational rule is that a page **contains no `_buildX` methods that build whole sections** —
   that is an organism. (In the reference project, 6 of 9 pages exceed the declared 150 lines, the
   largest at 483, precisely from accumulating `_buildX`.)

## Alternatives considered

**A single `widgets/` folder per feature, with no levels.**
Rejected because it offers no criterion for deciding what gets shared: with ~90 components (the
volume the reference project reached) the folder becomes useless and duplication between features is
inevitable. That codebase already shows duplication even **with** levels: the same 3 status labels
hardcoded in two features, and the same shadow color pair copied across 5 files.

**Strict classification by line count** (atoms ≤ 25, etc.), as the reference project declared.
Rejected on overwhelming evidence: **14 of 15 atoms violate it**, including a 153-line text field
that is unmistakably an atom (it composes nothing). The limit does not describe the reality of a
component handling focus, error, hint, suffix and icons. A rule broken 93% of the time is not a
rule: it is noise that discredits the rest of the document.

**A separate design system package** (local package or separate repo).
Rejected as premature for a one-developer, one-app project: it adds versioning and publishing
overhead with no additional consumer. Reconsiderable if there is ever a second app (a report viewer,
for instance).

## Consequences

### Positive

- Barrels give a single stable import point per feature: moving a widget between folders does not
  break consumers. It is the rule with the best compliance record (6/6).
- The composition criterion (rule 1) is applicable, unlike the line-count one, so the classification
  holds up over time.
- Rule 2 avoids the mistake of promoting to `core/` in anticipation; the reference project confirms
  it in reverse: it did not promote in time and ended up with imports between features.
- Skeletons mirroring organisms give consistent loading states without inventing layout.

### Negative and accepted costs

- With no numeric limits, classification depends on judgement and admits debate. Accepted in
  exchange for a rule that is actually followed.
- Barrels are manual maintenance: a new widget that is not exported is unavailable, and the error
  shows up as "does not exist" in the consumer. In the reference project this never failed, so the
  cost appears low.
- Barrels re-export the whole tree, which can introduce unwanted transitive dependencies and hurts
  tree-shaking in theory (irrelevant for a local desktop app).
- Rule 6 without a numeric limit is harder to verify automatically than a `wc -l`. It is compensated
  by reviewing for the presence of `_buildX` with whole sections.
- Risk of the design system growing faster than its use: the reference project reached ~90
  components. It is worth periodically reviewing what is used only once and returning it to its
  feature.

## Empirical evidence

From the audited codebase, across 15 atoms, 9 pages and ~90 design system components:

**The rule that transfers as-is, with 100% compliance**
- **6 of 6 features** with a `presentation/widgets/` have their root barrel and all four sub-barrels
  correct and complete. Not one exception, in the entire codebase. It is the rule with the best
  record and the only one transferred unchanged.
- The shared design system has its own barrel and the three levels separated.
- The best page found is 57 lines and delegates entirely to an organism and its skeleton: proof that
  rule 6 is achievable.

**What motivates rules 1 and 6**
- **14 of 15 atoms violate the declared 25-line limit**: 153, 130, 99, 87, 77, 63… The 153-line case
  is a text field with focus, error, hint, suffix and icons — unmistakably an atom by composition,
  impossible in 25 lines.
- A 92-line component that **is a card** classified as an atom: a classification failure produced by
  using the wrong criterion.
- **6 of 9 pages exceed the declared 150-line limit**: 483, 439, 404, 324, 309, 234. All from
  accumulating `_buildX` methods with whole sections.
- **3 features with no `presentation/widgets/` folder at all**, with all their UI logic inline in the
  page (234, 324 and 131 lines).
- Duplication despite the levels: the same 3 status labels hardcoded in organisms of two different
  features.

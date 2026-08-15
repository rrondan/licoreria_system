# ADR-0018: Measure coverage without exclusions that inflate it

Status: Accepted
Date: 2026-08-12

## Context

Coverage is only useful if it is an honest signal of risk. If you can raise it by excluding from the
denominator whatever is untested, it stops being a measurement and becomes an ornament that also
**hides** exactly the risk it should reveal.

The reference project offers the clearest example of this failure. Its team celebrates having reached
100% coverage, and the repository's own artifacts allow verifying what that figure means:

| Artifact | Lines | Covered | Coverage |
|---|---|---|---|
| **filtered** lcov (the published figure) | 3157 | 3157 | **100.00%** |
| **raw** lcov | 6679 | 3813 | **57.09%** |

The difference is produced by its coverage script, which on top of generated files also excludes
`pages/`, `presentation/widgets/`, `services/`, `router/`, `network/`, `di/`, `constants/`, `theme/`
and the entry point. In other words: **the filter removes precisely what is not tested**, and the
100% is a tautology. On top of that, its own testing documentation claims only generated files are
excluded, so the document contradicts the script.

## Decision

1. Coverage is measured on the **raw lcov**, excluding **only** generated files (`*.g.dart`,
   `*.freezed.dart`, `*.gen.dart`, `*.config.dart`). **No** exclusions by layer, folder or file type.
2. **Forbidden to exclude from the denominator** `pages/`, `widgets/`, `services/`, `router/`, `di/`,
   `network/`, `constants/`, `theme/` or `main.dart`. If a layer is untested, the figure must say so.
3. `// coverage:ignore-*` is allowed **only** for genuinely unreachable lines (an impossible
   `default`, a private constructor). **Forbidden** on real untested code, such as the router's page
   constructors.
4. Per-layer targets, honestly measured and prioritized by risk:
   - Domain logic (money, stock, reconciliation calculations) and **migrations**: 100%, no excuses.
   - Repositories, datasources and mappers: ≥ 90%.
   - BLoCs: ≥ 80%.
   - UI: no numeric target, but **mandatory tests** on the checkout and session-close screens.
5. **The documentation and the script are the same truth**: if the script changes, the document
   changes. Having no document is preferable to having one that contradicts the tool.
6. The report is generated in CI and the raw figure is recorded per commit, so trends are visible.
   Coverage does **not** block a merge on its own (see Negative), but a drop must be visible.

## Alternatives considered

**Keeping the reference project's filter** (excluding UI, services, router, DI from the denominator).
Rejected by what the evidence itself demonstrates: it turns 57% into 100% without writing a single
test. There is a legitimate argument behind it — "we do not want widget coverage to dilute the signal
from the logic" — but it is solved by **reporting per layer** (rule 4), not by deleting layers from
the total. The real cost of the filtered version is that it hides that the services folder is at 0%
and that the router's guard has no tests at all.

**Coverage as a merge gate with a hard threshold** (say, failing below 85% overall).
Rejected because it incentivizes writing tests that execute lines without verifying behavior, in
order to move a number. Also, a global threshold punishes a drop in the UI and a drop in change
calculation equally, and those risks are not comparable. Measuring, showing and demanding per layer
through review is preferred. *(A reasonable exception worth considering: a hard threshold on the
domain folder and the migrations alone, where the target is 100% and any drop is a defect.)*

**Not measuring coverage at all.**
Rejected because the project has areas where not testing is a material risk to the business's data
(migrations) and to money (calculations), and with no measurement there is no way to know whether
those areas are covered. That said, this alternative is **better than measuring deceptively**: a
false figure produces unjustified confidence, which is worse than having no figure.

## Consequences

### Positive

- The figure means something again: 60% reads as "there is real risk", not as a measurement failure.
- The dangerous gaps stop being invisible. In the reference project, the published figure made it
  impossible to notice that 0 of 5 services and 7 of 9 pages have no tests.
- Reporting per layer (rule 4) allows demanding 100% where it matters without punishing the UI.
- Aligning document and script removes a source of distrust in all of the project's documentation.

### Negative and accepted costs

- **The initial figure will be low and unflattering**, and will drop as UI is added. The temptation
  to "fix it" with exclusions has to be resisted: that is exactly the failure this ADR corrects.
- With no blocking threshold, coverage can degrade slowly if nobody looks at the report. The
  mitigation is social (review), not automatic, and it is an admitted weak point.
- Measuring the UI in the denominator means refactoring widgets moves the figure without changing the
  real risk, which adds noise.
- Rule 3 requires judgement: telling "unreachable" from "untested" is not always obvious, and it is
  tempting to label the latter as the former.
- Generating coverage in CI lengthens the pipeline.

## Empirical evidence

From the audited codebase:

**The defect, with its two figures**
- **100.00% published (3157/3157) against 57.09% real (3813/6679).** The 3522-point difference is
  exactly the layers the script removes from the denominator: pages, widgets, services, router,
  network, DI, constants, theme and the entry point — that is, whatever is not tested. The 100% is a
  tautology, not an achievement.
- **The documentation contradicts the script**: the testing document declares that only generated
  files are excluded, while the script excludes nine more patterns. Motivates rule 5.
- That same document sets a "domain at 100%" target while **12 of 17 entities and 16 of 24 use
  cases** have no matching test.

**Use of `coverage:ignore` on real code (motivates rule 3)**
- The page constructors of all 4 router routes and its entire `errorBuilder`, marked as ignored
  despite being reachable, untested code. Also a block in the datasource base class and another in
  the use case contract.

**What the filter hides**
- **0 of 5 services** with tests; **7 of 9 pages** untested; no tests for the router, the network
  module or the DI container.
- The coverage folder is in `.gitignore`, so the figure is not recorded per commit (motivates rule 6)
  and the artifacts found were two months stale.
- CI **does not** generate coverage or run tests (see ADR-0019), so the figure only existed when
  somebody generated it by hand.

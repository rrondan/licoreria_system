# ADR-0017: Test with AAA, mocktail and bloc_test, mirroring the structure of `lib/`

Status: Accepted
Date: 2026-08-12

## Context

In a POS there is logic that **cannot be reliably verified by hand**: totals and change calculation,
stock decrements, cash reconciliation, and above all schema migrations, which are the project's most
serious risk (ADR-0025). On top of that, development will not happen with the printer or the scanner
plugged in, so the only way forward is with test doubles.

The reference project has a large suite (122 files, 27,983 lines — more lines than its production
code) with well-chosen tools and a mirror structure that works. But it shows three organizational
weaknesses worth correcting: 45 files declare their own mocks with no shared library, some files
group several classes and break the 1:1 correspondence, and the most fragile layers (router,
services, pages) have no tests at all.

## Decision

1. **Tools**: `flutter_test` + `bloc_test` + `mocktail`. No `mockito` and no generated mocks: doubles
   are written by hand, without adding codegen to the ADR-0016 cycle.
2. **Mirror structure**: `test/` replicates `lib/` path by path, with `<file>_test.dart`. Kept as-is:
   it makes coverage gaps visible by simple inspection.
3. **One test file per production class.** Grouping several classes in one file is forbidden, because
   it breaks the correspondence that makes rule 2 useful and hides what is missing.
4. **Explicit AAA pattern** (Arrange / Act / Assert), with a `group()` per method or scenario and test
   names in the form `should <outcome> when <condition>`.
5. **Shared doubles**: a `test/support/` exists with mocks for the frequently used repositories and
   services, centralized `registerFallbackValue` calls and **test data builders**
   (builders/fixtures) per aggregate. This corrects the observed duplication, where 45 files declare
   their own mocks and only one shared data file exists.
6. **Mandatory hardware fakes**: the ESC/POS printer and the scanner are tested against fakes
   injected by GetIt (ADR-0005), so the suite runs in full on any OS with no peripherals. It is a
   requirement, not an extra.
7. **Mandatory migration tests**: every schema version jump has a test that starts from a database at
   the previous version and verifies the data survives. No precedent in the reference project, and it
   is the most important part of this decision (see ADR-0025).
8. Coverage priority by risk, not uniform: domain and migrations first; then data and BLoCs; UI last.
   The numeric targets and their honest measurement are defined in ADR-0018.

## Alternatives considered

**`mockito` with generated mocks.**
Rejected because it would add one more generator to the `build_runner` cycle, which already has five
(ADR-0016), and because it forces regenerating when an interface changes before the test will
compile. `mocktail` needs no codegen and its API is equivalent for this use. Accepted cost:
`mocktail` does not verify at compile time that the mock implements the full interface.

**Only end-to-end integration tests** (open the app, simulate a complete sale against a real
database).
Rejected as the primary strategy because they are slow, brittle and localize errors badly: if cash
reconciliation fails, the test says "the sale was not recorded" without pointing to where. They also
cannot run without Windows and without peripherals. **Partially accepted**: a few integration tests
will be kept for the critical flows (complete sale, session close) using drift's in-memory database,
tagged so they can be excluded from the fast cycle — the same tagging mechanism the reference project
already uses.

**Keeping test grouping for convenience** (several classes per file).
Rejected because it nullifies rule 2's benefit. In the reference project, the map of production files
without a matching test is misleading precisely because of this: it looks as though tests for 5 use
cases are missing when in fact they are grouped in a single file. That ambiguity makes it impossible
to see at a glance what is genuinely uncovered.

**Not testing the UI at all.**
Partially rejected: widget coverage is not pursued systematically, but there **must** be tests for the
screen flows where a mistake costs money (the checkout modal, the sale confirmation). The reference
project has 2 of 9 pages with tests and 0 of 5 services, and that is exactly the gap not to repeat on
the cash screens.

## Consequences

### Positive

- Money and stock calculations are verified automatically and repeatably.
- Rule 7 protects the project's most valuable asset: the business's historical data.
- Rule 6 allows developing and refactoring with no hardware, on any machine.
- A mirrored `test/` makes what is not covered obvious, with no tooling.
- Shared doubles (rule 5) reduce starting a new test to a few lines, which raises the probability it
  gets written.
- `bloc_test` verifies exact state sequences, ideal for a sale's transitions.

### Negative and accepted costs

- The suite is **more code than production** (in the reference project, 27,983 vs 22,025 lines) and
  has to be maintained: every refactor touches it.
- Rule 3 (one file per class) produces many small files and some repetition, which rule 5 only
  partly mitigates.
- `test/support/` can become a coupling point: a change to a shared builder breaks many tests at
  once. That is the price of not duplicating.
- Hardware fakes do **not** guarantee the code works against the real device: a manual check on the
  target PC is still needed. The fake reduces the risk, it does not remove it.
- Migration tests require maintaining database fixtures per published version, which grows over
  time.
- `mocktail` without compile-time verification allows incomplete mocks that fail at runtime.

## Empirical evidence

From the audited codebase, across a suite of 122 files and 27,983 lines:

**What works and is kept**
- `bloc_test` and `mocktail` already integrated, with no mock codegen.
- `test/` mirrors `lib/` path by path across all 122 files, and in the mature features there is
  complete per-layer coverage (entities, use cases, models, datasources, repositories and BLoC).
- The cross-cutting foundations **are** covered: `Result`, the error taxonomy, the value objects and
  — most relevant for ADR-0009 — the centralized error mapping in the datasource base class. That
  last one is the concrete standard to replicate for the `SqliteException` mapping.
- A tagging mechanism (`@Tags(['integration'])`) used in practice by both the hooks and the coverage
  script to exclude slow tests from the fast cycle.
- 18 files use `registerFallbackValue`.

**The defects that are corrected**
- **No shared library of doubles** (verified: no mocks, fixtures or helpers folder exists under
  `test/`): **45 files declare their own `class MockX extends Mock implements X`**. The only shared
  test data builder that exists is used **exactly once**. Motivates rule 5.
- **5 files group several classes**, breaking the 1:1 correspondence and making the map of gaps
  misleading. Motivates rule 3.
- Entire layers with no tests at all: **0 of 5 services**, the whole router (including its guard),
  the network module (including its interceptor) and the DI container. **7 of 9 pages** untested.
- **Zero data migration tests**, and no e2e test folder or suite configuration either. Non-existent
  because there was no structured persistence to migrate — here there is, which is why rule 7 is
  this ADR's most important contribution.

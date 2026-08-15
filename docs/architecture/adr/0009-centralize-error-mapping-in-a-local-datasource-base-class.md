# ADR-0009: Centralize infrastructure error mapping in a local datasource base class

Status: Accepted
Date: 2026-08-12

> It was *Proposed* because the base class's scope depended on two open decisions. Both were closed:
> **ADR-0024** puts the transactional boundary in the repository — so the base class provides the
> transaction wrapper but does not decide when to open it — and **ADR-0022** separates reactive
> reads from commands, so error mapping only applies to the command path. The scope is bounded to
> mapping + transaction, and it is a Phase 0 deliverable.

## Context

ADR-0003 and ADR-0004 establish that failures travel as `Result<T, AppError>` and that **only the
datasource constructs** `AppError`. What is missing is the mechanism that makes that comfortable and
uniform, because if converting exceptions is tedious, every datasource will invent its own variant.

The reference project solved this with an abstract datasource base class concentrating the
transport→domain mapping, and it is its second-best success. Compliance was measurable and nearly
perfect — the preliminary check is the first statement in **20 out of 20** methods, and the 10
repositories respect the rule of not reclassifying. When a rule has a canonical place and a base
class that makes it convenient, it gets followed.

But it also shows the exact failure mode: **one** of the 8 features stepped outside the pattern. Its
datasource never calls the centralized mapping and catches `on Exception` instead of the concrete
type, with the result that a 404 and a 500 reach the user with the same generic text, and with two
lines of dead code that nobody detected.

## Decision

Define a `BaseLocalDataSource` in `core/datasources/`, with the same shape as the reference
project's base class and different responsibilities:

1. **Map drift exceptions to `AppError.persistence`**: `SqliteException` and its codes (`UNIQUE`
   violation, `FOREIGN KEY` violation, `SQLITE_FULL`, `SQLITE_BUSY`, corruption), plus a fallback to
   `AppError.unknown`. It is the analogue of the HTTP status-code mapping that existed there, and it
   must distinguish the categories the operator can understand from the ones that are bugs.
2. **Provide the transaction wrapper**: a method that runs a block inside a drift transaction and
   guarantees that any exception is translated to `AppError` **and** that the transaction rolls back.
   Half-recording a sale is corruption of the business's data.
3. **No connectivity checking.** This is the most incompatible part of the inherited base class:
   there it throws `AppError.network` **before** attempting to read and with no local fallback, so
   without a network the app shows nothing. Here the absence of a network is the normal state.
   Connectivity checking reappears **only** in the phase 6 sync datasource.
4. Peripheral datasources (ESC/POS printer via FFI, HID scanner) do **not** inherit from this class:
   they have their own base (`BasePeripheralDataSource` or equivalent) that maps to
   `AppError.hardware` and, crucially, **guarantees release of the native resource** on failure
   (`try/finally`). See ADR-0028.
5. Uniformity rule, derived from the observed failure: **`on Exception catch` is forbidden** in
   datasources. Concrete types are caught and delegated to the base class's mapping. Verifiable by
   lint/review (ADR-0019).

The practice of presentable messages coming from the feature's strings classes (ADR-0012) is kept,
rather than embedding them in the datasource.

## Alternatives considered

**Each datasource catching and translating its own exceptions, with no base class.**
Rejected on the quantitative evidence: with a base class, 20 of 20 methods followed the convention;
the single deviation happened precisely when a datasource decided not to use the base's helpers.
Without a base class, that deviation would be the default state, and every feature would classify
SQLite errors its own way. The cost of translating has to be near zero for the rule to be followed.

**Translating exceptions in the repository, not in the datasource.**
Rejected because the repository would stop being technology-agnostic: it would have to know
`SqliteException` and, in phase 6, Supabase's errors, so adding sync would force modifying the
existing repositories — breaking ADR-0006's goal. The reference project keeps this separation
strictly and verifiably (0 transport-exception catches across 10 repositories), which shows it is
sustainable.

**An `ErrorMapper` injected as a service, instead of inheritance.**
Rejected on ergonomics, even though it is cleaner in theory (composition over inheritance) and
avoids the base class accumulating responsibilities. In practice it adds a constructor dependency to
every datasource and a `_mapper.map(e)` in every `catch`, versus an inherited method available with
no ceremony. Given that adoption depends on the correct path being the most convenient one,
inheritance wins. Reconsiderable if the base class grows beyond mapping + transaction.

## Consequences

### Positive

- A single place that knows drift and translates its failures: if the library or its error taxonomy
  changes, one file is touched.
- The transactional guarantee lives in infrastructure, not in every use case's discipline: a sale
  cannot end up half-recorded because of a misplaced `catch`.
- Rule 5 eliminates by construction the observed defect: losing classification by catching too
  broadly.
- Repositories stay trivial (`on AppError catch (e) => Error(e)`), which means adding Supabase in
  phase 6 does not touch them.

### Negative and accepted costs

- **Inheritance in the data layer**: it couples every local datasource to a base class that can
  become a catch-all. It must be kept bounded to error mapping and transactions.
- Mapping SQLite error codes is **fragile and library-specific**: it depends on numeric codes and
  messages. It is the part that most needs testing, and the reference project offers no direct
  precedent — although it does offer the standard to replicate: its equivalent base class **did**
  have its own error-mapping test.
- With drift, part of the datasource's work is done by the generated DAO; there is a risk of
  creating two layers doing the same thing. What stays in the DAO and what in the datasource must be
  decided explicitly (tied to ADR-0006 and ADR-0024).
- The base class cannot force its own use: in the reference project, the deviant datasource extended
  it and still did not use it. Real enforcement is rule 5's lint plus review, not inheritance.
- Not checking connectivity means no phase 1 operation has a network precondition; if phase 6 sync
  is implemented badly, it could reintroduce that precondition on the critical path. It must stay
  isolated in its own datasource.

## Empirical evidence

From the audited codebase, across 8 datasources and 10 repositories:

**The shape that is kept, and the proof that a convenient base class gets followed**
- An abstract base class with the infrastructure dependency injected, concentrating: the centralized
  mapping by failure type with an exhaustive `switch`, the fine-grained classification by status
  code, an explicit fallback for the unknown, and a defensive message extraction.
- **Measured compliance: 20 of 20 methods** across the 8 datasources start with the base class's
  canonical call. **19 concrete-type catches** versus 1 generic one.
- That base class's error mapping **does have its own test** — the only piece of infrastructure that
  was tested. It is the standard to replicate for the `SqliteException` mapping.

**What is discarded**
- The preliminary connectivity check, which throws a network error **before** attempting the
  operation and with no local fallback, plus the connectivity service backing it. Incompatible with
  an offline-first system.

**What motivates rule 5**
- **Exactly 1 `on Exception catch` in the whole codebase**, and it coincides exactly with the
  **only** datasource that never calls the centralized mapping. Catching too broadly and abandoning
  the pattern travel together.
- In that same file, 2 lines of **unreachable** code (`if (error is AppError) rethrow`, impossible
  because `AppError` does not implement `Exception`) that survived without anyone noticing.

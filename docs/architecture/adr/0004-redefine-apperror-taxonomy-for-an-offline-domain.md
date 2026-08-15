# ADR-0004: Redefine the `AppError` taxonomy for an offline domain with peripherals

Status: Accepted
Date: 2026-08-12

> It was *Proposed* because the `hardware` and `sync` variants depended on two open decisions. Both
> were closed: **ADR-0027** makes printing a retryable effect outside the sale transaction — which
> confirms `hardware` is a category of its own and not a persistence failure — and **ADR-0029**
> fixes that the outbox is written in the same transaction, which scopes `sync` to phase 6. The
> taxonomy is final for v1.

## Context

ADR-0003 fixes `Result<T, AppError>` as the failure contract. What remains is deciding **which**
variants `AppError` has.

The reference project's taxonomy has 5 variants and is built around HTTP: `network` (no internet,
timeout), `server` (4xx/5xx), `validation`, `auth` (401/403) and `unknown`. In the liquor store POS,
three of those five lose their meaning: there is no network on the critical path, no server of our
own and no remote authentication. Meanwhile categories appear that this taxonomy has no way to
express: local persistence failure, hardware failure and (in phase 6) sync conflict.

The *shape* of that solution is good and is kept: a Freezed sealed class, with factories centralized
in a single file and the rule that only the datasource constructs errors.

## Decision

Define `AppError` as a Freezed sealed class in `core/error/app_error.dart`, with these variants:

| Variant | When |
|---|---|
| `AppError.persistence` | SQLite failure: uniqueness/FK violation, disk full, database locked, corruption |
| `AppError.hardware` | Peripheral: printer out of paper / cover open / disconnected, scanner not responding |
| `AppError.validation` | Invalid input data: forms, value objects |
| `AppError.business` | Business rule violated: insufficient stock, session closed, invalid price |
| `AppError.sync` | Phase 6 only: failure or conflict while syncing with Supabase |
| `AppError.unknown` | Unexpected client-side exception |

From the inherited taxonomy, `validation` and `unknown` are **kept**; `persistence` takes the place
that `network` and `server` held; `hardware`, `business` and `sync` are new. `network`, `server` and
`auth` are **removed**. `network` reappears only as an internal detail of `sync` in phase 6.

Rules kept from the reference project:

1. Every variant carries a mandatory `message` (already-presentable text) plus optional metadata
   (`code`, `context`).
2. Factories live **centralized** in an extension in the same file
   (`AppErrorExtensions.persistenceConstraint(...)`, `hardwarePaperOut(...)`), not scattered.
3. **Only the datasource constructs** `AppError`. The repository re-propagates
   (`on AppError catch (e) => Error(e)`); the use case may construct `validation`/`business`.
4. The UI receives `error.message`, never the `AppError`.

New rule, derived from an observed failure: **no type-check helpers (`isNetworkError`,
`isServerError`) are declared unless there is a real consumer**. In the reference project those
getters exist and are **never called** from anywhere.

Additional requirement for `hardware` and `business`: because they are errors **actionable by the
operator** ("load paper", "no stock"), they must be displayable in a persistent, actionable UI
channel, not an ephemeral toast (see ADR-0020, rule 7).

## Alternatives considered

**Reusing the inherited taxonomy as-is, mapping SQLite to `server` and the printer to `unknown`.**
Rejected because it destroys information exactly where it is needed. `unknown` is a catch-all: if
"printer out of paper" and "programming bug" are the same variant, the UI cannot offer a different
action for each, and the person at the register gets a generic message for a problem they could
solve themselves in five seconds. The reference project already demonstrates the cost of collapsing
categories: in one of its features a 404 and a 500 arrive with identical text because the datasource
routes everything to `unknown`.

**A single `AppError` class with an enum `type` field, instead of sealed variants.**
Rejected because it loses compiler exhaustiveness: nothing forces covering a new `type`, and the
variant-specific metadata (`statusCode` for one, `printerName` for another) would have to coexist as
optional fields in the same class, almost always null. Curiously, the reference project already
carries a `type` field with a default value *in addition to* the sealed variants, across all five:
redundancy confirming that one of the two mechanisms is surplus.

**Domain-typed exceptions (`InsufficientStockException`, `PrinterException`) with no unified
`AppError`.**
Rejected for consistency with ADR-0003: if the failure channel is `Result<T,E>` with
`E extends AppError`, we need a closed supertype. Besides, an open exception hierarchy makes the
exhaustive `switch` impossible and reintroduces the unhandled-failure problem.

## Consequences

### Positive

- Each failure category can have a distinct, appropriate UI response: retry (`hardware`), fix the
  data (`validation`), explain the rule (`business`), call the technician (`persistence`).
- ADR-0003's `E extends AppError` bound still guarantees at compile time that no error foreign to
  the domain leaks through.
- It removes three variants that would always be unreachable, avoiding dead code by design.
- `business` gives the POS rules an explicit home; otherwise they would sneak in as `validation` or
  as exceptions.

### Negative and accepted costs

- The taxonomy is a hard decision to reverse: changing variants forces touching every exhaustive
  `switch`. That is the price of exhaustiveness.
- `sync` is defined before phase 6 exists, with the risk of being badly sized. Accepted
  consciously: the variant exists from v1 so we do not have to touch every exhaustive `switch` when
  the outbox is implemented, and its concrete metadata will be refined then without changing the
  taxonomy.
- The `business` vs `validation` boundary is fuzzy (is "insufficient stock" input validation or a
  business rule?). The criterion must be documented: `validation` is about the **shape** of the
  data, `business` is about the **state of the system**.
- It requires an explicit, tested mapping from drift exceptions (`SqliteException`, constraint
  codes) to `persistence`; that mapping is the most fragile part and must be tested (ADR-0009).

## Empirical evidence

From the audited codebase:

**The shape that is kept**
- A `@freezed sealed class AppError` with a mandatory `message` on every variant and the factories
  centralized in a single extension in the same file.
- The construction rule documented in the type's own file: the datasource constructs, the repository
  propagates, the BLoC uses `error.message`.
- **Measured compliance: 0 constructions of `AppError.network`/`server` across the 10
  repositories.** The "only the datasource constructs" rule held at 100% because there was a
  canonical place to do it.

**The content that is discarded, and why**
- 3 of the 5 variants (`network`, `server`, `auth`) are coupled to HTTP and would be unreachable
  here, along with the HTML-response detection logic that accompanies them.
- 3 type getters (`isNetworkError`/`isServerError`/`isUnknownError`) declared and **never used
  anywhere in the codebase**: motivates the rule against declaring helpers with no consumer.
- A `type` field with a default value, redundant with the sealed variants themselves.
- The HTTP status-code mapping, replaced here by mapping SQLite error codes.

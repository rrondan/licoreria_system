# ADR-0020: Log to a rotating file and capture uncaught errors

Status: Accepted
Date: 2026-08-12

> **Accepted with a narrowed scope.** Rules 1–4 and 6–8 are a Phase 0 deliverable and are decided:
> injectable wrapper, rotating file in release, configurable level and capture of the uncaught.
>
> What remains open is **rule 5 alone**, the business operations log: which fields it carries and how
> long they are retained have privacy and volume implications that cannot be decided without seeing
> real sales. **It is decided in Phase 2**, alongside sale recording, and being a new table it goes
> through `/drift-migration` with its test. If its shape turns out to be a weighty decision, a
> dedicated ADR is written; otherwise it is enough to reflect it in `01-data-model.md` and
> `04-invariants.md`.
>
> The rest of the ADR does not depend on that decision: the technical log and the business log are
> deliberately separate destinations (see Alternatives).

## Context

The app is installed on a liquor store's PC, with no developer present and no backend to report to.
When the shopkeeper says *"the register did not balance yesterday"* or *"a receipt came out wrong"*,
the only information available will be whatever the app wrote on that machine. There is no console,
no remote access, no crash reporting service.

The reference project has a logging wrapper that is correct in shape, but with a decision that would
be unacceptable here: **every level is a no-op in release**. Each method checks the build mode and
writes nothing in production. And there is **no capture of uncaught errors**: verified, there is no
`FlutterError.onError`, no `runZonedGuarded`, no reporting at all. A failure in production is
literally invisible.

## Decision

1. **An injectable `AppLogger`** (`@lazySingleton`), with levels. The reference project's shape is
   kept: an in-house wrapper, not `print`, so the destination can change without touching the
   callers.
2. **In release the log is NOT switched off: it is redirected to a file.** Destination in the
   application's data directory (`path_provider`), with **size-based rotation and retention of N
   files**, so it does not grow indefinitely on the client's PC.
3. **Level configurable without recompiling** (ADR-0014, rule 3): `info` by default in production,
   raisable to `debug` to diagnose a specific incident.
4. **Capture of the uncaught**, absent in the reference project and mandatory here:
   `FlutterError.onError` and `runZonedGuarded` around `runApp`, writing to the same file with a
   stack trace. A crash must leave a trace. *Note, 2026-12-14: the logger is created before the database, or a
   database that cannot open leaves none. A start that fails opens a window that says so.*
5. **A business operations log**, separate from the technical log: every sale, void, session opening
   and session close leaves a record with identifier, amount, timestamp and outcome. This is what
   makes reconstructing a cash discrepancy possible, and it is a functional requirement, not a
   debugging one.
6. **Sensitive data is never logged.** No credentials, no tokens, no Supabase keys, and customer
   personal data only if the business requires it. An explicit rule because it is one of the most
   frequently broken through carelessness: in the audited codebase **both classic categories**
   appeared — credentials in the debug log and credentials in unencrypted storage — neither
   intentional and neither caught in review.
7. **Hardware and business errors are shown, not just logged.** `AppError.hardware` and
   `AppError.business` (ADR-0004) are actionable by the operator and need a **persistent, actionable**
   UI channel, not an ephemeral notice that fades after a few seconds.
8. **No remote telemetry** in phase 1: there is no backend. In phase 6 a summary could be pushed to
   Supabase, but never on the register's critical path.

## Alternatives considered

**Replicating the reference project's pattern: logs in debug only, nothing in release.**
Rejected because it makes the only scenario that matters undiagnosable. In a mobile lookup app it is
defensible (the user reinstalls, the impact is low); in a cash register where the reported problem is
"50 soles are missing", the absence of a log turns any incident into an unsolvable one. It is the
most necessary adaptation in the whole set.

**A crash reporting service** (Sentry, Crashlytics).
Rejected for phase 1 on the project's premise: 100% offline, no backend, a single PC that may not
have stable internet. It would add a network dependency to a system designed not to have one, and
would send business data to a third party with no need. Reconsiderable in phase 6, and even then only
for crashes, never for the sales log.

**Writing the log into the SQLite database itself.**
Rejected for the technical log: if the failure *is* the database (disk full, database locked,
corruption — all cases of `AppError.persistence`), the log could not be written exactly when it is
most needed. A flat file is independent of the subsystem most likely to fail.
**Accepted, however, for the business log** (rule 5): sales and cash movements are domain data, must
be queryable and transactional, and belong in the database.

**`print`/`debugPrint` directly, with no wrapper.**
Rejected because it ties the log's destination to the caller: switching to a file would require
touching every site. The reference project's wrapper is the part that is kept.

## Consequences

### Positive

- An incident on the client's PC is diagnosable: there is a file to ask for and read.
- Rule 4 makes crashes leave a trace, closing the most serious gap observed.
- The business log (rule 5) makes it possible to reconstruct a cash discrepancy, which is the concrete
  question the shopkeeper will ask.
- Separating technical log from business log prevents debugging noise from burying the information
  that matters.
- Rule 3 allows raising the detail only when needed, without shipping a new version.

### Negative and accepted costs

- **Writing to disk on the execution path**: logging must be asynchronous and must not block the UI
  during a sale. A badly implemented log can be worse than no log.
- Files take up space and rotation has to be implemented and tested; badly done rotation fills the
  disk, which is itself one of the causes of `AppError.persistence`.
- Real risk of logging sensitive data by carelessness. Rule 6 is a convention, and the audited
  codebase's experience shows these conventions get broken if nothing verifies them.
- The business log in the database **increases the schema and migration surface** (ADR-0025), which is
  the project's number one risk.
- An always-on log has a performance cost compared with the reference project's no-op.
- With no telemetry, somebody has to **ask** the client for the file and know where it is: a simple
  way to export it from the app itself is needed. `CLAUDE.md` fixes the data folder as deliberately
  visible, which helps.

## Empirical evidence

From the audited codebase:

**The shape that is kept**
- A `@lazySingleton` wrapping a logging library, with a per-level API (`v/d/i/w/e`), optional error
  and stack trace, access to the underlying logger for advanced cases, and a defensive formatter with
  chained fallbacks.
- An interceptor instrumenting an infrastructure boundary centrally, deliberately installed **after**
  the rest so it observes the final state. The analogue here will be instrumenting the printing
  datasource.

**The defects that are corrected**
- **All five levels are no-ops in release.** The app goes blind in production, which is the only
  environment where the log would matter. Motivates rule 2.
- **Zero capture of uncaught errors** (verified: no `FlutterError.onError`, no `runZonedGuarded` and
  no reporting service). The entry point calls `runApp` with no wrapping whatsoever. Motivates rule
  4.
- **Audit traceability announced in the documentation and absent from the code**: there is no
  dependency and no implementation backing it. Motivates rule 5: if the business log is not an
  explicit requirement with its own table, it does not get built.
- **Both classic categories of credential leak, present**: credentials written to the debug log, and
  credentials stored in an unencrypted store. Neither intentional, neither caught in review, and both
  in a project whose documentation already prohibited logging sensitive data. Motivates rule 6, and
  it is the reason it is a verifiable rule and not a recommendation: good intentions prevented
  neither.
- The UI notice channel was a **static service with global state**, with no DI, no tests and
  auto-dismiss after a few seconds: inadequate for an actionable error like "out of paper". Motivates
  rule 7.
- **0 of 5 services have tests**, including the logging one.

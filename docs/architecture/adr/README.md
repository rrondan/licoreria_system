# Architecture decision records

ADRs **0001–0021** capture conventions derived from the audit of a Flutter codebase that predates
this project: layer structure, BLoC with Freezed, `Result`, repository contracts, DI, design tokens,
testing and process. Their value is that each decision rests on measured figures — how often a rule
was followed and how often it was broken — not on preferences. They are adapted to a different
target: desktop, offline, no backend.

ADRs **0022–0032** are decisions original to this project, taken during design. **0033** is the
first taken against running code: it records what the `@UseRowClass` spike measured. **0034** is the
first taken against a review of that code: it refines the scope of ADR-0004's rule after the Phase 0
audit applied it too broadly. **0035** is the first to supersede one of this project's own decisions:
development moved to Windows, and the first walkthrough there is the evidence it cites. **0036**
changes a design premise rather than an ADR: the system gains a second user, the assistant. **0037** is the
first to amend an earlier ADR rather than supersede it: it replaces the values of ADR-0010's palette
and typography and keeps its API. **0038** is its companion: the layouts the same design draws for the
Phase 1 screens, at the store PC's 1366×768. **0039** is the first taken during a manual walkthrough:
it replaces a form pattern that had been copied from screen to screen without ever being decided.

| # | Decision | Status |
|---|---|---|
| 0001 | Clean Architecture with vertical slices per feature | Accepted |
| 0002 | State with BLoC and Freezed sealed unions | Accepted |
| 0003 | Model expected failures with `Result<T,E>` | Accepted |
| 0004 | `AppError` taxonomy for an offline domain with peripherals | Accepted |
| 0005 | DI with GetIt + Injectable in a single container | Accepted |
| 0006 | Repository contracts in the domain | Accepted |
| 0007 | A single, enforced use case contract | Accepted |
| 0008 | Separate entity from row with canonical mapping | **Superseded by 0023** |
| 0009 | Error mapping centralized in the local datasource | Accepted |
| 0010 | Design tokens exposed as const widgets | Accepted; values amended by 0037 |
| 0011 | Atomic Design with mandatory barrels | Accepted |
| 0012 | Text in per-feature constant classes, no i18n | Accepted |
| 0013 | Declarative GoRouter adapted to desktop | Accepted |
| 0014 | Environments with `.env` and `--dart-define`, no versioned secrets | Accepted |
| 0015 | Exact SDK version pinned with FVM | Accepted |
| 0016 | Codegen with build_runner, generated files not versioned | Accepted |
| 0017 | Tests with AAA, mocktail and bloc_test, mirroring `lib/` | Accepted |
| 0018 | Coverage measured without exclusions that inflate it | Accepted |
| 0019 | Quality gates in CI, not only in local hooks | Accepted; triggers refined by 0040 |
| 0020 | Logging to a rotating file and capturing uncaught errors | Accepted\* |
| 0021 | Key-value storage only for preferences, never for domain data | Accepted |
| 0022 | Separate reactive reads from transactional commands | Accepted |
| 0023 | A single type for row and entity | Accepted |
| 0024 | The transactional boundary is the repository | Accepted |
| 0025 | Versioned migrations with a test and a prior backup | Accepted |
| 0026 | UUID v7 as primary key from v1 | Accepted |
| 0027 | Decoupled printing through a persistent queue | Accepted |
| 0028 | Printing FFI behind a domain contract | Accepted |
| 0029 | The outbox is written in the same transaction | Accepted |
| 0030 | Business day with a configurable cutoff hour | Accepted |
| 0031 | Packaging with Inno Setup and data in a visible folder | Accepted |
| 0032 | macOS as development target, Windows as deployment target | Superseded by ADR-0035 |
| 0033 | Deduplicate reactive reads at the repository boundary | Accepted |
| 0034 | Unconsumed public declarations are a finding, except on algebraic types | Accepted |
| 0035 | Develop and deploy on Windows, keep macOS compiling in CI | Accepted; triggers refined by 0040 |
| 0036 | Model two user roles with a PIN, sharing one cash session | Accepted |
| 0037 | Adopt the Cusco visual identity | Accepted |
| 0038 | Lay out the Phase 1 screens for 1366×768, following the design canvas | Accepted; §5 item 10 superseded by 0042 |
| 0039 | Validate forms per field, on Save, then live while she fixes them | Accepted |
| 0040 | Run CI once per change, and not for changes to documents only | Accepted |
| 0041 | Back up with `VACUUM INTO`, check each copy, and recognize the stick by its folder | Accepted |
| 0042 | Save a packaging's active flag with the product form | Accepted |
| 0043 | Sign a license per PC with Ed25519 | Proposed, until the owner accepts it before the merge |

\* ADR-0020 is accepted with a narrowed scope: its rule 5 (the business operations log) is specified
in Phase 2, once there are real sales to observe. The rest is a Phase 0 deliverable. The condition is
written in the ADR's own header.

No ADR is left in `Proposed` without an exit condition. A proposed ADR with no explicit exit
condition — what is missing and in which phase it gets decided — is a decision nobody is going to
take. **0037** and **0038** were `Proposed` while their pull request (#3) was in review, with that
exit condition: `Accepted` once the shopkeeper's side approved the PR and their open questions were
answered or moved to `status.md`. Both held on 2026-12-09, when PR #3 was approved and merged, and no
ADR was `Proposed` after that until **0039**, which waited on the cash-session pull request (#6)
with the exit condition written in its header. It held on 2026-12-10, when PR #6 was approved and
merged. **0040** was accepted by the project owner on 2026-12-11, before its pull request was opened, and
**0041** on 2026-12-13, with the plan of the backup.
**0042** was accepted by the project owner on 2026-12-19, before the commits that answer the audit of its pull
request (#46) were pushed.
**0043** is `Proposed` since 2026-12-25, with its exit condition in its header: the project owner accepts it before
the pull request of issue #93 is merged. No other ADR is `Proposed` today.

## How to add an ADR

Sequential numbering, never reusing numbers. An accepted ADR is not edited: if the decision changes,
a new one is written and the old one moves to `Superseded by ADR-XXXX`.

A dated note may clarify an accepted ADR or record a detail decided later. If it changes the decision
itself, a new ADR is written.

Format:

```
# ADR-NNNN: <title in the imperative>
Status: Accepted | Proposed | Superseded by ADR-XXXX
Date: <date>
## Context
## Decision
## Alternatives considered   (at least two, with the real reason for rejection)
## Consequences
### Positive
### Negative and accepted costs
```

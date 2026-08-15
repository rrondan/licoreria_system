# ADR-0014: Configure environments with `.env` files and `--dart-define`, with no versioned secrets

Status: Accepted
Date: 2026-08-12

## Context

Even though the POS has no backend in phase 1, there is configuration that varies between
development and the client's PC: the database file path, the log level, the store details printed on
the receipt (trade name, RUC, address), the default printer and, in phase 6, the Supabase URL and
anonymous key.

The reference project solves this with `flutter_dotenv` + `--dart-define` for three environments, and
the mechanism works. But it has two concrete defects that must **not** be replicated: its `.env`
files are declared as **assets**, which bundles them into the distributed binary; and its
`.gitignore` contradicts itself (it whitelists them in one block and re-ignores them in another), so
in practice **only `.env.example` is versioned** and its CI has to synthesize the files on every run.

## Decision

1. **Two environments, not three**: `dev` and `prod`. With no backend and no remote QA, a staging
   environment has no counterpart. (The reference project keeps a third one so QA can take
   screenshots, a requirement that does not exist here.)
2. The environment is selected at build time with `--dart-define=APP_ENV=dev|prod` and read with
   `String.fromEnvironment`, the same as there.
3. **Non-sensitive** configuration (log level, relative database path, app name) goes in
   `.env.<environment>` files loaded with `flutter_dotenv`, behind a typed access class (`AppConfig`)
   that centralizes the reads and their defaults. **No** `dotenv.env[...]` scattered through the
   code.
4. **Secrets are neither bundled nor versioned.** Phase 6 Supabase keys are injected via
   `--dart-define` in the release build (from the CI secret manager), never as an asset. Declaring
   the `.env` files as `pubspec.yaml` assets is **rejected**: an asset travels inside the binary and
   is extractable.
5. **Installation-specific** configuration (store details for the receipt, selected printer, absolute
   database path) is **not** build configuration: it lives in local preferences editable by the user
   (ADR-0021), because it is set by whoever installs, not by whoever compiles.
6. `.gitignore` versions **only** `.env.example`, with a single rule and no contradictions. The
   README documents which variables exist.
7. Per-environment identifiers are declared in the Windows build configuration, so `dev` and `prod`
   can coexist installed on the same PC.

## Alternatives considered

**Everything via `--dart-define`, with no `.env` files.**
Rejected on development ergonomics: it forces listing every variable on every `run` command and
configuring the IDE with long argument lists. `.env` files allow one file per environment, readable
and diffable. **Partially accepted** in rule 4: secrets do go exclusively through `--dart-define`,
because it is the only path that leaves the value neither inside the binary nor in the working tree.

**A single environment, with no per-environment configuration** (constants in the code).
Rejected because it prevents separating the development database from the production one, and that
is precisely the risk to avoid absolutely: running a test migration against the store's real
database. Environment separation is the first line of defence for the data, complementary to
ADR-0025's verified migrations. It would also force recompiling to change the log level while
diagnosing an incident.

**Remote configuration** (feature flags, served config).
Rejected as contradicting the project's premise: 100% offline, no backend of our own. Reconsiderable
only if phase 6 with Supabase made it trivial, and even then it should not affect the register's
critical path.

## Consequences

### Positive

- The development and production databases are separated by construction, mitigating the risk of
  destroying the store's data while testing migrations.
- The log level is configurable without recompiling the app installed at the client's, which is
  useful for diagnosing a cash discrepancy (ADR-0020).
- Phase 6 secrets travel neither in the binary nor in the repository.
- The `AppConfig` class centralizes the defaults: a missing variable does not blow up at runtime in
  an arbitrary place.
- Rule 5 correctly separates two things the reference project mixes: *build* configuration and
  *installation* configuration.

### Negative and accepted costs

- `flutter_dotenv` reads at runtime: a misspelled variable does not fail at compile time. The
  `AppConfig` class with defaults mitigates but does not eliminate the problem; the reference project
  has the same risk and materializes it with a silent fallback to a sample host.
- Two configuration mechanisms (`.env` for the non-sensitive, `--dart-define` for secrets) means two
  places to look. Accepted for security.
- Unversioned `.env` files have to be documented and communicated outside the repo; if `.env.example`
  goes stale, a new environment starts broken. The reference project already suffered this: one of
  its commits fixes precisely that file.
- It requires CI discipline to inject secrets; done by hand it is error-prone.
- By not bundling the `.env` files as assets, how they reach the release build has to be solved
  (generated by CI or via a complete `--dart-define`), which adds a pipeline step.

## Empirical evidence

From the audited codebase:

**The mechanism that is kept**
- Environment selection via `String.fromEnvironment` with a default, and loading the corresponding
  `.env` at startup.
- A typed access class over `dotenv.env` with defaults: the pattern `AppConfig` replicates.
- Three environments with distinct application identifiers, which allows installing them side by side
  on the same machine (rule 7).
- Conditional release signing depending on whether the key file exists: the "secret outside the
  repo" pattern that is replicated.

**The defects that are not replicated**
- **All four `.env` files declared as assets**, that is, bundled inside the distributed binary and
  extractable from it. This is the defect that motivates rule 4.
- **A `.gitignore` that contradicts itself**: one block whitelists the per-environment `.env` files
  and a later one re-ignores them. The last rule wins, so in practice only `.env.example` ends up
  versioned — verified against the git index. The traceable consequence is that CI has to
  **synthesize** the files on every run and copy one more because it is declared as a required
  asset. Motivates rule 6.
- A silent fallback to a sample host when the variable is missing: it does not fail, it points at a
  non-existent destination.
- A complete third environment with no real counterpart in a project with no backend and no remote
  QA.

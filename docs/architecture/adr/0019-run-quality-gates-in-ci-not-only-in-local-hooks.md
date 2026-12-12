# ADR-0019: Run quality gates in CI, not only in local hooks

Status: Accepted; workflow triggers (rule 3) refined by ADR-0040
Date: 2026-08-12

## Context

All the previous decisions establish conventions (domain purity, non-hardcoded tokens, the use case
contract, past-tense events, absolute imports). A convention without automated verification is a
recommendation, and the reference project demonstrates with numbers exactly how much it degrades:

- Its `analysis_options.yaml` **does not enable a single rule of its own**: the only two lines under
  `rules:` are commented out. No project convention is machine-verifiable.
- Its CI has its triggers disabled — **it only runs manually** — and in its 110 lines there is **no
  `flutter test` and no `flutter analyze`**. The 27,983 lines of tests never run automatically.
- Local hooks are the only gate, and they are skippable (`--no-verify`) and depend on each developer
  having run the install script. There is direct proof they fail: the import-converting hook is
  enabled and **12 relative imports survive anyway**, seven of them in the entry point.

The accumulated result is 12 domain purity violations, 13 imports between features, 107 hardcoded
design values, 35 text literals and 19 of 32 badly named events — all in a project whose
documentation prohibits every one of those things.

## Decision

Quality gates live in CI. Local hooks are kept only as a fast convenience.

**1. `analysis_options.yaml` with real rules**, from the first commit:
- `strict-casts: true`, `strict-raw-types: true`.
- Lints that make the previous ADRs' conventions verifiable, among them
  `always_use_package_imports` (ADR-0001, rule 5), `prefer_const_constructors`, `avoid_print` and the
  available exhaustiveness rules.
- An `errors:` section to **escalate to error** what must not get through (not merely warn).
- Exclude generated files from the analyzer, including `*.config.dart` (which the reference project
  omits).

**2. Architecture rules verified mechanically.** What the analyzer does not cover is verified by a
script in CI that fails the build:
- no file under `domain/` imports `flutter/`, `drift`, `data/` or `presentation/`;
- no file in one feature imports another feature;
- zero `Color(0x`, `TextStyle(`, `fontSize:`, `SizedBox(height: <n>)`, `EdgeInsets.*(<n>)` outside
  `core/design_system/theme/`;
- zero `on Exception catch` in datasources (ADR-0009, rule 5);
- every use case implements `UseCase<R,Params>` (ADR-0007, rule 1).

**3. A CI pipeline with automatic triggers** (`push` to any branch and `pull_request`), with these
steps in order:
`fvm` with the version from `.fvmrc` (ADR-0015) → `pub get` → **codegen** (ADR-0016, rule 3) →
`dart format --set-exit-if-changed` → `flutter analyze` → **`flutter test --coverage`** →
architecture rule verification (point 2) → Windows build → artifact publication.

**4. The release build produces a Windows installer**, not a mobile package. The concrete form is
fixed by **ADR-0031**: Inno Setup.

**5. A `commit-msg` hook** validating Conventional Commits: `type(scope): description` format,
subject line ≤72 characters, and **a single language: English**, as fixed in `CLAUDE.md`. One
authority, not two — the reference project has the rule and violates it in 4 of its 12 commits,
with no hook verifying it, and having the rule stated in two places is how that happens.

**6. Branches `type/TICKET-ID/slug`.** A naming convention needs no empirical backing: it is adopted
because it makes the branch readable and traceable, and because it costs nothing.

**7. Local hooks** (format, analyze, fast tests) are kept as a shortcut, but **no guarantee depends
on them**. They are documented as explicitly optional.

## Alternatives considered

**Keeping local hooks only, with no quality CI** (the reference project's model).
Rejected on direct evidence. It is tempting for a single-developer project — "I am the one
committing, and I already run the tests" — but that project proves it does not work even with a small
team: the import hook failed to achieve its goal in 12 cases, and no other convention had any
verification. Hooks also do not protect against a hurried `--no-verify`, which is exactly what
happens when a fix has to go out to the client's register.

**CI only, with no local hooks.**
Rejected on feedback loop: discovering a formatting error after waiting for the pipeline is slow and
frustrating. Hooks give the warning in seconds. The distinction is one of **authority**: the hook
warns, CI decides.

**Trusting human review.**
Rejected because it does not scale even with one reviewer: spotting a `SizedBox(height: 16)` by eye
among 300 lines of diff is not a reasonable use of human attention. The reference project had PR
review on every merge and still accumulated 107 hardcoded values. Review should concern itself with
design and correctness, not with what a `grep` solves.

**A blocking coverage threshold in CI.**
Rejected as a general gate for ADR-0018's reasons (it incentivizes tests that only execute lines). It
is measured and reported; only domain and migrations might carry a hard threshold.

## Consequences

### Positive

- The conventions of ADR-0001 through 0018 move from documentation to verified guarantees.
- Tests run always, not when somebody remembers: that is the difference between having a suite and
  having a useful suite.
- Codegen in CI validates that the repository is buildable from scratch, which is required by
  ADR-0016 rule 3.
- The Windows build in CI produces a reproducible artifact to deliver to the client.
- Point 2 catches the layer violations no standard linter covers — the same 12 the reference project
  accumulated.

### Negative and accepted costs

- **Real up-front setup cost**: configuring lints, writing the architecture verification script and
  the Windows pipeline is work that produces no functionality. It is the reason it was never done in
  the reference project.
- Strict lints (`strict-casts`) will produce errors in code that would pass today, and escalating
  warnings to errors can block at inconvenient moments. That is the goal, but it stings.
- The `grep`-based architecture rule script will produce **false positives** (a legitimate `height:`
  on a `Container`, for example) and needs maintenance plus an explicit, auditable exception route.
- The pipeline gets slow: codegen + analyze + tests + Windows build. With one developer, waiting for
  CI on every push is tangible friction.
- Strict CI on a one-person project can feel bureaucratic; the counterweight is that it is precisely
  what replaces the second pair of eyes that does not exist.
- The `commit-msg` hook will reject commits, which is annoying until the format is internalized.

## Empirical evidence

From the audited codebase:

**What is kept**
- A hooks configuration with per-task switches (format, analyzer, unit tests, import organizer,
  excluded test tags, FVM preference, strict mode) and its installer. The idea is kept, demoted to a
  convenience by rule 7.
- From the pipeline, only one step deserves transferring: **running codegen before compiling**, with
  the reason documented in the file itself (generated files are gitignored). It is correct and is
  kept in point 3.

**The defects that motivate this decision**
- **The analyzer's `rules:` block is empty**: its only two rules are commented out. Zero
  machine-verifiable conventions of its own. The generated-file exclusion also omits
  `*.config.dart`.
- **CI has its triggers disabled** (neither push nor PR) and in its 110 lines neither `flutter test`
  nor `flutter analyze` appears. No other CI definition exists in the repository.
- **Direct proof that hooks are not enough**: the import converter is enabled in the configuration
  and yet **12 relative imports survive** (7 in the entry point, 5 spread through the design system).
  And the DI generator's configuration declares `preferRelativeImports: true`, contradicting the
  project's own rule.
- **A commit rule declared and violated in 4 of 12 commits**: wrong language and over the length
  limit, with no hook verifying it. Motivates rule 5.
- **Debt accumulated from the absence of verification**, all of it prohibited by its own
  documentation: 12 domain purity violations, 13 imports between features, 15 `Color(0x` + 47
  `SizedBox` + 45 `EdgeInsets` hardcoded, 35 text literals, 19 of 32 badly named events and 8 of 24
  use cases outside the contract.

# ADR-0016: Generate code with build_runner and decide generated-file versioning explicitly

Status: Accepted
Date: 2026-08-12

## Context

The previous decisions depend on code generation: `freezed` for states, events, entities and
`AppError` (ADR-0002, ADR-0004, ADR-0023), `injectable` for the DI graph (ADR-0005) and `drift_dev`
for tables, DAOs and migrations (ADR-0009, ADR-0021, ADR-0025).

The reference project uses four generators and produces **24,582 generated lines against 22,025
hand-written ones**: more than half the code in `lib/` is written by a machine. That works, but it
leaves two decisions untaken explicitly, and both cause visible problems:

- There is no `build.yaml`: everything runs with default options, with no control over which
  generator applies to which folder.
- Versioning of generated files is **contradictory**: `.gitignore` ignores them, yet **5 generated
  files are versioned**. The result is a hybrid state nobody decided on.

## Decision

1. Adopted generators: `freezed`, `json_serializable` (for phase 6 Supabase DTOs),
   `injectable_generator`, `drift_dev` and `flutter_gen_runner` for typed assets.
   `retrofit_generator` is **not** adopted (there is no REST API of our own).
2. **A `build.yaml` exists** declaring the generators and their targets explicitly, rather than
   relying on defaults. It also allows excluding folders and controlling ordering where it matters.
3. **Generated files are NOT versioned.** A single rule in `.gitignore`
   (`*.g.dart`, `*.freezed.dart`, `*.gen.dart`, `*.config.dart`), with no exceptions or whitelists.
   Mandatory corollary: **CI runs codegen before compiling and before running the tests**
   (ADR-0019).
4. **A single, conscious exception**: drift's reference schema used to verify migrations **is**
   versioned, because it is the historical record of the published schema, not a reproducible
   artifact (ADR-0025). It is documented as an exception in `.gitignore` itself.
5. Generated files are excluded from the analyzer and from the coverage denominator, but **nothing
   else** is excluded from coverage (ADR-0018).
6. Hygiene rule: the canonical command is
   `fvm dart run build_runner build --delete-conflicting-outputs`, documented in the README and used
   identically locally and in CI.

## Alternatives considered

**Hand-writing the code that is generated today** (equality, `copyWith`, `fromJson`, DI
registration, SQL queries).
Rejected on volume: it would be ~24,000 lines of repetitive, error-prone code, and the most likely
failure — forgetting a field in `==` or in `copyWith` — is silent. The reference project already
shows that exact failure where it wrote equality by hand: an entity comparing **3 of its 6 fields**.
It is precisely the argument for generating (and for ADR-0023, rule 1).

**Versioning the generated files.**
Rejected, although it has real advantages: the repo compiles freshly cloned, with no codegen step,
and diffs show the effect of a change. It is rejected because it generates massive merge conflicts in
files nobody edits and because it doubles the repository size; besides, a generated file out of sync
with its source is a hard-to-detect source of confusion. What matters is **deciding**: the reference
project's hybrid state (ignored but 5 versioned) is worse than either pure option.

**Using `dart_mappable` or Dart macros instead of Freezed.**
Rejected: macros are not stable for production, and switching generators would mean rewriting every
sealed union with no functional gain. `freezed` is the one that already has 63 proven uses in the
audited codebase.

**Codegen for the row↔entity mapping.**
Rejected for now: mappings with real transformation (collapsing columns, applying value objects) are
not well expressed by a generator, and for the trivial ones ADR-0023 says no separate type should
exist. Whatever little remains is written by hand.

## Consequences

### Positive

- Eliminates ~24,000 lines of repetitive code and the class of silent bug that writing it entails.
- `drift_dev` gives typed queries verified at compile time: a column change breaks the build, not the
  register.
- Structural equality guaranteed on every entity, a requirement of ADR-0002 and ADR-0023.
- A single versioning rule eliminates the hybrid state and the "do I commit this file?" question.
- An explicit `build.yaml` makes the generation pipeline auditable instead of implicit.

### Negative and accepted costs

- **The development cycle gets longer**: every change to a state, entity or table requires
  regenerating before compiling. It is the most noticeable daily friction of this whole set of
  decisions.
- A freshly cloned repo **does not compile** until codegen runs: it has to be documented clearly and
  made mandatory in CI (rule 3).
- Codegen errors tend to be obscure and point at generated files, not at the cause.
- Five generators competing in the same `build_runner` can produce output conflicts and long build
  times; `--delete-conflicting-outputs` is a patch, not a solution.
- More than half the code is not reviewed in a PR (it is ignored), which reduces visibility of what
  actually compiles.
- Rule 4's exception breaks rule 3's uniformity. It is accepted because the reference schema protects
  the most valuable asset (the data), but it has to be documented well or somebody will "fix" it.

## Empirical evidence

From the audited codebase:

**The volume that justifies generating**
- **24,582 generated lines against 22,025 hand-written**: more than half of `lib/` is written by a
  machine.
- Annotation volume: 63 `@freezed`, 28 `@JsonSerializable`, 8 REST-client, 63 injection annotations
  (34 + 18 + 11 by form), 1 module and 1 `@preResolve`.
- The generated DI graph runs to 518 lines with 73 registrations — writing it by hand would be
  unviable.
- The most direct argument: the only entity with hand-written equality **compares 3 of its 6
  fields**. The generator does not make that mistake.

**The defects that are corrected**
- **No `build.yaml` exists** (verified): the five generators run with default options, with no
  control over scope or ordering. Motivates rule 2.
- **Versioning contradiction**: `.gitignore` ignores generated files and yet **5 generated files are
  versioned** — the DI graph and four files from a single feature. Nobody decided that hybrid state;
  it just happened. Motivates rule 3.
- Generated files are excluded from the analyzer, but the exclusion **omits `*.config.dart`** despite
  it being generated: the rule existed only halfway.

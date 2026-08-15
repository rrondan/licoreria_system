---
description: Scaffolds a complete new vertical slice following the project's ADRs
argument-hint: <feature_name> [short description of what it does]
---

You are going to scaffold the `$1` feature following this project's conventions exactly.
Additional context from the user: $ARGUMENTS

## Before generating anything

1. Read `CLAUDE.md` in full.
2. Read `docs/product/02-glossary.md` and verify every name you are about to use is there.
   **If a concept in this feature is not in the glossary, stop and ask** — do not invent names.
   `docs/product/lexicon.md` is the ES → EN authority if the requirement arrived in Spanish.
3. Read `docs/domain/02-business-rules.md` and identify which `BR-XX` rules apply to this feature.
   You will reference them in comments and tests.
4. Look at an existing feature in `lib/features/` and **copy its shape**, not your idea of what it
   should be.
5. Verify the feature does not already exist, wholly or partially.

If any of the above is ambiguous, ask before writing. A question costs a minute.

## What to generate

```
lib/features/<feature>/
  constants/
    <feature>_strings.dart          # all text, none inline
  domain/
    entities/                       # Freezed ONLY. See below.
    repositories/                   # abstract contract, pure Dart
    usecases/                       # only if they validate, orchestrate or compose
  data/
    datasources/                    # extends BaseLocalDataSource
    repositories/                   # <feature>_repository_impl.dart
  presentation/
    bloc/                           # _bloc / _event / _state in separate files
    pages/
    widgets/
      atoms/ molecules/ organisms/
      atoms.dart molecules.dart organisms.dart widgets.dart   # barrels
```

And its mirror in `test/features/<feature>/` with the same structure.

**The feature has no `tables/` folder.** The drift schema is **single and central**: every table
lives in `lib/core/database/tables/`, with one `schemaVersion` and one `MigrationStrategy` for the
whole database. Splitting tables per feature would make it impossible to version the schema as a
unit, and a migration is atomic over the entire database, not over one feature. If this feature
needs a new table, **you do not create it here**: it is created with `/drift-migration`, which is
mandatory for any schema change (ADR-0025).

The domain entity does live in the feature: with `@UseRowClass`, drift uses the Freezed class from
`domain/entities/` as its row type (ADR-0023). Table and entity are separated on purpose.

## Rules you must follow without exception

**Separating reads from commands**
- Reads feeding live UI → the repository exposes `Stream<T>` using drift's `watch`.
- Commands → `Future<Result<T, AppError>>`.
- Never `Stream<Result<...>>`.

**Layers**
- `domain/` does not import Flutter, `data/`, or `core/design_system`. Only `core/error`,
  `core/utils/result`, `core/usecase` and annotations.
- This feature imports no other feature. If you need something from another, promote it to `core/`
  and tell me.
- All imports absolute.

**Entities**
- **Freezed only.** No `Equatable`, no hand-written `==`/`hashCode`, no plain classes. This is not
  a style preference: `@UseRowClass` from ADR-0023 requires a Freezed class, and complete
  structural equality is what BLoC state deduplication depends on. Allowing a second form is how
  you end up with four (ADR-0023, rule 1).

**State**
- Events and states are Freezed sealed unions, in separate files.
- Events in the past tense: `productSearched`, `saleRecorded`.
- The error state **preserves the previous data** when the screen already had content. Never empty
  the UI over a transient failure.

**Errors**
- The datasource converts drift exceptions to `AppError` via `BaseLocalDataSource`.
- The repository re-propagates, never reclassifies.
- The BLoC translates `AppError` into UI text.

**Transactions**
- If the operation touches several tables, the **repository** opens the transaction, exposing a
  single atomic method. The use case never knows about the database.
- If the operation is syncable, write its row to `sync_outbox` **inside the same transaction**.

**UI**
- Zero colors, spacings, font sizes or literal strings. Everything from the tokens and from
  `<feature>_strings.dart`.
- All four `widgets/` barrels exist and are complete.

**Money and quantities**
- Money as `int` céntimos. Quantities as `int`. Never `double`.

## Tests

Generate real tests, not placeholders:
- Domain: one test per use case, with success and failure cases.
- Data: a repository test with a mocked datasource (`mocktail`).
- Presentation: `bloc_test` covering every state transition.
- Every test that verifies a business rule names it in its description:
  `test('BR-23: allows selling with insufficient stock and warns', ...)`.

## When you finish

1. Run `fvm dart run build_runner build --delete-conflicting-outputs`.
2. Run `fvm flutter analyze` and `fvm flutter test`. Both must be clean.
3. Report in a short list:
   - Files created
   - `BR-XX` rules this feature implements
   - Decisions you made that I should review
   - What you left unimplemented, and why

Do not commit. I review first.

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
5. **Check whether `$1` already exists, wholly or partially.** Two different jobs follow from the
   answer, and the difference matters — this command's first real use extended `catalog` from a
   read-only Phase 0 slice into Phase 1's write path, and treating that as greenfield scaffolding
   would have meant regenerating files that already worked.

   - **Does not exist.** Scaffold fresh, as the rest of this document describes.
   - **Exists, wholly or partially** (a prior phase built part of it — commonly the read path, per
     ADR-0022's split). **Read every file in `lib/features/$1/` and its test mirror before writing
     anything.** Then:
     - **Extend, never regenerate.** A file that already works does not get rewritten to fit a
       template; new methods are added to existing classes (a repository contract gains a method,
       a datasource gains one, a BLoC gains an event/handler) rather than duplicated into a second
       one.
     - **The existing decisions are load-bearing, not optional context.** If the feature's own doc
       comments, its `constants/` file, or a project doc already settled something this extension
       touches — a naming choice, a validation rule, which layer owns a piece of logic — follow it.
       Surface a conflict if the new work seems to call for reopening it; do not silently override
       it because the new code would be simpler that way.
     - Everything in "What to generate" below still applies to the **new** files this extension
       needs; it does not mean regenerating the barrels, the entities, or anything already present
       and correct.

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
- `domain/` does not import Flutter, `data/`, or `core/design_system`. What it may import:
  `core/error`, `core/usecase`, any other pure-Dart file under `core/utils/` (not only `result` —
  `id_generator.dart` is the precedent: a use case that assembles an aggregate in memory before
  persisting it needs to assign identity to the new rows itself, and `IdGenerator.newId()` exists
  specifically to be callable without touching the database), the feature's own `constants/`
  (`AppError.validation`/`.business` are constructed in the use case per ADR-0004 rule 2, and the
  message they carry lives in the `*Strings` class like every other user-facing string — not
  `core/design_system`, which is about Flutter, and not another feature's constants), and
  annotations (`freezed_annotation`, `injectable` — a use case still needs `@injectable` to be
  registered). The boundary is Flutter, `data/`, `core/design_system` and other features, not an
  enumerated whitelist of `core/` subfolders — narrowing it further than that is how a legitimate
  need (Phase 1's write path) ends up looking like a violation of a rule nobody meant to block it.
  Decided 2026-08-16, when Phase 1 needed both for the first time; recorded here rather than left as
  a silent divergence between this file and what `/review-architecture`'s P1 actually checks.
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

**Navigation — ADR-0013**
- **Every screen this feature adds is a route in `lib/core/navigation/app_router.dart`**, no
  exceptions. "Screen" means anything with its own `Scaffold` that the shopkeeper navigates *to* —
  she can leave it and come back, and leaving it should not lose the rest of the app's state.
  Register it there; do not mount it via a manual widget stack or a bare `Navigator.push` with an
  inline route.
- **A `showDialog` (or `showModalBottomSheet`) over the current screen, not a route, when the
  interaction does not change context and must be cancellable back to exactly where she was.**
  The test: does dismissing it need to *return* somewhere, or does it just need to *close*? A
  packaging edit inside the product form closes and leaves her on the same form with the same
  scroll position — that is `showPackagingDialog` (`lib/features/catalog/presentation/widgets/
  organisms/packaging_dialog.dart`), the precedent to copy. Checkout and session-close in Phase 2
  are the same shape for the same reason (ADR-0013's own rule 4).
- If you are unsure which one a given screen is, ask rather than default to whichever is less code
  — a dialog masquerading as a screen has no URL and cannot be linked or tested in isolation
  (exactly ADR-0013's account of what the reference project got wrong); a screen masquerading as a
  dialog loses state the moment something else is shown over it.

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

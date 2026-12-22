# CLAUDE.md

**licoreria_system** — point of sale and inventory for a liquor store in Peru.
Flutter Desktop (Windows), 100% offline. SQLite via drift is the only source of truth.
One PC, no backend. Two users from Phase 2 (ADR-0036): the shopkeeper as administrator and an
assistant with fewer permissions, each signing in with a PIN and sharing one cash session.
Syncing to Supabase is phase 6, optional.

This file holds the rules that always apply. The *why* lives in `docs/architecture/adr/`.
The *what* lives in `docs/product/` and `docs/domain/`.

---

## Stack

| Area | Choice |
|---|---|
| UI | Flutter Desktop Windows, Material 3, light theme only |
| State | `flutter_bloc` + `freezed` (sealed events and states) |
| Persistence | `drift` over SQLite — source of truth |
| Preferences | `shared_preferences` — app preferences **only**, never domain data |
| DI | `get_it` + `injectable`, single flat container |
| Errors | Own sealed `Result<T, AppError>`. No `dartz`, no `Either` |
| Native | `dart:ffi` + `package:win32` for ESC/POS printing |
| Tests | `flutter_test` + `bloc_test` + `mocktail` |
| Packaging | Inno Setup |

---

## Platforms

Two platforms are versioned, and they have different jobs (ADR-0035, which superseded ADR-0032 on
2026-12-08).

- **Windows is the development and the deployment target.** Day-to-day work, manual walkthroughs and
  the final acceptance tests happen on Windows, the OS installed on the store's PC. The release build
  and the installer are Windows-only.
- **macOS must keep compiling.** `.github/workflows/macos.yml` builds it on every pull request and on
  `main` (ADR-0040); a red build there is a defect to fix, not an accepted limitation. Launch it by
  hand on the developer's Mac only when a change could plausibly affect it — a new plugin, a native
  dependency, anything under `macos/`.

That second platform is what keeps the architecture honest:

- Every Windows-specific component sits **behind a domain contract with a fake**, and the
  implementation is chosen in the DI container by `Platform.isWindows` (ADR-0028). Printing, the
  cash drawer and anything else touching win32 follow this rule without exception.
- A feature that can only be exercised against real hardware is a feature the test suite cannot
  cover. The fakes are what let `flutter test` run the sale flow in CI with no printer attached.

`ios/`, `android/`, `linux/` and `web/` are **not** versioned. They were removed before the first
commit because this project targets neither. If a later phase needs one — the read-only phase 6
report viewer, say — it is regenerated with one command and nothing has been lost:

```bash
flutter create --platforms=android .
```

---

## Architecture

1. Clean Architecture with vertical slices. Every feature has `domain/`, `data/`, `presentation/`.
2. `domain/` is **pure Dart**. It imports neither Flutter, nor `data/`, nor the design system.
3. `data/` implements the contracts in `domain/`. `presentation/` consumes `domain/` and the
   design system.
4. Features **never import each other**. Anything shared moves up to `core/`.
5. All imports are absolute (`package:...`). No relative imports. Two exceptions (ADR-0001): a test
   importing a file under `test/` or `tool/`, which has no `package:` path, and a barrel's `export`
   of its own folder.
6. `test/` mirrors `lib/` file by file.

### Reads and commands travel different paths — ADR-0022

- **Live UI reads** (stock, cart, cash count, listings): the repository exposes `Stream<T>` built
  with drift's `watch`. The UI updates itself; there are no "reload" events.
- **Commands** (record a sale, take in merchandise, close the session): the repository exposes
  `Future<Result<T, AppError>>`.
- Do not mix them. `Stream<Result<...>>` does not exist.
- **The repository deduplicates the stream before returning it** (ADR-0033). `watch()` re-emits on
  every write to the table, even one that changes nothing, and `.distinct()` alone absorbs it not at
  all because `List ==` in Dart is identity. Use the element-wise helper on `BaseRepository`; never
  return a raw `watch()`, and never deduplicate in the BLoC.

### Transactions — ADR-0024

The transactional boundary is the **repository**. A business operation touching several tables is
exposed as a single atomic method. The use case orchestrates but never knows about the database.

### Errors

`AppError` is a sealed Freezed union with these variants and no others:
`persistence`, `hardware`, `validation`, `business`, `sync`, `unknown`.

Converting an infrastructure exception into an `AppError` happens **only** in the datasource, via
`BaseLocalDataSource`. Repositories re-propagate, never reclassify. The BLoC translates `AppError`
into UI text.

---

## Prohibitions

Each one corresponds to a real, measured failure in the reference project. They are blocking at
review time. `/review-architecture` verifies them.

1. **Never** a file in `domain/` that imports Flutter, `data/`, or the design system.
2. **Never** an entity that is not `@freezed` with complete structural equality.
3. **Never** money in `double`. All amounts are `int` in **céntimos**.
4. **Never** decimal quantities. Everything is `int` in base units.
5. **Never** a `catch` that returns an empty list or a default value, silencing the error.
6. **Never** domain data in `shared_preferences`, nor JSON blobs as a substitute for a table.
7. **Never** colors, spacings, font sizes or literal strings outside the tokens and the `XxxStrings`
   classes.
8. **Never** a use case that only forwards one line to the repository.
9. **Never** a live join to `products` for historical reports. Reports read the snapshots in
   `sale_lines`. The one exception is "Salidas sin venta", which reads the product's name, and nothing
   else, from `products`, because `stock_movements` keeps none (BR-100).
10. **Never** block recording a sale because printing failed.

### Closing a record moves it. It never deletes it.

Debt, an open question, a defect note: when it is resolved, it moves to "Decisions made" in
`docs/plan/status.md` **with the date and the reason**. It is not deleted, and it is not quietly
dropped while rewriting the section around it.

This is not tidiness. It is the failure this project has come closest to, three times, and every
one is in the incident log of `status.md`:

- **The commit-language question** was open question 4. A translation pass rewrote the section that
  raised it, and the question stopped existing. The surviving default happened to be the right one;
  nobody decided anything.
- **D1** was debt against a defect that had already been fixed. The record outlived what it
  described, and the next reader spent time on a bug that was not there.
- **D2** was resolved at the start of Phase 0 and moved rather than removed, so the next session can
  tell "decided" from "never noticed".

A deleted record leaves no trace that it existed, so nothing can detect the loss — which is exactly
what makes this class of mistake silent. The same rule is why the spike record survives the branch
being deleted, and why `status.md` carries an archive instead of a summary.

---

## Conventions

- Files and folders `snake_case`; classes `PascalCase`; members `camelCase`; private `_`.
- Constants: `static const camelCase`.
- Suffixes: `*RepositoryImpl`, `*LocalDataSource`, `*UseCase`, `*Bloc` / `*Event` / `*State`,
  `*Table` for drift tables.
- BLoC events in the **past tense**: `saleRecorded`, `productSearched`.
- Mandatory barrels in `presentation/widgets/`: `atoms.dart`, `molecules.dart`, `organisms.dart`,
  `widgets.dart`.

### Every field of a `@UseRowClass` entity is `required` — including the nullable ones

```dart
const factory Product({
  required String id,
  required String name,
  required int? deletedAt,   // required even though it is nullable
}) = _Product;
```

Non-negotiable, and it costs nothing. `@UseRowClass` (ADR-0023) matches constructor parameters to
columns by name. When a column and its field fall out of sync, drift's generated mapper calls the
constructor without that argument — and `flutter analyze` fails with `missing_required_argument`.
That safety net only exists for `required` parameters. An optional one is filled with its default
and the column is dropped in silence, which is the same class of failure as the empty insertable
`build.yaml` exists to prevent.

Write `required int? deletedAt`, never `int? deletedAt`. Nullability describes the column;
`required` describes the constructor. They are different questions.

### Every new spec names its manual page in "Done when"

A spec that changes what a user does on screen lists the page of `docs/manual/` it adds or updates,
the screenshots it takes again in the app with the demo data, and the task it adds to
`docs/qa/user-manual.md`. A spec with no change on screen says "no manual page" there, so that the
omission is a decision and not an oversight.

The app is laid out at 1366×768, but **the saved image of a whole screen is 2049×1152**: 1.5 pixels
for each one of the app, which `tool/src/manual.dart` assumes when it sizes an image. A dialog is
cropped to its own edges at the same density. An image saved at 1366×768 prints a third smaller in
the PDF, which is the defect D42 recorded.

### Language

**Everything is in English** — code, comments, documentation, tests and commits.

**Commit messages are in English**, Conventional Commits, imperative mood, subject line ≤72
characters. This is the single language the `commit-msg` hook of ADR-0019 rule 5 enforces; there is
no second authority. Decided 2026-08-15, before the first commit.

The only exceptions are Peruvian proper nouns that name institutions, legal instruments or
services, which have no equivalent and would lose precision if translated:
**`RUC`, `NRUS`, `SUNAT`, `Boleta`, `Yape`, `Plin`**.

`Boleta` stays because it is a tax document regulated by SUNAT with its own legal requirements.
Translating it to `Receipt` would merge it with the internal slip, which *is* a `Receipt`.

Three more categories stay in Spanish, and all are content rather than code: the **receipt
template** in `docs/hardware/escpos-printer.md`, which the customer reads at the counter, the
**seeded data** in `docs/domain/03-test-data.md` (product, category and customer names), and the
**user manual** in `docs/manual/`, with the sheet of tasks to try it in `docs/qa/user-manual.md`, which the
administrator and the assistant read.

`docs/product/02-glossary.md` is the naming authority, and it is **bidirectional**: each entry
gives the English term, its code identifier, and the Spanish word the shopkeeper uses. Requirements
arrive in her vocabulary, so that mapping is how they land in the code without losing anything. If
a term is not there, ask before inventing it. The glossary also carries a table of **false
friends** — `Presentation`, `Container`, `Cold`, `Cancel` and six more: respect it.

`docs/product/lexicon.md` is the mechanical ES → EN table, including tables, columns and enum
values.

No i18n. One language in the UI.

---

## Database

- PK of every syncable table: `TEXT` with a client-generated **UUID v7** (ADR-0026). Never
  autoincrement.
- Every table carries `created_at`, `updated_at`, `deleted_at` (logical deletion).
- Enums are stored as `TEXT` with a `CHECK`, never as an integer index.
- File location: `Documents\LicoreriaSystem\licoreria.sqlite`, with `backups\` next to it and, once a
  report is exported, `reports\` too (ADR-0031). The folder is visible on purpose, so the shopkeeper can copy it to a
  USB stick.
- **The SQLite native library is bundled by drift. Never add `sqlite3_flutter_libs`.** With drift
  >= 2.32.0 and `sqlite3` on the 3.x line — which is what resolves today, 3.5.1 — drift ships the
  library itself on both platforms, so behaviour does not differ between macOS and Windows. The
  package is a deliberate no-op since its 0.6.0 and adding it fixes nothing. If Windows ever reports
  "sqlite3 not found", check the `sqlite3` major version in `pubspec.lock` **before** adding
  anything; the full procedure is in `docs/plan/status.md` under Decisions made.
- **Every schema change goes through `/drift-migration`.** Bump `schemaVersion`, add the step, dump
  to `drift_schemas/` and **add its migration test**. No exceptions (ADR-0025).
- Declared invariants live in `docs/domain/04-invariants.md` with their verification mechanism and
  their mandatory test. Thirteen of the twenty-six are not expressible as constraints.

### Business day — ADR-0030

The store sometimes trades until 1 a.m. **Every report and the cash session close group by business
day**, not by calendar date. The business day starts at `store.cutoff_hour` (default 05:00). A sale
at 00:30 belongs to the previous day. Never group by the raw date.

---

## Project commands

| Command | When |
|---|---|
| `/new-feature <name>` | Full scaffolding of a new vertical slice |
| `/drift-migration <change>` | Any schema change. **Mandatory.** |
| `/review-architecture [path]` | Before every commit |
| `/end-session` | When you finish working |

```bash
fvm flutter pub get
fvm dart run build_runner build --delete-conflicting-outputs
fvm flutter analyze
fvm dart run tool/check_architecture.dart
fvm flutter test
fvm flutter run -d windows --dart-define=SEED=demo
fvm flutter run -d windows --dart-define=SEED=history          # the demo data and a trading history
fvm flutter build windows --release
powershell -ExecutionPolicy Bypass -File installer/build.ps1   # the installer (ADR-0031)
```

---

## Public repository

This repo is part of a portfolio and is public. Therefore:

- **Never** commit real business data: trade name, RUC, address, phone, real prices or customers.
  Seeds are fictional (`docs/domain/03-test-data.md`).
- Real data is captured by the first-run wizard and lives only in the local database on the store's
  PC.
- No `.env` with secrets is ever versioned.

---

## When to stop and ask

Do not decide on your own and do not infer silently. Stop and ask if:

- A field, rule or case is missing from `docs/domain/`.
- A concept is not in the glossary, or a Spanish term is not in the lexicon.
- Two documents contradict each other, or an ADR contradicts the domain.
- A business rule admits two reasonable interpretations.
- You would need to violate one of the prohibitions to make progress.
- A schema change would affect data that already exists.

A question costs a minute. A badly inferred schema costs a migration with a real business's data on
top of it.

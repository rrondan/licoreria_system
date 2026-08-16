# Project status

Last updated: 2026-08-15
Current phase: **1 — Usable catalog (not started)**. Phase 0 completed 2026-08-15.

`/end-session` updates this file at the end of each working session. It is the handover to the next
session, which will probably have no context at all.

---

## Health

- `flutter analyze`: **No issues found!**
- `flutter test`: **241 passing, 0 failing**, across 22 test files
- Database `schemaVersion`: **1** — 19 tables, dumped to `drift_schemas/drift_schema_v1.json`
- Runs on macOS: **PASS** on the canonical check below (build, launch, still alive after 5s), with
  and without `--dart-define=SEED=demo`
- Compiles on Windows: **yes, verified by CI** — see below

### What the Windows CI actually proves, and what it does not

Run [`31925721348`](https://github.com/rrondan/licoreria_system/actions/runs/31925721348) on
`ae8bfc2`, green in 5m34s, all ten steps: checkout → Flutter 3.47.0 → `pub get` → **codegen** →
`flutter analyze` → `flutter test` → `flutter build windows --release` → artifact
`licoreria-system-windows` (12.4 MB).

**Proven on Windows:** the repository builds from a **fresh clone** — the codegen step runs there,
so nothing depends on a generated file someone happened to have locally. `flutter analyze` is clean
on Windows. **All 241 tests pass on Windows**, and most of them open a real SQLite database, which
settles the `sqlite3` question empirically: `sqlite3` 3.5.1 ships `hook/build.dart` and compiles the
native library as a code asset for the host. There was never anything for `sqlite3_flutter_libs` to
add. Do not add it (see the Database section of `CLAUDE.md`).

The workflow's codegen guard **removed itself as designed**. It was written to skip codegen until
`build_runner` became a dependency, so that the workflow would not be red from its first run;
Phase 0 added the dependency and the step now runs on every push.

**Not proven on Windows, because CI compiles and tests but never executes the app:**

| Untested on Windows | Why it matters | Closes in |
|---|---|---|
| `getApplicationDocumentsDirectory()` | Resolves `Documents\LicoreriaSystem\`. The whole data location of ADR-0031 depends on it returning what we expect. | **Phase 3**, on the store's PC |
| Creation of `backups/` | The last safety net before a migration. Never exercised on a Windows filesystem. | **Phase 3** |
| Path separators | `Platform.pathSeparator` is used in all three path constructions (`database_location.dart`, `database_backup.dart`, `factory_reset.dart`). That is a **precaution, not a verification**. | **Phase 3** |

These three are the same dev/deploy boundary ADR-0032 accepts openly. They cannot be closed by CI;
they close the first time the app runs on the machine it was built for.

---

## What exists and works

Genuinely finished, not merely created:

| Area | State |
|---|---|
| **Database schema** | All **19 tables** of `01-data-model.md`, `schemaVersion` 1. UUID v7 PKs, audit columns, money and quantities as `INTEGER`, enums as `TEXT` with `CHECK`. Verified by reading the DDL back out of `sqlite_master`, not by trusting the table classes. |
| **Invariants** | 8 row `CHECK`s and 4 partial unique indexes in the database. Every Phase 0 invariant has its declared named test and passes: INV-01, 03, 04, 06, 09, 18, 21. Plus one extra suite asserting the **seeded dataset satisfies all 23**, including the eleven with no enforcing code yet. |
| **Migrations** | `MigrationStrategy`, `drift_schemas/drift_schema_v1.json` versioned, generated schema classes in `test/core/database/generated/`, and a migration test that inserts representative data at v1 (nulls, a soft-deleted row, a signed movement, the `store` row) and verifies it survives. |
| **Pre-migration backup** | `DatabaseBackup`, with its own tests. Reads `user_version` from byte 60 of the SQLite header rather than opening the file, retains 10 copies, and leaves non-backup files alone. |
| **Cross-cutting core** | `Result<T,E>` with its eight combinators, `AppError` (6 variants), `UseCase` contract + `NoParams`, `IdGenerator` (UUID v7, asserted), `Money` formatting, `AppStrings`. All tested. |
| **`BaseLocalDataSource`** | SQLite error mapping by extended result code, transaction wrapper with verified rollback, stack traces captured at the boundary. Tested against real constraint violations, not synthesised exceptions. |
| **`BaseRepository`** | The ADR-0033 element-wise stream deduplication, and the `Result` guard of ADR-0006 rule 4. Tested. |
| **Design system** | `AppColors`, `AppSpacing` (scale + preconstructed const widgets + ready insets), `AppTextStyles`, `AppTheme.lightTheme` with hover/focus/disabled resolution. |
| **DI** | GetIt + Injectable, flat container. Database as `@preResolve` singleton, datasources/repositories `@lazySingleton`, BLoC `factory`. |
| **Seeds + factory reset** | The Phase 0 instalment: store, 5 categories, 12 products, 18 packagings, 6 returnable links, 3 customers, 2 suppliers, opening stock through the real datasource. Factory reset preserves `parameters`, empties the rest, keeps the schema. |
| **`catalog` feature — read only** | End to end: entities, repository contract, datasource, repository impl, BLoC, page, 2 atoms / 1 molecule / 4 organisms, all four barrels. Lists products with packagings, filters by name in memory (BR-08), looks up an exact barcode on Enter (BR-04, BR-92). **This is the template the other features clone.** |
| **Quality gates** | `analysis_options.yaml` with real rules and four escalated to error. Windows CI green with codegen. |

---

## What is half-finished

**Nothing is half-finished.** Nothing was left mid-change, and there is no code that does not
compile and no red test. What is *absent* is absent by scope, and listed under debt or under the
Phase 0/1 cut — not started is different from half-done, and the distinction is the point of this
section.

---

## Decisions made this session

Recorded in full under **Decisions made** further down. The ones worth reviewing:

1. **`drift` is pinned to exactly `2.34.0`, not `^2.34.3`.** `drift_dev 2.34.0` — which the
   `freezed`/analyzer pin forces — does not compile against drift 2.34.1, .2 or .3: `drift_dev
   schema dump` dies on `allSchemaEntities`. Measured against all four patches. Without the dump
   there is no versioned schema and therefore no migration test, so this is load-bearing, not
   cosmetic.
2. **`make_collections_unmodifiable: false` in `build.yaml`.** Freezed 3.2.5 generates invalid Dart
   for a **named** collection parameter (`required final List<T>`), which `flutter analyze` does not
   report and `flutter test` fails to load. This is a generator defect being worked around; revisit
   with freezed 4.
3. **`AppError implements Exception`.** It is thrown across the datasource/repository boundary, so
   it should say so. ADR-0003 notes the reference project's `AppError` did *not*; here that hole is
   closed rather than documented.
4. **`04-invariants.md` was corrected, not overridden.** INV-02 and INV-01's promotion test moved
   from Phase 0 to Phase 1, because their mechanism is code at product creation and Phase 0 has no
   write path. `roadmap.md` already said Phase 1 for INV-02; the contradiction is resolved in the
   document with a dated note.
5. **The demo seed ships in two instalments.** History (200 sales, 45 sessions, 6 purchases) is
   deferred to Phase 2 and will be written **through the repositories**, not raw companions.
6. **The backup cannot live in `beforeOpen`.** ADR-0025 says it does; drift runs `beforeOpen`
   *after* `onUpgrade`, so it would always be too late. It runs before the database is opened at
   all. **This is the one place the code deliberately does not do what an accepted ADR says.** The
   intention is preserved exactly; the named mechanism could not deliver it. If you want the ADR
   corrected rather than the code annotated, that is a new ADR.
7. **ADR-0034 was written** — unconsumed public declarations are a finding, except on the public
   surface of algebraic types. Prompted by the new review check flagging `Result`'s combinators.

---

## Open questions that block

Ordered by how much they block.

### 1. Does the printer speak ESC/POS or TSPL? — BLOCKS PHASE 2

Unchanged and still the only pending item that could force rework. If it is TSPL, the entire
printing layer changes shape.

**How to resolve it without the PC:** holding the feed button while powering the printer on prints
a self-test page that usually declares the command mode. A photo is enough.

**If decided wrong:** the printing layer is written twice.

### 2. Negative stock — BLOCKS PHASE 2, and now also the seed

BR-23 proposes allowing a sale with insufficient stock, warning rather than blocking. **Phase 0
already assumes it:** `recordMovement` lets stock go negative, `StockBadge` renders it in red as
information rather than an error, and there is a test naming BR-23 asserting exactly that.

**If decided wrong** (blocking is chosen), the change is small in the schema — no migration — but it
inverts the sales flow and invalidates three Phase 0 tests. Cheap now, expensive after Phase 2.

### 3. The assistant — affects `cash_sessions` from v1

If a second person serves customers, users and cash shifts appear, and that touches a table that
already exists. **If decided wrong**, it is a migration against a table holding real sessions.

### 4. The remaining undecided business rules

The other five of the eight in `docs/domain/02-business-rules.md`. None blocked Phase 0. The two
that will bite first in Phase 1/2: **BR-19** (does the chilled toggle start chilled or ambient — the
schema does not care, the UI does) and **question 6** (crate and bottle deposits quoted separately
or together — UI only, no schema impact).

### 5. Four ADRs claim Phase 0 and were deliberately not built

Each is an omission, not an oversight, and each needs a decision on when it lands:

- **ADR-0020** — the rotating file logger. Its own header calls rules 1–4 and 6–8 a Phase 0
  deliverable; neither `roadmap.md` nor the session scope listed it. **Stack traces are now being
  captured with nowhere to send them**, so this is the one with an accruing cost.
- **ADR-0013** — GoRouter. Rule 1 says every screen is declared in the router. Phase 0 has one
  screen and `main.dart` uses `home:`. The second screen forces this.
- **ADR-0014** — `.env` + `AppConfig`.
- **ADR-0021** — `shared_preferences` with typed accessors.

---

## Debt taken on purpose

Two findings are open: D3 from the documentation audit, and D4 from the Phase 0 architecture review.
D1 was retired on 2026-08-15 — see the incident log, because *why* it was retired matters more than
that it was. **D2 was resolved on 2026-08-15**, at the start of Phase 0, and moved to "Decisions
made" rather than deleted: a closed debt that vanishes leaves the next session unable to tell
"decided" from "never noticed".

### D4 — Five units built in Phase 0 have no test of their own

Found by `/review-architecture` on 2026-08-15, at the end of the Phase 0 session. `test/` mirrors
`lib/` file by file (ADR-0017 rule 2), and these have no mirror. Accepted rather than fixed, each
with the phase that closes it — an untested unit with no date is how the reference project ended up
with 0 of 5 services covered.

| Unit | Closes in | Why it is deferred |
|---|---|---|
| `core/database/database_location.dart` | **Phase 3** | It resolves `Documents\LicoreriaSystem\` through `path_provider`. A unit test would assert that a mocked platform channel returns what it was told to, which tests the mock. Verified end to end on macOS instead; the real verification is Windows, on the store's PC. |
| `core/database/database_opener.dart` | **Phase 3** | Same, plus the `--dart-define=SEED` branch, resolved at build time and therefore not variable from a test. Both branches were verified by building macOS twice and inspecting the resulting database. |
| `core/di/injection.dart` | **Phase 1** | What is worth testing is that `configureDependencies()` resolves every registration without throwing, and that is worth writing when there is more than one feature in it. The reference project had **zero** tests on its DI container, so this is the item most likely to rot. |
| The five `catalog` widgets | **not scheduled** | ADR-0017 rule 8 puts UI last by risk. What costs money — the stock figure, the price, the chilled surcharge — is already asserted through `catalog_page_test.dart`, which drives the real widgets. Individual widget tests would add files without adding coverage. |

`core/utils/id_generator.dart` was on this list and was **closed the same day**: it protects the
irreversible primary-key decision of ADR-0026, nothing else in the suite would notice if it silently
returned a v4, and the whole thing is four assertions.

### D3 — `suppliers` is the only table without a business rule of its own

It appears in F5 and in Phase 4, so it is not redundant, but no `BR-XX` governs it: BR-73 only
mentions it in passing. The other 18 tables have a rule or a flow that uses them. It may be correct
for a purely descriptive table to have no rules — noted in case the missing rule shows up while
building Phase 4.

---

## Next concrete step

**Ask for the photo of the printer's self-test page.** It is still the only pending item that could
force rework, it does not require access to the PC, and it blocks Phase 2 — which is two phases
away, which is exactly why asking now costs nothing and asking late costs the printing layer.

If you would rather write code: Phase 1 starts with the catalog **write** path — create a product
with its factor-1 packaging in one transaction (INV-02), and promote another default when the
current one is deactivated (INV-01). Both invariants already have their declared test names waiting
in `04-invariants.md`, and `catalog`'s read path is the template to extend, not to rewrite.

---

## How to bring the project up

```bash
fvm flutter pub get
fvm dart run build_runner build --delete-conflicting-outputs
fvm flutter analyze
fvm flutter test

# Working session: hot reload, attached console. Needs an interactive terminal
# with a foreground graphical session.
fvm flutter run -d macos

# With the fictional catalog loaded — 12 products, 18 packagings, opening stock.
# Without the flag the database starts empty and only the 8 regulatory
# parameters are seeded.
fvm flutter run -d macos --dart-define=SEED=demo
```

All of the above run today. `-d windows` verifies the deployment target and is **not available from
this machine**; that is what the CI workflow covers, and it is green.

---

# Archive

Everything below is the record of how the project got here. It is kept rather than
summarised away: this repository has three logged occasions on which a record vanished
because something around it was rewritten, and the convention in `CLAUDE.md` now forbids it.

---

## Decisions made

All design-phase decisions are recorded as ADRs. All 33 are `Accepted` except ADR-0008, superseded
by ADR-0023. Modelling decisions worth revisiting before coding are listed at the end of
`docs/domain/01-data-model.md`.

**Commit language: English** (2026-08-15). This was the last thing blocking the first commit.
ADR-0019 rule 5 requires a `commit-msg` hook enforcing a single language, and until now there were
two authorities saying different things. `CLAUDE.md` is now the only one, and ADR-0019 rule 5 points
at it instead of restating it.

**ADR-0023 is confirmed as written: `@UseRowClass` over a Freezed entity** (2026-08-15). The spike
below validated it end to end. Plan B — drift's classes behind a `typedef` — also works, and was
rejected because it forces `domain/` to import `data/`. ADR-0023's "requires validating in a spike
before committing to the schema" is now discharged.

**Reactive reads are deduplicated in the repository** (2026-08-15, **ADR-0033**). The spike measured
that drift's `watch()` re-emits on every write to a watched table even when the rows are unchanged,
and that `.distinct()` alone absorbs none of it because `List ==` is identity in Dart. The
element-wise comparator lives on `BaseRepository`, not in each BLoC. This is a new decision, not an
edit to ADR-0022 — an accepted ADR is not edited.

**Every field of a `@UseRowClass` entity is `required`, nullables included** (2026-08-15). Closes
the one hole the spike left open in ADR-0023: an optional parameter out of sync with its column is
dropped silently, a `required` one fails at `flutter analyze`. Recorded in `CLAUDE.md` under
Conventions rather than as an ADR, because it is a coding convention that implements ADR-0023, not a
decision of its own.

**`sqlite3_flutter_libs` is deliberately NOT a dependency** (2026-08-15). Counterintuitive enough
that it gets the long version, because the first real failure on Windows will point straight at the
wrong fix.

*What resolved:* `sqlite3` **3.5.1**, transitive, pulled by `drift` 2.34.3 and `drift_dev` 2.34.0.
`sqlite3_flutter_libs` is not in `pubspec.lock` at all.

*Why that settles it:* from **drift 2.32.0** onward, when the resolved `sqlite3` is on the 3.x line,
drift bundles the SQLite native library itself. Adding `sqlite3_flutter_libs` contributes nothing.
The 3.x resolution is the good case, and we are two minor versions above the cutoff.

*Why the package still exists, and what `+eol` means:* since its own 0.6.0, `sqlite3_flutter_libs`
is an intentional **no-op**. It was kept on pub only so that libraries which used to depend on it
could migrate to `package:sqlite3` 3.x without breaking, and so the old Flutter build scripts stay
out of the compilation. `+eol` marks that absorbed role, not an abandoned or unsafe package. Seeing
it as a transitive no-op in some other project's lock file is fine.

*If Windows ever reports "sqlite3 not found" — do not add `sqlite3_flutter_libs`.* That is the wrong
fix and it will appear to be the right one. Check, in this order:

1. `grep -A3 '^  sqlite3:' pubspec.lock`. If it says **3.x**, the package is not the problem and
   installing it will not help; the fault is in packaging or in the DLL not shipping with the
   installer (ADR-0031).
2. If it says **2.x**, something dragged the old line back. *Then* the fix is
   `sqlite3_flutter_libs: 0.5.42` as a direct dependency with that exact pin — **not** `^0.6.0`,
   which does nothing. Prefer restoring `sqlite3` to 3.x over adding the package.

*Why this is worth a paragraph rather than a line:* macOS ships SQLite with the operating system,
Windows does not. A wrong resolution here would work perfectly on the development target and fail
only on the deployment target, and the Windows CI compiles but does not execute — so nothing in the
pipeline would catch it. That is precisely the dev/deploy divergence ADR-0032 exists to prevent,
showing up in the very first real dependency. Re-check the `sqlite3` major version after any change
to `drift` or `drift_dev`.

**Audit columns follow a criterion, not a list — D2 closed** (2026-08-15). `01-data-model.md`
required `created_at`, `updated_at` and `deleted_at` on every table while `print_queue` and
`sync_outbox` declared only `created_at`, and the exception was documented for the PK but not for the
audit columns. Resolved in favour of the exception, written as a rule a future table can apply on its
own: **a table that is local and ephemeral — it does not sync, and its rows are consumed rather than
edited — carries only `created_at`; every other table carries the trio.** Today that covers exactly
`sync_outbox` and `print_queue`. `store` and `parameters` are long-lived configuration and carry the
full trio, which is what the schema implements. The `store`/`parameters` PK exception was documented
in the same place and the same form, because it had the same shape of hole: real, reasonable, and
written down nowhere.

**Phase assignments in `04-invariants.md` were corrected, not silently overridden** (2026-08-15).
That document assigned phases before `roadmap.md` drew the Phase 0 / Phase 1 cut by direction of
data, and two assignments contradicted it — INV-02 (its mechanism is code at product creation) and
INV-01's promotion test (deactivating a packaging is a write). `roadmap.md` already listed INV-02
under Phase 1. Both moved to Phase 1 with a dated note explaining the move, instead of preferring one
document in silence. Phase 0 gains one test that covers the gap: `seeded demo data satisfies all 23
invariants`, asserted against the whole seeded dataset including the rules with no enforcing code
yet.

**The demo seed ships in two instalments** (2026-08-15). Phase 0 seeds catalog, configuration,
customers, suppliers and opening stock; the 200 sales, 45 cash sessions and 6 purchases are deferred
to Phase 2 and will be written **through the repositories**, not through raw companions. Writing them
now would mean a generator upholding INV-10, 11, 12, 15, 17, 22 and 23 on its own — a second, untested
rule set running beside the real one — and nothing in Phase 0 reads a sale anyway. Recorded in
`03-test-data.md` so the document does not describe data the code does not produce.

**Two platforms are versioned: `windows/` and `macos/`** (2026-08-15, ADR-0032). Windows is the
deployment target; macOS is the development target and **must run at all times** — if it stops
launching, that is a defect, not an accepted limitation. Verified on 2026-08-15 with Xcode 26.6:
`flutter build macos --debug` succeeds. That is the baseline the rule is measured against from here
on.

`flutter create` had scaffolded all six. `android/`, `ios/`, `linux/` and `web/` were removed before
the first commit so they never enter history: 94 files for platforms this project does not target.

**This is not a closed door.** If phase 6 ever needs the read-only mobile report viewer, the
platform is regenerated with one command and nothing is lost:

```bash
flutter create --platforms=android .
```

`.gitignore` deliberately keeps the `/android/app/{debug,profile,release}` and
`**/ios/Flutter/.last_build_id` rules for exactly that reason: the day a platform comes back, its
build artifacts are already excluded.

Note that `flutter create` rewrites `.metadata`: it dropped `windows` from the platform list and
re-added a reference to a deleted iOS file. Both were corrected by hand. Check that file after
regenerating any platform.

---

## Spike: `@UseRowClass` + Freezed — 2026-08-15

Closed open question 2 and unblocked Phase 0. It ran on branch `spike/use-row-class`, which was
**deleted on 2026-08-15** once Phase 0's round-trip test exercised `build.yaml` against real
sources — that was the condition it existed to satisfy. Everything the branch was owed had already
been transplanted by hand: the dependency pins, `build.yaml`, the `required`-on-nullables
convention, ADR-0033, and the record below. **Nothing is consultable on that branch any more; this
section is the whole of what it produced.**

Both variants of ADR-0023 were built end to end against the real `products` and `packagings` of
`01-data-model.md` and exercised by mirrored test suites — 12 cases for A, 13 for B, all passing.
`packagings.type` carries the enum, so the converter question is answered on the table that
actually has one; `products` has no enum column.

### Verdict: **A works. Adopt A** — `@UseRowClass` on a Freezed class in `domain/`.

| Check | A — `@UseRowClass` | B — `typedef` |
|---|---|---|
| `build_runner` completes | yes, **needs `build.yaml`** | yes, no config |
| `select` returns the domain type | yes | yes |
| `insert` / `update` via companion | yes | yes |
| `insert` / `update` from the entity | yes, via `.toInsertable()` | yes, direct |
| `watch` emits | yes | yes |
| `copyWith` | yes | yes |
| `join` with `packagings` | `readTable` → domain type | `readTable` → domain type |
| Enum as TEXT via `textEnum` | yes | yes |
| Structural equality | Freezed | drift's `DataClass` |
| `domain/` stays free of `data/` | **yes** | **no** |

### The one real friction in A, and its fix

`@UseRowClass(Product, generateInsertable: true)` generates an insertable that maps **no columns
at all**:

```dart
Map<String, Expression> toColumns(bool nullToAbsent) =>
    ProductsCompanion().toColumns(false);   // every field dropped
```

The cause is builder order, not Freezed. By default `drift_dev` analyses `product.dart` *before*
`freezed` has generated the `_$Product` mixin that declares the getters, so drift sees a class with
no fields. The build only **warns** (`...but some are missing: id, name, ...`).

It does not corrupt data: both `insert` and `replace` throw `InvalidDataException` at drift's
verification layer before touching SQLite. It fails loudly, and `flutter analyze` also flags the
generated `_object` field as unused. But it fails at runtime, not at build.

The fix is a four-line `build.yaml`, written once for the whole project:

```yaml
global_options:
  freezed:
    runs_before:
      - drift_dev:drift_dev
```

Verified by clean rebuild in both directions: with the file, the insertable maps all twelve columns
and 26/26 tests pass; without it, the insertable is empty and exactly the two A tests that go
through `.toInsertable()` fail, while all 13 B tests still pass.

**The constructor itself gave no friction.** Freezed's `const factory Product({...}) = _Product;` is
accepted by `@UseRowClass` as-is — no named constructor, no `@JsonKey`, no annotation. The only rule
is that parameter names equal the columns' Dart names, which ADR-0023 already accepts as a cost.

### Why A over B, given A needs a config file

The `build.yaml` is a **fixed, one-time cost**, not per-entity ceremony. Per entity, A and B are
equally clean, so A does not move the ceremony — it removes it and pays once at the project root.

What decides it is the last row of the table. B's `typedef` requires
`domain/entities/entities.dart` to `import` `data/database_b.dart`, which is a direct violation of
CLAUDE.md rule 2 and ADR-0001 rule 2. The typedef does not remove that coupling, it only gives it a
domain-sounding name. B also leaks `Value<T>` into every caller, because drift's `copyWith` spells a
nullable column as `Value<int?>` — so clearing `deleted_at` reads
`copyWith(deletedAt: const Value(null))` all the way up into `presentation/`. In A that is
`copyWith(deletedAt: null)`, and `domain/` imports nothing but `freezed_annotation`.

B's genuine advantages, for the record: no `build.yaml`, no build-order dependency, `replace(entity)`
with no `.toInsertable()` hop, and a `copyWith` that can distinguish "set to null" from "leave
alone" — which Freezed also does correctly, verified.

### Residual risk of A — closed, not accepted

Two risks were identified. One is closed outright, the other reduced to a documented tripwire.

**Closed: the silent-drop hole in the safety net.** A field out of sync with its column is not
silent — drift's generated mapper calls the constructor without that argument and `flutter analyze`
fails with `missing_required_argument`. The spike noted that this only holds for `required`
parameters, leaving optional ones to be dropped quietly. That hole is now shut by a convention that
costs nothing: **every field of a `@UseRowClass` entity is declared `required`, including the
nullable ones** — `required int? deletedAt`, never `int? deletedAt`. Nullability describes the
column; `required` describes the constructor. The rule is in `CLAUDE.md` under Conventions. With it,
every possible desynchronisation between column and field fails at `flutter analyze`, not at
runtime.

**Remaining: `build.yaml` is load-bearing and its purpose is not self-evident.** Deleting it degrades
to a build warning plus a runtime `InvalidDataException`, not a compile error. Contained by the
comment in the file itself and by the Phase 0 exit criterion in `roadmap.md` — one round-trip test
per table, which fails loudly if the insertable ever comes back empty. That criterion also covers
what the `required` rule cannot: a column with no field at all on the entity.

### Two findings that change ADR-0022, independently of A or B

1. **drift's `watch()` does not deduplicate.** It re-emits on every write to the table, including a
   write that leaves the rows identical. Measured in both variants: four emissions where three were
   expected.
2. **Structural equality is necessary but not sufficient.** The emitted value is a `List`, and
   `List ==` in Dart is identity, so `.distinct()` on its own absorbs nothing. Deduplication needs
   an element-wise comparison: `.distinct(_sameProducts)` brought it back to three emissions.

ADR-0022 says "the UI updates itself; there are no reload events", which is right, but the
deduplication it implies is not free. **The repository is where `.distinct()` with a list comparator
belongs** — otherwise every BLoC rebuilds on every unrelated write to the table. Worth folding into
ADR-0022 before the first repository is written.

### Toolchain constraint found on the way — applies to the project, not to the spike

`drift_dev` and stable `freezed` do not co-resolve today. `drift_dev` 2.34.5 needs `analyzer ^13.0.0`;
`freezed` 3.2.5 needs `analyzer <11.0.0`. Left alone, pub silently resolves `freezed 4.0.0-dev.3`, a
prerelease, which is not acceptable for a foundation.

The stable combination, and what the spike pins:

```yaml
drift: ^2.34.3
drift_dev: ^2.34.0      # not ^2.34.5 — that one drags in analyzer 13
freezed: ^3.2.5
build_runner: ^2.15.1   # ^2.16.0 also drags in analyzer 13
```

This is unrelated to the A/B choice — the project needs Freezed for BLoC states and `AppError`
either way — but it is the reason `drift_dev` and `build_runner` cannot float to latest yet. Revisit
when `freezed` 4 goes stable.

---

## Incident log

### 2026-08-15 — An open question was not decided. It disappeared.

Worth recording because it is a real instance of the failure mode ADR-0019 argues against, and a
concrete case is worth more than the abstract argument.

**What happened.** Commit language was open question 4 in this file: `CLAUDE.md` said commits in
Spanish, the developer's global rules said English, and ADR-0019 rule 5 requires a `commit-msg` hook
enforcing *one* language. Two authorities, one hook, no decision.

Then the whole corpus was translated to English. The translation rewrote `CLAUDE.md`'s Language
section as "everything in English, commits included" — and open question 4 vanished from this file
along with the section that had raised it. Nobody decided anything. The question stopped existing.

**Why it is worth writing down.** The outcome was correct by luck: English is what we would have
chosen. But it arrived by omission, and the same mechanism could just as easily have silently
dropped a decision where the surviving default was wrong. Nothing failed loudly. The question did
not get answered, it got overwritten.

It was caught in the final pre-commit pass only because the checklist asked to close it explicitly,
and closing it required finding it first.

**What it confirms.** ADR-0019's argument is that a rule living in two places is a rule that will
diverge, and that the divergence will not announce itself. This is that, observed in our own
documentation, in a repository with no code yet and one maintainer. The reference project's 4-of-12
commit violations are the same failure at a later stage.

**What changed as a result.** `CLAUDE.md` is now the single authority on commit language, ADR-0019
rule 5 points at it instead of restating it, and the decision is dated in "Decisions made" rather
than living only as a resolved absence. The general lesson is already enforced: `/review-architecture`
checks glossary and invariant coverage precisely so that this class of silent loss is detectable by
machine rather than by someone remembering.

### 2026-08-15 — D1 was debt against a defect that no longer existed

The same mechanism as the entry above, running in the opposite direction, found while trying to
spend one character fixing it.

**What happened.** D1 recorded that flow F8 in `03-operational-flows.md` cited `(BR-64)`, the
reorder-level alert, where it meant `BR-65`, the stocktake. The fix was to change one digit. The
file already said `(BR-65)`. It has said so in every commit: `git log -p --all` over that path never
contains the string `BR-64`, so the miscitation was corrected during the translation from Spanish —
where it was `RN-64`/`RN-65` — and the debt entry describing it was carried across untouched.

A full cross-check confirms it: 63 rules defined in `02-business-rules.md`, 148 `BR-XX` references
across the corpus covering all 63, **zero broken**. D1's own claim of "the other 41 references
resolve correctly" was also stale; there are 148.

**Why it is worth writing down.** The previous entry is about an open question being silently
answered by a rewrite. This is about a *defect record* being silently invalidated by one. Both cost
nothing this time, and both are the same failure: the document and the record of the document drift,
and the drift does not announce itself. A stale debt entry is the cheaper of the two — it wastes a
few minutes — but it also erodes trust in the rest of the list, which is what makes the list useful.

**What changed as a result.** D1 is retired rather than fixed, and this entry says so, because
deleting it silently would have been a third instance of the same failure. The remaining debt is
renumbered nowhere: D2 and D3 keep their identifiers, since they are referred to by number.

**What it suggests.** `/review-architecture` already checks glossary and invariant coverage by
machine. The `BR-XX` cross-reference check used here is three lines of Python and catches both a
broken reference and a claim about reference counts going stale. Worth folding into that command
when Phase 0 touches it.

---

### The canonical macOS check — ADR-0032

ADR-0032 says the app must run on macOS at all times and that a failure is a defect, not a
limitation. That rule is only enforceable if everyone measures it the same way, so this is the
measurement:

```bash
APP="build/macos/Build/Products/Debug/licoreria_system.app"
BIN="$APP/Contents/MacOS/licoreria_system"

fvm flutter build macos --debug \
  && open "$APP" \
  && sleep 5 \
  && (pgrep -f "$BIN" >/dev/null && echo "PASS: running after 5s" || echo "FAIL: not running")

pkill -f "$BIN"
```

**PASS** means the build succeeded *and* the process was still alive five seconds after launch. The
delay is the point: it separates "it launched" from "it launched and stayed up", which is where a
failing database open or a bad DI graph will show.

**FAIL** is any of: the build failing, `open` returning non-zero, or `pgrep` finding no process.

**Not a failure:** the line `Failed to foreground app; open returned 1`. It comes from
`flutter run -d macos` invoked from a background or non-interactive shell — CI, an agent, a detached
process — and reports only that the window could not be brought to the front. The app builds and the
process runs. Verified on 2026-08-15: the same binary, launched with `open`, foregrounds and returns
0. Use the block above instead of `flutter run` whenever the caller has no terminal; do not read
that line as ADR-0032 being violated.

`-d windows` is for verifying the deployment target, not for day-to-day work, and it is not
available from this machine — that is what the CI workflow covers.

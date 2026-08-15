# Project status

Last updated: 2026-08-15
Current phase: **0 — Foundations (not started)**

`/end-session` updates this file at the end of each working session. It is the handover to the next
session, which will probably have no context at all.

---

## Health

Scaffolding only — there is no business code yet, so these numbers say the toolchain works, not that
the system does.

- `flutter analyze`: clean, no issues
- `flutter test`: 1 passing (the `flutter create` smoke test)
- Database `schemaVersion`: n/a — no schema yet
- Runs on macOS: **PASS** on the canonical check below (build, launch, still alive after 5s)
- Builds on Windows: not verified locally — that is what the CI workflow is for (ADR-0032)
- Flutter SDK: **3.47.0**, pinned exactly in `.fvmrc` and `pubspec.yaml` (ADR-0015)
- Codegen toolchain: resolved and stable, **no prereleases** — `analyzer` 10.2.0, `drift` 2.34.3,
  `drift_dev` 2.34.0, `freezed` 3.2.5, `build_runner` 2.15.1. `pubspec.lock` is versioned and is the
  resolution authority; see the spike section for why these cannot float to latest yet.

---

## What exists and works

Documentation, plus the toolchain the spike validated. Still not one line of business code.

| Document | Status |
|---|---|
| `README.md` | Complete |
| `CLAUDE.md` | Complete |
| `docs/product/01-vision-and-scope.md` | Complete |
| `docs/product/02-glossary.md` | Complete — bidirectional EN ↔ ES |
| `docs/product/03-operational-flows.md` | Complete |
| `docs/product/lexicon.md` | Complete — ES → EN translation authority |
| `docs/domain/01-data-model.md` | Complete |
| `docs/domain/02-business-rules.md` | Complete, with 8 undecided rules |
| `docs/domain/03-test-data.md` | Complete |
| `docs/domain/04-invariants.md` | Complete — 23 invariants with test and phase assigned |
| `docs/hardware/escpos-printer.md` | Complete, with one open risk |
| `docs/hardware/hid-scanner.md` | Complete |
| `docs/plan/roadmap.md` | Complete |
| `docs/architecture/adr/` | 33 ADRs — 21 inherited and sanitized, 12 original |
| `.claude/commands/` | 4 commands |
| `pubspec.yaml` + `pubspec.lock` | Codegen toolchain pinned, resolution versioned |
| `build.yaml` | Builder order for ADR-0023. Load-bearing — see the spike section |
| `lib/core/database/tables/analysis_options.yaml` | Scoped lint exception for drift's `check()` idiom |

The documentation passed a publication audit on 2026-08-14. Its blockers are resolved; what stayed
open is below. The report was deleted along with the source material it quoted.

The whole corpus was translated to English on 2026-08-15, before any code existed and before the
repository was initialized — the only moment at which it was free.

---

## What is half-finished

Nothing.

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

Closes what was open question 2 and unblocks Phase 0. Branch **`spike/use-row-class`, deliberately
not merged**: it carries throwaway code under `lib/spike/` and `test/spike/`, plus three artefacts
that are *not* throwaway and must be transplanted by hand — the dependency pins, `build.yaml`, and
the two findings below that change ADR-0022.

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

## Open questions that block

Ordered by how much they block.

### 1. Does the printer speak ESC/POS or TSPL? — BLOCKS PHASE 2

If it is TSPL, the whole printing layer changes.

**How to resolve it without the PC:** holding the feed button while powering the printer on prints
a self-test page that usually declares the command mode. A photo is enough. Alternative with a PC:
the `.bat` in `docs/hardware/escpos-printer.md`.

### 2. Undecided business rules

The eight at the end of `docs/domain/02-business-rules.md`. The two most pressing:

- **Negative stock**: is selling without stock allowed, or blocked? (BR-23 proposes allowing it)
- **Assistant**: if a second person serves customers, users and cash shifts appear, and that
  touches `cash_sessions` from v1.

### 3. Minor pending decisions

- The store's real trade name — captured at first run, never versioned
- Initial state of the chilled toggle (BR-19)

---

## Debt taken on purpose

Two findings from the documentation audit that were accepted without fixing. Neither blocks Phase 0.
D1 was retired on 2026-08-15 — see the incident log, because *why* it was retired matters more than
that it was.

### D2 — `print_queue` and `sync_outbox` do not meet the audit convention

`01-data-model.md` requires `created_at`, `updated_at` and `deleted_at` on every table. These two
only have `created_at`. It is reasonable — they are local, ephemeral and do not sync — but the
exception is documented only for the PK, not for the audit columns. Either document it or add the
columns; today the model contradicts itself on a minor point.

### D3 — `suppliers` is the only table without a business rule of its own

It appears in F5 and in Phase 4, so it is not redundant, but no `BR-XX` governs it: BR-73 only
mentions it in passing. The other 18 tables have a rule or a flow that uses them. It may be correct
for a purely descriptive table to have no rules — noted in case the missing rule shows up while
building Phase 4.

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

## Next concrete step

Ask for the photo of the printer's self-test page. It is the only pending item that could force
rework, and it does not require access to the PC.

Phase 0 is unblocked and the transplant from `spike/use-row-class` is **done** — the four dependency
pins, `build.yaml`, this spike record, the `required`-on-nullables convention and ADR-0033. The
branch stays unmerged and `lib/spike/` and `test/spike/` stay on it; nothing else is owed to it.

The first real work of Phase 0 is therefore the database skeleton: `AppDatabase`, the `products` and
`packagings` tables as the spike modelled them, and the round-trip test per table that
`roadmap.md` now requires as an exit criterion.

---

## How to bring the project up

```bash
fvm flutter pub get
fvm dart run build_runner build --delete-conflicting-outputs
fvm flutter analyze
fvm flutter test
fvm flutter run -d macos
```

All five run today. `flutter run -d macos` is the command for **working** — hot reload, an attached
console. It needs an interactive terminal with a foreground graphical session.

`--dart-define=SEED=demo` is not wired up yet. It arrives with the seeding of
`docs/domain/03-test-data.md` in Phase 0, and this block should gain it then.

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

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
- Builds on macOS: **yes**, verified `flutter build macos --debug`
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
| `docs/architecture/adr/` | 32 ADRs — 21 inherited and sanitized, 11 original |
| `.claude/commands/` | 4 commands |
| `pubspec.yaml` + `pubspec.lock` | Codegen toolchain pinned, resolution versioned |
| `build.yaml` | Builder order for ADR-0023. Load-bearing — see the spike section |

The documentation passed a publication audit on 2026-08-14. Its blockers are resolved; what stayed
open is below. The report was deleted along with the source material it quoted.

The whole corpus was translated to English on 2026-08-15, before any code existed and before the
repository was initialized — the only moment at which it was free.

---

## What is half-finished

Nothing.

---

## Decisions made

All design-phase decisions are recorded as ADRs. All 32 are `Accepted` except ADR-0008, superseded
by ADR-0023. Modelling decisions worth revisiting before coding are listed at the end of
`docs/domain/01-data-model.md`.

**Commit language: English** (2026-08-15). This was the last thing blocking the first commit.
ADR-0019 rule 5 requires a `commit-msg` hook enforcing a single language, and until now there were
two authorities saying different things. `CLAUDE.md` is now the only one, and ADR-0019 rule 5 points
at it instead of restating it.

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

## Open questions that block

Ordered by how much they block.

### 1. Does the printer speak ESC/POS or TSPL? — BLOCKS PHASE 2

If it is TSPL, the whole printing layer changes.

**How to resolve it without the PC:** holding the feed button while powering the printer on prints
a self-test page that usually declares the command mode. A photo is enough. Alternative with a PC:
the `.bat` in `docs/hardware/escpos-printer.md`.

### 2. Does `@UseRowClass` play well with Freezed? — BLOCKS PHASE 0

A 30-minute spike. If it fights back, ADR-0023's plan B is to use drift's generated classes
directly as domain types via `typedef`. Both paths avoid the empty mapping ceremony, and both keep
structural equality.

### 3. Undecided business rules

The eight at the end of `docs/domain/02-business-rules.md`. The two most pressing:

- **Negative stock**: is selling without stock allowed, or blocked? (BR-23 proposes allowing it)
- **Assistant**: if a second person serves customers, users and cash shifts appear, and that
  touches `cash_sessions` from v1.

### 4. Minor pending decisions

- The store's real trade name — captured at first run, never versioned
- Initial state of the chilled toggle (BR-19)

---

## Debt taken on purpose

Three findings from the documentation audit that were accepted without fixing. None blocks Phase 0.

### D1 — `03-operational-flows.md` cites the wrong rule

The stocktake flow (F8) cites `(BR-64)`, which is "Reorder level alert". The correct rule is
**BR-65**, "A stocktake is recorded as an adjustment", which says literally what the flow describes.
It is the only miscitation in the repository: the other 41 `BR-XX` references resolve correctly.

*(Carried over from the Spanish original, where it was `RN-64` / `RN-65`.)*

**Cost to fix:** one character. **Cost of not fixing:** an agent following the flow will implement
the restocking alert believing it is implementing the stocktake.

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

---

## Next concrete step

Ask for the photo of the printer's self-test page. It is the only pending item that could force
rework, and it does not require access to the PC.

In parallel, the `@UseRowClass` spike.

---

## How to bring the project up

```bash
fvm flutter pub get
fvm dart run build_runner build --delete-conflicting-outputs
fvm flutter run -d windows --dart-define=SEED=demo
```

Not applicable yet: the project has not been created.

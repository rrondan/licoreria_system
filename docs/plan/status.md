# Project status

Last updated: 2026-12-17
Current phase: **1 — Usable catalog, merged to `main` 2026-12-09 (PR #1).** Its follow-up,
`catalog/returnable-unflag-and-retry` (PR #2: D6.1 and the retry on a failed load), was merged the
same day, and so was `design/cusco-visual-identity` (PR #3): the Cusco visual identity (ADR-0037)
and the design canvas's layouts for the five Phase 1 screens at 1366×768 (ADR-0038), both
accepted when it merged. **Phase 2 started 2026-12-09 with users and PIN (ADR-0036)**, on
`phase-2/users-and-pin` (PR #5): schema v3, sign-in, the two roles, the read-only catalog for the
assistant. The PR #5 review was answered on 2026-12-09, which brought schema v4 (the PIN wait,
BR-117). PR #5 was merged on 2026-12-10. **The cash session (PR #6) was merged on 2026-12-10**
(`073a138`): open with a float, withdrawals and cash deposits, close with the count, and the
start-of-day question (BR-70 to BR-78), with ADR-0039's form validation. The forms pull request
(PR #8, D9) and the shared outbox writer (PR #9, D11) were merged the same day (`c9bf17a`).
**The sales screen (F1 to F3) was merged on 2026-12-11** (PR #10, `6cf1622`, its review
answered the same day): the cart, returnables and checkout, schema v5 (D10), laid out as the design
canvas's proposal, and the persistent dark shell (ADR-0013). **The sales list with voiding (F7) was
merged on 2026-12-11** (PR #11, `5df6fad`, its review answered the same day): a fourth tab,
Ventas, and schema v6 (three indexes for the sales list). **The printing layer was merged on
2026-12-11** (PR #12, `7382dcb`, its review answered the same day). **The closing summary (BR-74) was
merged on 2026-12-11** (PR #13, `5932335`, its review answered the same day). **The Boleta (BR-40 to
BR-43) was merged on 2026-12-12** (PR #16, `c59c3ca`, its three audits answered), with schema v7.
**The tab (F9, BR-80 to BR-85) was merged on 2026-12-12** (PR #22, `ec78f12`, its two audits
answered), with schema v8: a fifth tab, Clientes, and "Fiado" at checkout. With it, everything the
roadmap lists for Phase 2 is written. The follow-up to its last audit was merged the same day (PR #23,
`c0f4916`). Of Phase 2's three exit criteria, the day of forty sales that balances is a test since
2026-12-12 (PR #24, `cc4497e`); the other two are checked by hand, see "Next concrete step".
**Phase 3 started 2026-12-12 with the first-run wizard (F10)**, merged on 2026-12-13 (PR #25, `674fd92`,
its two audits answered): the store's data, the administrator and the recovery code on an empty database,
and "Datos de la tienda" to correct them. No schema change. The follow-up to its last audit was merged the same
day (PR #26, `507a7f9`). **The backup was merged on 2026-12-13** (PR #27, `40e2e4d`, its two audits
answered): automatic copies, "Respaldo" with the copy to a USB stick, and the notice on the dark bar (BR-123 to
BR-126, ADR-0041). No schema change. The follow-up to its last audit was merged on 2026-12-14 (PR #28,
`3b94f5d`). The installer (ADR-0031) was merged the same day (PR #29, `26784cf`), and so was the follow-up to its audit
(PR #31, `bc49e17`). **The stocktake (BR-65) was merged on 2026-12-15** (PR #32, `d9db652`): "Contar" in the
catalog's detail pane, which is how the opening quantities are typed. No schema change. Its audit left three
suggestions, D28. The follow-up to the second audit of PR #31 (D26) was merged the same day (PR #34, `e5def83`). The
follow-up to the second audit of PR #28 (D23.7, D23.8) was merged on 2026-12-16 (PR #35, `d124fcd`), its three
audits answered. Its first blocked on one finding, fixed on the same branch, and left D23.11. D28 was closed on
`phase-3/stocktake-audit-follow-up`, merged on 2026-12-16 (PR #36, `314f60f`). **Phase 4 started 2026-12-16 with
merchandise intake (F5)**, merged on 2026-12-16 (PR #37, `f0443fb`): a purchase by pack in a sixth tab,
Compras, which brings the stock in as movements and recomputes the weighted average cost, with the assistant
recording one only with the administrator's PIN typed on the spot (BR-115). No schema change. Open question 12 is
closed with it. Its timed QA case waits for the barcode scanner, which arrives 2026-12-27. **Step 2, the suppliers
(BR-127), was merged on 2026-12-17** (PR #38, `32441c4`): registered and edited by the administrator in
"Proveedores", a sub-screen of Compras, and chosen, optionally, on the purchase. No schema change. D3 is closed
with it, and its audit left D32. **Step 3, the stock exits (BR-62, BR-63), was merged on 2026-12-17** (PR #39,
`44006c5`): "Registrar salida" in the catalog's detail pane records shrinkage, own use or an external withdrawal,
with a reason and, if an external withdrawal was paid in cash, its money in Caja. No schema change. **Step 4, the
empties handed to the supplier (BR-32)**, is written on `phase-4/empties-to-supplier`, not yet merged: the purchase
shows "Envases entregados al proveedor", one count per returnable its lines carry, and each count above 0 takes
those empties out of stock. No schema change. Item 10 of "Rules not yet decided" is closed with it. See "Phase 4,
in steps" and "Next concrete step".
Phase 0 completed 2026-08-15.

`/end-session` updates this file at the end of each working session. It is the handover to the next
session, which will probably have no context at all.

---

## Health

- `flutter analyze`: **No issues found!**
- `flutter test`: **1972 passing, 0 failing**, across 231 test files (2026-12-16, on Windows, on
  `phase-3/stocktake-audit-follow-up` with the audit of PR #36 answered; 1971 as it went up for review; 1967 on `phase-3/backup-second-audit-follow-up` with the audit of PR #35 answered; 1965 as it went up for review; 1962 on `phase-3/installer-second-audit-follow-up`, which has PR #32 in
  it; 1926 across 228 on
  `phase-3/installer-audit-follow-up` with PR #30 in it; 1920 across 226 on `catalog/pending-review` as it was merged; 1897 across 227 before that merge; 1891 across 225 on `phase-3/backup-audit-follow-up` as it was merged; 1879 on `phase-3/backup` as it was merged; 1871 before its first audit; 1783 across 208 on `phase-3/setup-audit-follow-up` as it was merged; 1772 across 206 on `phase-3/first-run-wizard` as it was merged; 1720 across 197 on `phase-2/close-out` as it was merged; 1711 across 196 on `phase-2/tab-audit-follow-up` as it was merged; 1694 across 194 on `phase-2/tab` as it was merged; 1684 with what its two QA runs found fixed; 1681 after the first; 1668 across 192 with D18 closed; 1662 across 191 with PR #21 in it; 1655 before it; 1540 across 174 on `phase-2/pre-tab-fixes` as it
  was merged; 1528 on `phase-2/boleta-audit-follow-up` as it was merged; 1521 on
  `phase-2/boleta` as it was merged; 1384 across 167 on
  `phase-2/closing-summary` with the PR #13 review answered; 1382 as it went up for review; 1354
  across 164 on
  `phase-2/printing` with the PR #12 review answered; 1312 across 157 as it went up for review, with
  the printing layer walked through by the owner; 1217 across 143 on
  `phase-2/sales-list` with the PR #11 review answered; 1191 across 142 as it went up for review;
  1185 before the Caja UX review; 1120 across 134 on
  `main` after PR #10 merged, the same as its branch with the review answered; 1063 across 130
  at `411ca0e`, with the shell, the second sale redesign and the trigger fix; 1061 before the fix; 1035 across 127
  after the first redesign; 1024 across 126 before
  the redesign; 906 across 116 on
  `refactor/shared-outbox-write` after answering the PR #9 review; 901 across 116 before it; 893
  across 114 on `forms/adr-0039-migration` after
  answering the PR #8 review, the same as `main` after PR #8 merged; 880 across 112 before it; 846
  across 107 on `main` after PR #6 merged, the same as its branch with the review answered; 839 across 106 after the
  walkthrough's three fixes; 818 across 104 before them; 713 across 84 on
  `phase-2/users-and-pin` after answering the PR #5 review; 618 across 69 with the users slice
  written and not yet committed; 497 after answering
  the PR #3 review on `design/cusco-visual-identity`, 433 before it, 418 before the
  rebase onto `main` after PR #2 merged, 396
  before the ADR-0038 layouts, 389 after D6.1 and the product form's retry, and 368 across 31 at
  the PR #1 merge)
- The first-run wizard was driven from inside the app (the `verify` skill) on 2026-12-12 and 13, on empty throwaway
  databases with fictional data: the three steps with their errors, closing with the code on screen and
  opening again, "Datos de la tienda", the cutoff locked after the first session, and a ticket printed to a
  file with the corrected data. **The developer has not walked it yet.**
- The backup was driven from inside the app (the `verify` skill) on 2026-12-13, with the demo seed and a
  **simulated** stick: the copy on start, "Copiar a USB" with and without a stick, a close whose copy failed
  (it closed, the bar said it, and the next start made the copy), the week's notice seen by the assistant, and
  a copy from the stick put in the place of the database by hand.
- The backup was tried the same day with a **real stick** (32 GB, FAT32) and the normal build on a throwaway
  database: the automatic copy did not touch it while unknown, "Copiar a USB" left the same bytes as on the PC,
  the next copies went by themselves on closing the session, also after unplugging it and plugging it in again,
  and nothing else on it changed. It found two defects, both fixed; see Decisions made. The first copy to a
  stick with no folder yet, where the app froze, was repeated after the fix: it answered all the time. The
  stick was quick that time too, so the slow case itself was not seen again.
- Walkthrough of the Boleta (PR #16) on Windows: **done**, confirmed by the developer on 2026-12-12.
- QA of the tab (`docs/qa/fiados.md`): **all 22 cases passed** in the running app on 2026-12-12, at
  `f7fbd6a`. C1 to C18 had passed before, at `8a16002`; C19 to C22 came with the fixes that run led to.
  Two fixes of screen details came after the second run, checked with tests and by hand in the app.
- Walkthrough of the forms pull request (PR #8) on Windows (2026-12-10): **done.** The owner tried
  every migrated form with the demo seed (errors under each field, focus, live clearing, the text
  limits and their counter) and everything worked. The first administrator's form was not walked:
  it shows only on an empty database.
- Visual walkthrough of `design/cusco-visual-identity` on Windows (2026-12-09): **done.** The owner
  used all five ADR-0038 screens in the running app with the demo seed, at 1366×768, and accepted
  them; see Decisions made. Was **partial** earlier the same day (screenshots from an off-repo
  harness only). The demo seed has twelve products, so it cannot show PR #3 review finding B1,
  which needs a list past about forty rows.
- Walkthrough of the tab on Windows: **done** by the developer on 2026-12-12, at `cbd6602`, all but closing
  a cash session with tab sales, which the QA's C17 covers. Before it, the same day, the demo build was driven
  from inside (the `verify` skill): a new customer, sales on the tab alone and mixed with cash, payments
  in cash and by Yape, a payment over the debt refused, a payment and a paid sale voided, the assistant,
  and a close that balanced, with its printed summary.
- Database `schemaVersion`: **8** since 2026-12-12 (`phase-2/tab`): `tab_movements` gains the payment
  method, its cash session, who recorded it and its void, and `cash_movements` the tab payment behind a
  movement. The step rebuilds `tab_movements`, which nothing wrote before, and stops if it holds a row.
  Dumped to `drift_schemas/drift_schema_v8.json`. Before that: **7** since 2026-12-12 (PR #16): two
  nullable columns,
  `cash_sessions.consolidated_boleta_threshold` (2026-12-11) and `sales.boleta_recorded_at`
  (2026-12-12, added to the step before it was released). The v3 step now rebuilds both tables from
  their frozen v3 text. Dumped to `drift_schemas/drift_schema_v7.json`; migration tests cover v6 → v7
  and v1 → v7 chained. Before that: **6** — three indexes for the sales list (PR #11). Before that:
  **5** since 2026-12-10 —
  one index, `idx_cash_movement_session` on `cash_movements (cash_session_id)`, which closes D10. No
  table or column changed. Dumped to `drift_schemas/drift_schema_v5.json`; migration tests cover
  v4 → v5 (shape, data kept, index present) and v1 → v5 chained. Before that: **4** since
  2026-12-09 (PR #5 review, on `phase-2/users-and-pin`) —
  two columns on `users` for the PIN wait (BR-117): `failed_pin_attempts` and `pin_locked_until`,
  local state that never reaches the outbox. Dumped to `drift_schemas/drift_schema_v4.json`. The
  v3 step now creates `users` from a frozen copy of its v3 DDL instead of the live table class,
  which would otherwise have created the v4 columns early and broken the v4 step. Migration tests
  cover v3 → v4 and v1 → v4 chained. Before that: **3** since 2026-12-09 (commit 3cdd2af on
  `phase-2/users-and-pin`; this line said 0a9d474, the hash before the rebase onto `main`, until
  the PR #5 review caught it) — 20 tables: `users` added, and the "who did it" columns on `sales`, `cash_sessions`,
  `cash_movements`, `purchases` and `products` (ADR-0036). Dumped to
  `drift_schemas/drift_schema_v3.json`. The step was dry-run on a copy of a v2 development database
  (20 products, `integrity_check` ok). Before that: **2** — 19 tables, plus a fifth partial unique
  index (`idx_packaging_returnable`, INV-08's second clause), dumped to
  `drift_schemas/drift_schema_v2.json`.
- Runs on macOS: **PASS** on the canonical check (build, launch, still alive after 5s), verified
  three times across the session, most recently after every fix in this closing round
- Compiles on Windows: **PASS** in CI (run 31960605197, 2026-08-16) and, since 2026-12-08,
  **runs on Windows** locally: `flutter build windows --debug` with Visual Studio 2022 17.14, launched
  with `SEED=demo`, still alive after 5s, all five Phase 1 screens driven by hand.
- Runs on macOS: **not re-verified since 2026-08-16.** Since ADR-0035 (2026-12-08) macOS is the
  secondary platform: `.github/workflows/macos.yml` checks that it compiles on every pull request
  and on `main` (ADR-0040), and a launch is checked by hand on the developer's Mac only when a change
  could affect it.

### What this session's checks prove, and what they do not

> Written 2026-08-16. **The gap it describes was closed on 2026-12-08** — the five screens were
> driven by hand on Windows; see "Walkthrough findings" and Decisions made. Kept as written.

`flutter analyze` and `flutter test` are clean, and the macOS canonical check passed — but that
check is a **headless launch**, not a walkthrough. No interactive terminal with a foreground
graphical session was available this session (the same limitation the canonical-check note in this
file has always flagged for `flutter run -d macos`), so **none of the five new screens were
manually driven**: quick add, bulk load, category management, the product edit form, or the
barcode-not-found → quick-add hop from the catalog listing. Coverage today is `bloc_test` over
every BLoC's logic, `flutter_test` against a real in-memory database for every repository/datasource
method, and the existing widget-driven `catalog_page_test.dart` for the read path. **Nobody has
looked at the new screens rendered.** CLAUDE.md's rule to use a UI feature in a browser/app before
calling it done was not satisfiable this session for that reason, not skipped by choice — flagged
here rather than silently reported as done. First thing to do with an interactive session.

---

## What exists and works

Genuinely finished, not merely created:

| Area | State |
|---|---|
| **`catalog` feature — read path** | Unchanged from Phase 0, still the template. |
| **`catalog` feature — write path (new)** | Product creation (**quick add only** — see the decision below), full editing (name, category, `reorderLevel`, `isReturnable`, `isChillable`, packagings with add/edit dialog, returnable links per packaging), product and packaging activate/deactivate (immediate, reversible, with INV-01 promotion), category create/rename/reorder. All backed by real transactions, real invariant checks against a real in-memory SQLite database, and outbox writes. |
| **`SaveProductUseCase` / `QuickAddProductUseCase`** | The two use cases this phase needed. Validate INV-01, INV-02, INV-05, INV-07 against the assembled aggregate before the repository ever opens a transaction; delegate INV-08's code half (a live query) to the repository. Fully tested, including the rejection path for each invariant. |
| **INV-01's promotion half, INV-02, INV-08 (both clauses)** | Deferred from Phase 0 because they needed a write path. INV-08's second clause moved from "code, in the repository" to a partial unique index (`schemaVersion` 2, `/drift-migration`) — see the decision below. All have named tests, both at the datasource level (real DB) and, where applicable, the use-case level (validation). |
| **Outbox (ADR-0029)** | Starts filling from this phase, not Phase 6 — `products`, `packagings`, `packaging_returnables` and `categories` all write their row inside the same transaction as the business operation. Two dedicated atomicity tests force a mid-transaction failure and assert nothing survives, entity or outbox row. `sync_outbox_table.dart`'s comment, which said "empty until Phase 6," was corrected — it contradicted ADR-0029 rule 1. |
| **`AppLogger` (ADR-0020, rules 1–4, 6, 8)** | Rotating file logger, size-based rotation with retention, uncaught-error capture wired into `main.dart` via `runZonedGuarded` + `FlutterError.onError`, level configurable via `AppConfig.logLevel` (`--dart-define=LOG_LEVEL`). **Tested** — level filtering, line format, rotation and retention math, and the write-failure path (caught, not propagated, reported through an injectable `onWriteFailure` rather than silently dropped). Rule 5 (business log) stays deferred to Phase 2 per the ADR's own text; rule 7 (persistent UI channel for hardware/business errors) has no producer yet either. |
| **`AppConfig` (ADR-0014, minimal form)** | Just the log level, build-time, via `String.fromEnvironment`. The rest of ADR-0014 — `.env` files, `flutter_dotenv`, dev/prod database separation — deliberately deferred; see the decision below. |
| **GoRouter (ADR-0013)** | The only navigation mechanism from this phase on. Five routes — the catalog at `/` and four sub-screens nested under it (flat until W1, 2026-12-08), no `StatefulShellRoute` yet (that is Phase 2's persistent shell, per the ADR's own note). Packaging edits are a `showDialog`, not a route (rule 4). |
| **Quality gates** | Same `analysis_options.yaml` as Phase 0. `/review-architecture` ran twice this session — once mid-session, found 7 real violations in the code just written, all fixed and re-verified clean. |

---

## What is half-finished

- **Counting in packs and loose units (`rrondan/issue-108`, 2026-12-29).** Issue
  [#108](https://github.com/rrondan/licoreria_system/issues/108), spec `docs/specs/count-in-packs.md`, BR-65. Written, with
  its tests; its decisions are in Decisions made. No schema change. Its cases passed in the
  app on 2026-12-30, and what was left before the merge is closed there. Only the pull request is missing.
- **The store license (`rrondan/issue-93`, 2026-12-25).** Issue [#93](https://github.com/rrondan/licoreria_system/issues/93),
  spec `docs/specs/store-license.md`, BR-128. Selling, and money in a "Salida externa", need a license for the PC, which
  the developer issues with `tool/license.dart`. "Licencia", in the user menu, shows the PC's code and loads it, for both
  roles. No schema change; one new package, `cryptography`. Written and tested; its decisions are in Decisions made. Still
  to do before the merge:
  - ~~The owner accepts ADR-0043, which is `Proposed`.~~ **Closed 2026-12-25** — moved to Decisions made.
  - ~~The QA cases of `docs/qa/store-license.md` have not been run in the app.~~ **Closed 2026-12-25** — moved to Decisions
    made.
  - ~~The screenshot `licencia.png` of `docs/manual/15-la-licencia.md`, taken in the app without `SEED`, with fictional data,
    a throwaway key and the code `TEST-TEST-TEST-TEST`, at 2049×1152. The chapter has no image until then: a link to a file
    that is not there stops `tool/build_manual.dart`. It goes after the steps of "Cargar una licencia".~~
    **Closed 2026-12-25** — moved to Decisions made.
  - ~~The owner checks the screen choices in `docs/specs/store-license.screens.md`.~~ **Closed 2026-12-25** — moved to
    Decisions made.
- ~~**The screenshots of chapter 14 of the manual (`rrondan/issue-84`, 2026-12-21).**~~ **Closed 2026-12-21** — moved to
  Decisions made. Original text: "The chapter now explains "Pagos y horas", "Anuladas y salidas" and "Exportar a Excel",
  but `reportes-resumen.png` and `reportes-productos.png` are from before the four section pills and "Exportar CSV", and
  the two new sections have no image. They are taken in the app with `SEED=history` on the previous month, at 2049×1152,
  with no image showing the path of the notice."
- **The reports, first pull request (`rrondan/issue-77`, 2026-12-21).** One QA case is not fully seen in the app: in
  C1 of `docs/qa/business-reports.md`, the rows of "Por día" for 24 to 30 November 2026 were never on screen, because
  the driver cannot scroll. The scroll test of `reports_page_test.dart` covers it: it scrolls a long table of
  "Productos" with the same `ReportTable` that "Por día" uses, and the datasource test checks one row per day. The
  owner looks at those rows by hand.
  - ~~The screenshots of `docs/manual/14-los-reportes.md`.~~ **Closed 2026-12-21** — moved to Decisions made. Original
    text: "One thing its spec asks for is still to do: the screenshots of `docs/manual/14-los-reportes.md`, taken in
    the app with `SEED=history` on the previous month, at 2049×1152."
  - ~~The flag `SEED=history` in the project commands of `CLAUDE.md`.~~ **Closed 2026-12-21** — moved to Decisions
    made. Original text: "Two things its spec asks for are still to do: the screenshots of
    `docs/manual/14-los-reportes.md`, taken in the app with `SEED=history` on the previous month, at 2049×1152, and the
    flag `SEED=history` in the project commands of `CLAUDE.md`."
- ~~**No manual UI walkthrough of the five new screens.**~~ **Closed 2026-12-08** — moved to
  Decisions made. Original text: "See 'What this session's checks prove, and what they do not,'
  above. Not a code gap — a verification gap, and the only one left: `AppLogger` had the same shape
  of gap (real code, no test) and it was closed this session — see Decisions made."
- ~~**W4, a flaky logger test**~~ — **fixed 2026-12-08**, see the table below. Original text: "Not a
  code gap in the app; a test that sleeps instead of awaiting."

- **The users and PIN slice (Phase 2, ADR-0036) is approved by the owner and in review as a pull
  request** (2026-12-09). On `phase-2/users-and-pin`: schema v3 (3cdd2af), then `core/auth/`, the
  `users` feature, the router's sign-in redirect and restricted routes, the read-only catalog for
  the assistant, the demo users. Analyze clean, 618 tests green. The owner walked it in the running
  app with the demo seed the same day; the one finding (the recovery code field did not add its
  dashes as she typed) was fixed before the commit. What it does **not** do yet:
  - ~~**BR-114's review side.** An assistant's quick add creates the product marked
    `pending_review`, and an administrator's save clears the mark, but the catalog list does not
    show the mark yet and there is no "pending review" filter.~~ **Closed 2026-12-14**, see
    Decisions made.
  - ~~**BR-115.** Purchases do not exist yet, so neither does the administrator's PIN typed on the
    spot.~~ **Written 2026-12-16** on `phase-4/merchandise-intake`, not yet merged: in Compras the
    assistant sees an authorization panel, and the administrator's PIN typed there lets them record
    that one purchase. See Decisions made, 2026-12-16.
  - ~~**The catalog's activate/deactivate goes straight to the repository.** It is hidden from the
    assistant in the UI, and the route guard covers the other screens, but no use case checks
    the role on that one command.~~ **Closed 2026-12-09** (PR #5 review B1): six catalog commands,
    not one, reached the repository without a role check. All six now go through use cases that
    check `editCatalog`. See Decisions made, 2026-12-09.
  - ~~**No manual walkthrough** of the four new screens in the running app.~~ **Closed
    2026-12-09:** the owner used them with the demo seed and approved the slice.

- **The cash session slice (Phase 2, F6) is merged** (PR #6, `073a138`, 2026-12-10). It stays in
  this section for what it does not do yet. No schema change: the tables existed
  since v1 and gained their "who" columns in v3; this slice maps them to Freezed entities
  (`@UseRowClass`) and adds a converter for `cash_movements.type`, whose stored values are
  snake_case. The SQL is identical, checked against the v4 dump. What it does: the cash screen at
  `/cash`, a chip in the catalog's bar, the open/withdrawal/deposit/close dialogs, the
  start-of-day question (BR-75, BR-76), the overdraw warning (BR-77), the outbox rows. What it does
  **not** do yet:
  - ~~**Sales.** No sale writes a `sale` movement yet; the summary's "Ventas en efectivo" line is
    there and reads zero. BR-20 (a sale needs an open session) applies once sales exist.~~
    **Written 2026-12-10** on `phase-2/sale-screen`: a sale's cash part writes a `sale` movement,
    and BR-20 is checked in the sale's transaction. See the sales screen below.
  - ~~**BR-74, printing the close.** Waits for the printer (open question 1).~~ **Written
    2026-12-11** on `phase-2/closing-summary`, behind the print queue. Its undocumented-sales line
    came with the Boleta, on `phase-2/boleta`.
  - ~~**BR-43, the consolidated Boleta at close.** Waits for sales; its three columns stay null.~~
    **Written 2026-12-11** on `phase-2/boleta`.
  - ~~**A walkthrough in the running app.** Not done; the owner reviews first.~~ **Done
    2026-12-10.** The developer walked it with the demo seed and reported every item passing:
    sign-in and the start-of-day question (BR-75), opening, withdrawals and deposits, the overdraw
    warning (BR-77), the close, the assistant. Three findings, all fixed in the branch and walked
    again: an opening float of zero was accepted (now refused, BR-70), form errors appeared at the
    end of the dialog, one at a time (ADR-0039), and a close that did not balance was stored with
    one press (now confirmed, BR-72). All are under Decisions made. The earlier-day session
    (BR-76) is covered by tests; walking it needs the Windows clock moved forward.

- **The sales screen (Phase 2, F1 to F3) is merged** (PR #10, `6cf1622`, 2026-12-11). It stays in
  this section for what it does not do yet. Written 2026-12-10 on `phase-2/sale-screen`. Scope chosen by the developer that day: the full cart in
  one pull request. What it does:
  - the `sales` feature, at `/sale`, the Venta tab of the persistent shell (both roles); the
    catalog stays the home screen. Until the shell (2026-12-10) a "Vender" button in the catalog's
    bar led there;
  - the shell (ADR-0013, ADR-0037 §10): a dark bar with Venta · Catálogo · Caja, the cash state
    and the user, the tocapu stripe under it; each tab keeps its state;
  - scan or search by name (accent- and case-insensitive), a `6*` prefix for the quantity, quantity
    and removal from the keyboard, the chilled toggle (BR-19), and the stock warning (BR-23);
  - the returnable control per line (F3a to F3c): deposits are charged by default and the empties
    received are entered per returnable type (BR-32, BR-33);
  - checkout with cash (the change shown, an empty amount means exact), Yape, Plin, card and a
    mixed payment that must sum to the total (BR-22, INV-10);
  - one transaction per sale: the receipt number (INV-12), the lines with their snapshots, the
    deposit lines, the stock movements, the payments, the cash movement, and an outbox row for each
    (ADR-0029); BR-20, BR-76 and INV-11 are checked inside it;
  - an unknown barcode is reported under the field and kept there; Enter again, or "Darlo de alta",
    opens quick add (BR-93), which comes back to the sale with the product in the cart;
  - the price charged is the one at checkout (BR-28, 2026-12-11): the cart follows the catalog, a
    line no longer sold is marked and blocks checkout, and the sale is written from the catalog
    as it is inside its transaction;
  - the layout of the design canvas's proposal (2026-12-10, see Decisions made): the total on
    dark, the keys under the selected line, name results over the cart, F1 for every key.
  What it does **not** do yet:
  - **The ticket, printing and the cash drawer** (BR-21's last step). The printing layer comes after the
    sales list; the sale never waits on it (prohibition 10).
  - ~~**The Boleta** (BR-40 to BR-43). Its own pull request, after printing, by the developer's choice
    on 2026-12-10. Every sale is stored with `issued_document = 'none'`.~~ **Written 2026-12-11** on
    `phase-2/boleta`: at checkout, from Ventas, and the single one at the close.
  - ~~**The sales list and voiding a sale** (F7, BR-24): the next pull request, a fourth tab.~~
    **Written 2026-12-11** on `phase-2/sales-list`; see below.
  - ~~**The tab** (F2, `tab` payment)~~ **Written 2026-12-12** on `phase-2/tab`; see below.
  - ~~**BR-114's review side** in the catalog.~~ **Closed 2026-12-14**, see Decisions made.
  - ~~**A walkthrough in the running app.** The owner walks it before the commit.~~ **Done
    2026-12-10**, by the developer, after the second redesign; one defect found and fixed.

- **The sales list with voiding (Phase 2, F7) was merged on 2026-12-11** (PR #11, `5df6fad`). `sales` had its void columns, and
  `stock_movements` and `cash_movements` their `void` type, since v1; the review added schema v6,
  three indexes and no column. What it does:
  - the Ventas tab (`/sales`), the shell's fourth (ADR-0013, amended): the open session's sales,
    newest first, revenue without the voided or the deposits (BR-102, BR-103), a search by
    receipt number and ↑/↓;
  - each sale's detail as sold (BR-100): lines, deposits, surcharges, payments, who sold it; a voided
    one says when, by whom and why (INV-13);
  - "Anular venta" with a reason: the dialog says what to give back by each way it was paid, and asks
    to confirm a cash refund over the expected cash (BR-24, BR-77);
  - one transaction per void: each stock movement reversed, the sale marked voided, the cash part out
    of the drawer, and an outbox row for each (ADR-0029); BR-20, BR-24 and BR-76 checked inside it;
  - both roles see every sale; the assistant voids only their own (BR-110), checked by
    `VoidSaleUseCase` and shown in place of the button;
  - Caja shows a voided sale's cash on its own line, "Anulaciones", and lists each void with its
    reason and who did it;
  - Caja says what its movement list holds, counts the cash sales with a link to Ventas, and names
    the sale each void undid (the UX review, 2026-12-11).
  What it does **not** do yet:
  - **Sales of an earlier session.** The list is the open session's only, as F7 asks; consulting
    older sales (BR-102) belongs to reports. Voiding one stays open question 3.
  - ~~**Reprinting the receipt of a sale.** Waits for printing.~~ **Written 2026-12-11**, merged in
    PR #12.
  - ~~**Voiding a sale with a tab part.** Refused, and the list says why, until the tab (F9) can take
    the debt back (PR #11 review, 2026-12-11).~~ **Written 2026-12-12** on `phase-2/tab`: the void
    takes the debt back (BR-24).
  - ~~**A walkthrough in the running app.** The owner walks it before the commit.~~ **Done
    2026-12-11.** The owner walked it, asked why Caja lists voids but not sales, and the answer
    became the UX review in Decisions made; with its four changes in, everything else passed.

- **The tab (Phase 2, F9, BR-80 to BR-85) was written on 2026-12-12** on `phase-2/tab`, and merged the same
  day (PR #22). What it does:
  - the Clientes tab (`/customers`), the shell's fifth (ADR-0013, amended): the customers with what
    each one owes, a search, and each one's movements;
  - "Fiado" (F3) at checkout, alone or as part of a mixed payment, with the customer, what they owe
    and the warning over their limit;
  - a payment with its method, of no more than the debt; in cash it enters the drawer and Caja names
    the customer;
  - the debt from the old notebook, with its note;
  - voiding a payment, an old debt, or a sale on the tab, each with its reason;
  - the administrator registers customers and sets who may take on a tab; the assistant sells on it,
    takes payments and voids only their own;
  - the receipt names the customer, and the printed close separates what was sold from what was
    collected of the tab.
  What it does **not** do yet:
  - **A receipt for a payment.** Decided so (Decisions made, 2026-12-12). With nothing printed, a cash
    payment does not open the drawer by itself.
  - **The customer's DNI.** The column exists and the form does not ask for it.
  - ~~**A walkthrough by the owner.**~~ **Done 2026-12-12**, see Health.

Nothing else is half-finished: no code left uncompiling, no red test, no file mid-edit.

### Walkthrough findings — first run on Windows, 2026-12-08

The manual walkthrough above happened on 2026-12-08, on Windows — the first time the app ran on
the deployment target at all (built locally with Visual Studio 2022, launched with `SEED=demo`,
stayed up). Findings in the order the shopkeeper's stand-in hit them:

| # | Finding | State |
|---|---|---|
| W1 | **No way back from any sub-screen.** Quick add, category management, bulk load and the product form had no back button: every route was a *sibling* of `/`, so `context.go` built a one-page stack with nothing to pop. Quick add could only be left by saving; categories could not be left at all. | **Fixed 2026-12-08.** The four routes are now children of `/` (URLs unchanged); `test/core/navigation/app_router_test.dart` asserts the route tree and fails against the old router (5 of 6). |
| W2 | **Typing an unknown code in the catalog search did not offer to create the product** — it showed the name-filter message `Ningún producto coincide con "…"`, not the BR-93 notice. That message only appears when Enter was **not** processed, so the code path behind Enter is not yet implicated. | **Closed 2026-12-08 — not a defect.** Enter had not been pressed; with Enter, the BR-93 notice and its "Nuevo producto" action appeared as designed. The scanner sends Enter on its own, so the gap is only for a code typed by hand. Follow-up **implemented the same day**, at the user's request: a typed term of 8+ digits that matches nothing now shows a notice with the same "Nuevo producto" action, no Enter needed (`CatalogState.creatableBarcode`; 6 state tests, 2 widget tests). |
| W3 | **Bulk load: the second product failed with "name required" although the name field looked full.** `QuickAddForm`'s text fields use `initialValue`, which a `TextFormField` reads only at creation. A chained save reset the BLoC to a blank entry, but the screen kept the previous product's barcode, name and price — what she saw and what would be submitted disagreed. Worse than the visible error: an untouched barcode field would have saved the next product **without** the barcode on screen. Also, the page's doc promised focus back on the barcode after each save; it stayed wherever it was. | **Fixed 2026-12-08.** The form keys its subtree on `saveToken`, so fields are recreated on each successful save and never mid-typing; in chained mode the barcode field takes autofocus. `quick_add_form_test.dart` (new, 4 tests) drives the form with the BLoC's real state sequence; the two reset tests failed before the fix. |
| W4 | **`app_logger_test.dart` "line format" failed once in a full-suite run on Windows**, then passed 3 times alone and in the next full run. The test waits a fixed 50 ms for an async file write (`settle()`); under full-suite load that is not always enough. Not caused by this session's changes. It then failed the PR #1 Windows CI run with the other face of the same race: `tearDown` could not delete a log file still held open (`errno = 32`). | **Fixed 2026-12-08.** `AppLogger.pendingWrites` (`@visibleForTesting`) exposes the write queue, and the tests await it instead of sleeping, so a write has reached disk and closed its handle before any read or delete. Logger tests 10/10 and full suite 3/3 green locally afterwards. |

**What passed with no finding**, re-tested after the fixes above: quick add from the "Nuevo
producto" button and from an unknown barcode with Enter (returns to the catalog); bulk load across
several products in a row, including category/chilled inheritance and **undo**; editing a product,
adding a packaging, and opening a packaging's returnable links; category create, rename and
drag-and-drop reorder.

---

## Decisions made this session

Recorded in full under **Decisions made** further down, dated 2026-08-16. This session ran in two
rounds — implementation, then a closing review against it — and the second round resolved every item
the first round had flagged "for review." Nothing below is still open.

1. **Creation happens exactly one way: quick add — closed, not a question.** The "Nuevo producto"
   button on the catalog listing and the BR-93 unknown-barcode flow both open the same minimal form
   (name, category, price, chilled toggle + surcharge); there is no separate full-creation form.
   Confirmed as the intended scope: one creation path, less surface, less divergence. If Phase 3's
   real catalog load surfaces a missing field, it is added there, with evidence.
2. **Quick add now revives a deactivated match instead of colliding on barcode reuse.** INV-04's
   partial unique index excludes `deleted_at`, not `is_active` — a deactivated packaging still owns
   its barcode, on purpose, because deactivating is reversible. That collided with bulk-load's own
   undo (which deactivates): undo a product, rescan the same code, and a naive insert hit the raw
   `UNIQUE` constraint. `QuickAddProductUseCase` now looks the barcode up first — a match that is
   fully active is rejected with a message naming the product (`BR-04`); a deactivated product, or a
   deactivated packaging on an otherwise active product, is reactivated instead of duplicated. Six
   new tests in `quick_add_product_usecase_test.dart` cover both branches plus the lookup-failure
   path.
3. **`ProductFormBloc`'s duplicated INV-01 promotion logic was removed.** It used to re-derive
   "promote the smallest-factor active sibling" locally, for immediate UI feedback, after a
   successful `setPackagingActive`. That handler now emits nothing on success; the draft's
   `isDefault` is picked up from the next `watchCatalog` emission the same way every other write to
   that table already reconciles — one place codes the rule, not two that could drift apart.
4. **BR-23 confirmed: selling without stock is allowed, warns, does not block.** Closes open
   question 2 from Phase 0 — moved out of the open list rather than deleted.
5. **GoRouter and a minimal `AppConfig` enter this phase; the rest of ADR-0014 and all of ADR-0021
   stay deferred.** Closes open question 5 from Phase 0 with a decision, not a default.
6. **INV-08's second clause moved from repository code to a partial unique index**,
   `schemaVersion` 2. `04-invariants.md` was flagged for exactly this review at Phase 0 and this
   session is where it happened.
7. **Both commands this session used for the first time were corrected against that use.**
   `/review-architecture` found 7 real violations mid-session, all fixed; the pass also added two
   entries to `review-architecture.md` itself (a documented `AppLogger`-`catchError` exclusion for
   P5, and a new check for unreferenced `static const` members). `/new-feature`'s domain-import
   allowlist was widened to match what P1 actually checks, and the command gained two sections it
   was missing: how to extend a feature that already exists in part, and when a new screen is a
   `GoRouter` route versus a dialog over the current one (ADR-0013).
8. **`AppLogger`, `LogLevel` and `LogLocation` now have tests.** Found lacking coverage during the
   `/review-architecture` pass and initially left out of that round's fix batch — an oversight, not
   a deferral anyone approved. Closed the same session once flagged: level filtering, line format,
   rotation/retention math, and the write-failure path, which was also hardened in the process — an
   injectable `onWriteFailure` (defaulting to `stderr`) replaces a `catchError` that used to drop the
   failure with no trace at all, so a broken log is now observable, not just non-fatal.

No new ADR. Every cross-cutting decision this session executes (GoRouter, the logger, `AppConfig`)
was already `Accepted` in ADR-0013/0014/0020; nothing here changes layering, the transaction model,
or introduces a new dependency category weighty enough to warrant one.

---

## Open questions that block

Ordered by how much they block.

### 1. Does the printer speak ESC/POS or TSPL? — ~~BLOCKS PHASE 2~~ blocks only the check on the unit (since 2026-12-10)

**2026-12-09:** the shopkeeper's side does not know yet and the printer is not at hand. They will
send the photos they have so the model can be identified and checked online.

**Photos received, same day.** The model is the **MHT-L80G**. The research is in
`docs/hardware/escpos-printer.md`, under "Findings from the box and manual photos". It is **not
resolved**: most likely a 2-in-1 receipt/label printer with a "Switch printing mode" sequence. The
vendor files its `L` models as label machines (TSPL), and it has a cash-drawer output, which is a
receipt feature (ESC/POS). Still needed: the self-test page, and the mode switch if that page says
label.

**2026-12-10:** a search by the exact model found sellers' listings (Flipkart, Alibaba) that give
the `MHT-L80G`'s command set as **"TSPL/ESC/POS"**: it speaks both, so the question narrows to
which mode it is in and how to keep it there. Sources and caveats in
`docs/hardware/escpos-printer.md`, "Findings online". **Not confirmed on the unit.** The store's
owner cannot run the self-test; the developer will, at the store, from **2026-12-27**.

**2026-12-10, later:** the owner agreed to start the printing layer now, for ESC/POS, behind its
contract; only the validation on the unit waits for 2026-12-27. The question stays open until the
self-test page is read, but it **no longer blocks writing code**. See Decisions made, 2026-12-10.

Still the only pending item that could force rework. If it is TSPL, the entire
printing layer changes shape.

**How to resolve it without the PC:** holding the feed button while powering the printer on prints
a self-test page that usually declares the command mode. A photo is enough.

**If decided wrong:** the printing layer is written twice. Since 2026-12-10 the exposure is
smaller: the code is written for ESC/POS behind a contract, so a wrong guess costs the byte
renderer, not the queue or the callers.

### ~~2. The assistant — affects `cash_sessions` from v1~~ — closed 2026-12-09

**Fully decided the same day** — ADR-0036 and BR-110 to BR-116; see Decisions made, 2026-12-09.
Original text kept:

If a second person serves customers, users and cash shifts appear, and that touches a table that
already exists. **If decided wrong**, it is a migration against a table holding real sessions.

**Decided in full, 2026-12-09, later the same day; recorded as ADR-0036 and BR-110 to BR-113.**
The answers to the three questions below:
- The assistant **cannot edit products or prices, nor see reports or margins**. Everything else
  is allowed: selling, voiding, withdrawals, and opening and closing the cash session.
- Each user signs in with a **PIN**.
- **One shared cash session**, with each operation recording who did it (option a).

The questions remain open only in what they left unanswered: see the follow-ups below. The
original text is kept as written.

**The follow-ups below were answered the same day, 2026-12-09.** The answers are now BR-114 to
BR-116, and the data model is extended:
- **(c)** The assistant creates the unknown product with a price, and it is marked pending review
  for the administrator.
- Purchases are administrator-only, unless the administrator types her PIN on the spot.
- A forgotten administrator PIN is recovered with **(a)**, a one-time recovery code shown by the
  first-run wizard.

Open question 2 is now fully decided. The list is kept as it was asked:

**Follow-ups (asked 2026-12-09, answered the same day as BR-114 to BR-116):**
- An **unknown barcode during a sale** while the assistant is signed in. BR-93 opens quick add,
  which creates a product with a price, and creating one is administrator-only.
- **Recording a purchase** shows the cost, and cost is what margins are made of. Can the
  assistant record purchases?
- **A forgotten administrator PIN**: what is the recovery path? It must be decided before the
  first-run wizard is built.

**Decided in principle, 2026-12-09:** yes, separate users. The assistant gets a user of their own
with less power than the administrator (the shopkeeper). Still to be answered before the cash
session is designed:
- **Which actions are administrator-only.** Candidates: editing products and prices, voiding a
  sale, cash withdrawals, closing the session, reports and margins.
- **How each person signs in.** A PIN is the obvious candidate. ADR-0021 rule 5 already says a
  PIN never goes in `shared_preferences`.
- **How users meet the cash session.** One shared session with each sale tagged by who made it, or
  a shift per person with its own count.

This changes the "one user, one PC" premise in `CLAUDE.md` and in the rationale of ADR-0005 and
ADR-0024. Those need to be revisited by an ADR once the three points above are answered, not
edited before then.

### 3. The remaining undecided business rules

Six of the eight in `docs/domain/02-business-rules.md` — BR-23 closed this session (see Decisions
made). The two that will bite first in Phase 2: **BR-19** (does the chilled toggle start chilled or
ambient at the point of sale — the catalog schema does not care, the POS UI does) and **question 6**
(crate and bottle deposits quoted separately or together — UI only, no schema impact). Two more,
lower urgency: whether returnables are tracked per customer or only as global stock, and whether
prices ever vary by hour or day (assumed: no).

**Both of the first two were decided on 2026-12-09.** BR-19 is ambient by default, and question 6
is separately, recorded as the new BR-35. The text above is kept as it was written. The two
lower-urgency rules remain open, along with question 3 (voiding a sale from a closed business day).

### 4. Category deletion — no phase assigned

Phase 1 scope is create, rename, reorder. No delete, and deliberately no migration to support one:
`categories` is catalog structure, seeded once, not store data the shopkeeper churns through. If
Phase 3's real catalog load produces a genuinely surplus category, that is the evidence to decide
this with, and it is a `/drift-migration` when it happens.

### 6. Keys for the shell's tabs — open since 2026-12-10, does not block

ADR-0013 rule 6 asks for section shortcuts. The shell (2026-12-10) has none: F1 to F12 are all
taken on the sale screen, and the developer chose to leave the keys open rather than pick
Ctrl+1/2/3 or Alt+letters now. Until decided, the tabs are reached by mouse only, and are kept out
of the keyboard's Tab order so the sale's field keeps the focus. Deciding it needs: which keys, and
whether they work while a dialog is open (they should not).

### 7. A Boleta number typed too high stays in the suggestion — open since 2026-12-12, does not block

Audit of PR #16, suggestion 1. A number typed too high (`000460` for `000046`) on a sale that can no
longer be corrected, because it was voided or its session closed, keeps being the highest of its
series, so `000461` is suggested. This follows BR-41 as written. **For now it stays**: the shopkeeper
types the paper's number each time until the book passes it. The alternative is to suggest after the
number recorded *last*, which changes BR-41 and goes backwards when an older paper is recorded late.

### 8. How are the series on the store's book written? — open since 2026-12-12, does not block

Audit of PR #16, suggestion 3. Numbers are zero-padded but series are only trimmed and uppercased,
so `001` and `1` are two series, and the same paper can be recorded twice. Deciding the canonical
form needs to see the store's book.

### 9. Can a balance in the customer's favour be given back in cash? — open since 2026-12-12, does not block

Seen running the QA cases of the tab. Voiding a sale already paid (BR-24), or an earlier debt already
paid (BR-84), leaves the customer with money in their favour (BR-83), and nothing in the system gives it
back. **For now it stays** for their next purchase on the tab, and the checkout says how much is left. If
the customer wants it back, the shopkeeper can only record a withdrawal, and the balance does not go
down. Deciding it needs: whether it can be given back at all, whether the assistant may do it, and how it
shows at the close.

The second QA run found one case where it cannot even be spent: a customer who is **no longer allowed a
tab** cannot be picked at checkout (BR-80), so what they have in their favour is stuck until the tab is
allowed again. Their detail now says so. Whether they may spend it all the same is part of this question.

### ~~13. What margin does a sale of a product with no cost yet show?~~ — opened 2026-12-16, closed 2026-12-21

**Decided by the project owner: its lines are left out of the profit and the margin, and the screen says how much was sold with no cost** — see Decisions made. Original text kept:

A sale's line keeps the product's `average_cost` at that moment as its `base_unit_cost`, the snapshot the reports
read (BR-100). A product with no cost yet —
counted stock, or nothing bought but free packs — has cost 0, so its sale stores 0, and the margin report would show
it at 100% margin. **Every product starts that way**: the opening quantities are typed with the stocktake, which
carries no cost, and only a purchase sets one (BR-61, decided 2026-12-16). Deciding it needs: whether the report
leaves those lines out, marks them, or something else, before Phase 5 writes the margin report.

### 14. How is a tab payment recorded wrong corrected once its cash session has closed, or is of an earlier day? — open since 2026-12-19, does not block

Found writing the manual's chapter on collecting the tab. A payment can be voided only while its session
is open and is still of today's business day: the cash of an earlier day refuses it even before it is closed (BR-83,
BR-76, `customers_local_data_source.dart:283`). Nothing corrects it after that: the wrong customer keeps the payment,
or the wrong amount stays taken off the debt. Recording the right payment the next day would bring into that day's cash money that came in before.
**For now**, decided by the owner on 2026-12-19, the manual asks to check the day's tab payments before closing and,
if it has closed already or is of an earlier day, to tell the administrator; it gives no correction. Deciding it needs:
who may correct it, and how it shows in the cash, when the session it belongs to has already been counted.

### ~~12. What cost does counted stock have?~~ — opened 2026-12-14, closed 2026-12-16

**Decided by the project owner: an average cost of 0 means no cost yet** — see Decisions made. Original text kept:

A stocktake (BR-65) adds stock with no cost, so `average_cost` stays 0. In Phase 4 the first purchase after a
count would average the purchase cost with that 0 (BR-61): 100 units counted and 10 bought at S/ 3 give
S/ 0.27. Today stock is 0 or less when a first purchase arrives, so BR-61 takes the purchase cost and this does
not show. Deciding it needs: what cost the counted units carry, or how a purchase treats stock with no cost.

### ~~11. How are the opening quantities entered?~~ — opened 2026-12-14, closed 2026-12-14

**Decided by the project owner: the stocktake of F8 comes to Phase 3** — see Decisions made. Original text kept:

Seen by the owner walking PR #30: there is nowhere to add stock. Intake (F5) and the stocktake (F8) are
Phase 4, but Phase 3 asks for a second pass of `opening_stock` for the quantities, and no screen records it: only
the demo seed does. Without it every product of the store starts at 0 and goes negative as it is sold. Selling
still works (BR-23), and the drawer is not affected, but "Por reponer" lists every product, so it says nothing.

**Proposed, not decided:** bring forward only the stocktake of F8 (type the counted quantity, record the
difference), before the trip to the store from 2026-12-27, and leave purchases in Phase 4.

### ~~10. Should the app offer to open the cash session right after the first setup?~~ — opened 2026-12-12, closed 2026-12-13

**Decided by the developer: no, only from the next sign-in on** — see Decisions made. Original text kept:

Seen driving the first-run wizard. After "Ya lo anoté" the administrator is signed in and lands on
Impresora, and BR-75's question ("Abrir caja") opens over it, with an empty catalog. Answering it starts
a session before there is anything to sell, and from then on the cutoff cannot change (BR-11). **For now it
stays**, as BR-75 is written: "Ahora no" closes it. The proposal is not to ask that one time, and to ask from
the next sign-in on.

### ~~5. Development now happens on Windows too — does ADR-0032 still hold as written?~~ — closed 2026-12-08

**Decided the same day: ADR-0035 supersedes ADR-0032** — see Decisions made. Original text kept:

ADR-0032 names macOS the development target and requires the app to run there **at all times**.
From 2026-12-08 work is happening on a Windows machine with no Mac at hand, so that rule cannot be
checked from where development actually is — the exact situation the ADR was written to prevent,
mirrored. Not decided here: whether macOS stays a required target (and how it gets verified — a
macOS CI job is the obvious candidate), or the ADR is superseded by one naming Windows as both.
Until then, nothing in the code has been made Windows-only, and the domain-contract-with-a-fake
rule for win32 code (ADR-0028) still applies unchanged.

---

## Debt taken on purpose

Thirty-four findings are open: D4 (partially closed this session), D6
(opened 2026-12-08 by the PR #1 review), D7 (opened 2026-12-09 by the PR #2 review, three of its
rows closed by the PR #5 slice and its review), D8 (opened 2026-12-09 by the PR #5 review), D12
(opened 2026-12-10 by the PR #6 review, half closed), D13 (opened 2026-12-10 while closing
D11, narrowed the same day by the sales screen), D15 (opened 2026-12-11 by the PR #11 re-audit,
a test name), D16 (opened 2026-12-12 by the PR #17 audit, the architecture check), D17 (opened the
same day by the PR #19 audit and the Boleta's QA, two of its three rows closed by the tab) and D20
(opened the same day by the tab's QA, two screen details), and nine opened since: D21 (2026-12-12, "Olvidé mi
PIN"), D23 (2026-12-13, by the PR #27 audit, the backup), D24 and D25 (2026-12-14), D27 (2026-12-14, by the
second PR #30 audit), D29 (2026-12-16, by merchandise intake, a public method), D30 (2026-12-16, by the PR #37
audit, a constructor for tests in `lib/`), D31 (2026-12-17, by the suppliers' QA, the keyboard after choosing a
supplier) and D32 (2026-12-17, by the PR #38 audit, the suppliers); and three more since 2026-12-17: D34 (the PR
#39 audit, the name of a test), D36 (the user manual, a label cut) and
D37 (the first-day try of the manual, five screen details). D35 was opened and closed that day, and D33 (the stock
exits' QA, a text in the singular) was closed that day on `phase-4/empties-to-supplier`. D38 (the PR #42
audit and what that pull request left, quick add and closing dialogs) was opened the same day, and D39 (the designs
of Phase 4's screens, deferred by the owner) and D40 (the sale's order of returnables linked at once) after the QA
of the empties handed. D41 to D43 (the PR #43 audit, left by the owner for after its merge) were opened on
2026-12-18, and D42 was closed the same day on `docs/user-manual-sales-and-cash`. D44 (the PR #44 audit, the
manual's screenshot rule and four gaps in its text) was opened and closed on 2026-12-18, on
`docs/user-manual-catalog-stock`, and D45 (screen details found writing that branch's chapters) was opened the same
day. D46 (the cold review and the audit of #45's fixes, left by the owner for the next branch) was opened on
2026-12-18 too, and pasted in on `fix/product-form-before-install`, where D47 (two ways out that do not ask before
dropping unsaved work) was opened the same day. D48 (the audit of PR #46, its three suggestions, how an ADR may be
amended and a factor moved between packagings) was opened on 2026-12-19, on that branch. D49 (the second audit of
PR #46, its four suggestions, left by the owner for after the merge) was opened the same day, on
`fix/before-store-install`, where it was closed with D47, and where D50 (quick add, bulk load and the cart: what is
still dropped without asking; the cart's row closed the same day) was opened, and D51 (the PR #47 audit, a fixture, and
the widget tests that run as Android) too. D52 (screen details found writing the manual's customers and tab chapters)
was opened the same day, on `docs/user-manual-customers-tab`, and D53 (the audit of PR #48, two gaps in the manual's tab
chapter) after its merge. D3, open since Phase 0,
was closed on 2026-12-16 by BR-127, on `phase-4/suppliers`. D18 and D19 were opened and closed on
2026-12-12, D22 on 2026-12-12 and 2026-12-13, D26 on 2026-12-14 and 2026-12-15, and D28 on 2026-12-15 and
2026-12-16. D4 gained a row on 2026-12-11 (the sales widgets,
PR #10 review). D9 and D11 were opened and closed on 2026-12-10,
by the forms and the outbox pull requests; D10 and D14 were closed on 2026-12-10 by the sales
screen. The count said five until 2026-12-10, then six, then nine, then eight, then nine again,
then seven, then eight, then nine, then ten, then eleven, then seventeen: counted again on 2026-12-16, after it
had stayed at eleven while D21 to D28 were opened, then sixteen with D28 closed, then seventeen with D29, then
sixteen with D3 closed and seventeen again with D30, both on 2026-12-16, then eighteen with D31,
then nineteen with D32, then twenty-three, counted again on 2026-12-17 after it had left out D33 to D37, then
twenty-four with D38, then twenty-three with D33 closed, then twenty-four with D39, then twenty-five with D40, then twenty-eight with D41 to D43, then twenty-seven with D42 closed, and still twenty-seven with D44 opened and
closed, then twenty-eight with D45, then twenty-nine with D46, then thirty with D47, then thirty-one with D48, then
thirty-two with D49, then thirty-one with D47 and D49 closed and D50 opened, then thirty-two with D51, then thirty-three with D52, then thirty-four with D53, then thirty-three with D53 closed on 2026-12-20. A finding tracked in an issue
still counts as open until the issue is closed. D1 and
D2 were retired/resolved in Phase 0, and D5 was opened and closed within this same session — see
Decisions made, item 8. All are kept in this file's history rather than deleted; see the incident
log for why that matters.

### D4 — Units built without a test of their own

Re-evaluated this session; two rows are unchanged, one is narrower than it was, one is closed.

| Unit | Closes in | Status |
|---|---|---|
| `core/database/database_location.dart` | Phase 3 | Unchanged — still needs the store's real PC. |
| `core/database/database_opener.dart` | Phase 3 | Unchanged, same reason. |
| `core/di/injection.dart` | Phase 1 (was) | **Still open.** The closing condition Phase 0 wrote was "more than one feature in it," not "more registrations in one feature" — `catalog` gained four new BLoCs and two use cases this session, but it is still the only feature. The condition has not been met; not closing it on a technicality. |
| Catalog widgets with no test of their own | not scheduled | **Wider than Phase 0 left it.** The five new pages/dialogs (`QuickAddPage`, `BulkLoadPage`, `CategoryManagementPage`, `ProductFormPage`, `PackagingDialog`) follow the same precedent Phase 0 set: their logic is in `bloc_test`-covered BLoCs, and individual widget tests would add files without adding coverage. Unlike Phase 0's read-only screen, though, **nobody has run these widgets on screen at all** — see "What is half-finished." **Narrowed 2026-12-08:** all five were driven by hand on Windows, and the walkthrough found that BLoC coverage alone had missed two real defects in the widgets themselves (W1, W3) — evidence against "widget tests would add files without adding coverage." `QuickAddForm` now has its own test; the other four still do not. **Narrowed again 2026-12-09:** `ProductFormPage` got `product_form_page_test.dart` (4 tests: the D6.1 confirmation dialog and the retry action). `BulkLoadPage`, `CategoryManagementPage` and `PackagingDialog` still have none. **Narrowed again 2026-12-09 (PR #3 review S10):** `QuickAddPage`, `BulkLoadPage` and `CategoryManagementPage` now render at 1366×768 in tests of their own, and every catalog widget the layouts added has its own file under `test/features/catalog/presentation/widgets/`. `PackagingDialog` is still exercised only through `product_form_page_test.dart`. **Narrowed again 2026-12-10 (PR #8 review, S13):** `PackagingDialog` has `packaging_dialog_test.dart` (the S1, S3 and S4 fixes). Still without a file of their own, found that day by listing `lib/` against `test/`: `InfoChip`, `CatalogDetailPane`, `CatalogNotice`, `CatalogSearchField` and `PackagingCard` in catalog; `CredentialPanel`, `PinDots`, `PinField`, `PinKey`, `RecoveryCodeText`, `PinEntryPanel`, `PinFormDialog`, `RecoveryCodePanel` and `UserPicker` in users. Whether their pages cover them was not checked. |
| Sales widgets with no test of their own | not scheduled | **Opened 2026-12-11** by the PR #10 review (suggestion 4), which counted 23; listing `lib/` against `test/` that day gives 22: `KeyCap`, `ReturnablePips`, `SaleChip`, `StockWarning`, `CartLineRow`, `DialogActions`, `KeyHint`, `LineKeyBar`, `ReturnableLine`, `SearchResultRow`, `ShortcutRow`, `SummaryRow`, `CartTable`, `CheckoutDialog`, `ExchangeDialog`, `KeyboardHelpDialog`, `QuantityDialog`, `SaleBanner`, `SaleSearchField`, `SaleSummary`, `SearchHints` and `SearchResults`. Each is exercised through `sale_page_test.dart` (27 tests, F1 to F3, the checkout and the layout at 1366×768), not on its own. The riskiest part, the checkout's arithmetic (quick amounts, change, what is missing in a mixed payment), moved the same day to `forms/checkout_amounts.dart`, which has its own test. `CheckoutDialog` (about 690 lines) and `ExchangeDialog` are the first to get a file of their own. |
| Users widgets with no test of their own | **Closed 2026-12-09** | Raised by the PR #5 review (S10, S11): `RecoverPinPage`, `UserMenu`, `NeedsAdministratorScreen`, `PinPad`, `UserRow`, `UserRole`, `User` and `UserInputRules` had no mirrored test. Each has one now, and the users page gained tests for the last active administrator and for BR-118. |

### D6 — PR #1 review suggestions not taken in that PR — opened 2026-12-08

The PR #1 review ("audit council", 2026-12-08) raised two blocking defects and a list of
suggestions. Both blockers and six suggestions were fixed in the PR — see Decisions made,
2026-12-08. These were **not**, each for a stated reason, and each with where it should close:

| # | Suggestion | Why not now | Closes in |
|---|---|---|---|
| D6.1 | INV-08 clause 1 is only checked from the linking side: un-flagging a product as returnable while links point at it is not blocked. | Needs a decision on what un-flagging should do to existing links (block, or cascade) — a business question, not a fix. | **Closed 2026-12-09** — cascade after confirmation, the shopkeeper's decision. See Decisions made, 2026-12-09. |
| D6.2 | `_reviveOrReject` can reactivate a product while the scanned packaging stays inactive, and returns the pre-revival snapshot. | Real, but only on undo-then-rescan of a product whose packaging was *also* deactivated separately; needs its own test matrix. | Phase 2 start |
| D6.3 | Outbox payloads for `setProductActive`, `setPackagingActive`, rename and reorder are `{"id":…}` only, and some write a row for ids matching nothing. | Nothing reads the outbox until Phase 6's `SyncService`; the payload shape is that phase's design. | Phase 6 |
| D6.4 | `watch().listen` in `CategoryManagementBloc`, `ProductFormBloc`, `QuickAddBloc` has no `onError`. | Two of the three states have no failure variant to land in; adding them is a design pass over all three. | Phase 2 start |
| D6.5 | `QuickAddUndoRequested` and `QuickAddSubmitted` can run concurrently. | The fix is a sequential event transformer, i.e. `bloc_concurrency` — a new dependency, worth deciding once for every BLoC. | Phase 2 start |
| D6.6 | Log line injection in `AppLogger._format` (`\n` not escaped). | Low impact while nothing user-typed is logged; the reviewer's own suggestion. | Phase 2 business log (ADR-0020 rule 5) |
| D6.7 | Route paths hard-coded in presentation; accent-folding map could move to `core/utils`. | Refactors with no defect behind them. | When a second feature routes, or folds text |
| D6.8 | No mirrored test for `catalog_outbox_serializer.dart`, `database_location.dart`, `log_location.dart`, `app_config.dart`, nor for four pages and four organisms. Pages and the dialog were already D4; **the serializer and the three core files were not recorded anywhere** until this row. | The serializer is the riskiest (it produces sync payloads) and should not wait for Phase 6. | Serializer: **closed 2026-12-10** with D11: `catalog_outbox_serializer_test.dart` checks that each payload carries every column of its table. The three core files: with D4, still open. |

### D7 — PR #2 review items that need the shopkeeper's decision — opened 2026-12-09

The PR #2 review raised two blockers and a list of suggestions. Both blockers and every suggestion
that was a fix were done in the PR. These were **not**, because each is a business or security
decision and not a defect (CLAUDE.md: stop and ask when a rule admits two reasonable
interpretations). They block the Phase 2 PIN work, not this PR.

| # | Item | Why not now | Closes in |
|---|---|---|---|
| D7.1 | BR-111 sets no limit on failed PIN attempts, and failed sign-ins are not logged. A 4-digit PIN with unlimited tries is guessable during quiet shifts. | A lockout policy (how many tries, how long, whether the administrator can lift it) is hers to choose. | **Closed 2026-12-09** — BR-117, her answer to PR #5 review question 1: five free tries, then a wait of 30 s that doubles up to 15 min, kept in the database (schema v4). Never a lock-out, so nobody has to lift it. Logging failed sign-ins is not done: it waits for the business log with D6.6. |
| D7.2 | BR-116 does not state the recovery code's length, nor who may enter it and how often. | Same: a rule about her own recovery path. | Phase 2 start |
| D7.3 | No slow hash is named for the PIN and the recovery code. A fast hash over 10,000 PINs is no protection. | Technical, but it fixes the dependency list (PBKDF2 or Argon2 in Dart); decide with the PIN design. | **Closed 2026-12-09** — the PR #5 slice hashes the PIN and the recovery code with salted PBKDF2 (`CredentialHasher`). Recorded here on 2026-12-09 by the PR #5 review; the row had been left open when the slice shipped. |
| D7.4 | ADR-0036 should say that the role cannot be protected against someone who can open the SQLite file, which ADR-0031 makes deliberately visible. | Partly said already ("access control, not security"); needs wording agreed with the lockout decision. | With D7.1 |
| D7.5 | Require the user to be picked before the PIN is typed, so PINs never have to be unique. Otherwise "PIN already taken" tells the assistant the administrator's PIN. | A sign-in flow decision. | **Closed 2026-12-09** — decided before the slice (Decisions made, "Phase 2 starts with users and PIN", item 2): she picks a name, then types the PIN, and PINs need not be unique. Recorded here by the PR #5 review. |
| D7.6 | The D6.1 cascade has no business rule of its own: it is recorded only as a note in INV-08, while every other answer in PR #2 got a BR. | The number and wording of a BR come from her answer; proposed text is pending her review. | Next session with her |

### D8 — The signed-in user is a snapshot — opened 2026-12-09

Raised by the PR #5 review (S4). `CurrentUser` holds the `User` read at sign-in. If the
administrator renames the user who is signed in, the chip in the app bar keeps the old name until
she signs out. Today only one thing can change a signed-in user: the administrator renaming
herself, which the users page does not offer yet, and a role cannot change at all. Deactivating
someone who is signed in is refused already (she cannot deactivate herself, BR-113).

**Why not now:** no screen can trigger it yet. **Closes:** when a user can be renamed or a role
changed, `CurrentUser` should follow `watchUsers()` for the signed-in id.

### ~~D9 — Seven forms still validate the old way~~ — opened 2026-12-10, closed 2026-12-10

**Closed 2026-12-10** on `forms/adr-0039-migration`: all seven forms below follow ADR-0039, and the
two separators moved to `AppStrings.detailSeparator`. See Decisions made, "The users and catalog
forms follow ADR-0039". The record as it was opened:

ADR-0039 is applied to the cash dialogs only. These still show one message, the first failure, at
the end of the form:

| Form | Feature |
|---|---|
| `QuickAddForm` (quick add and bulk load) | catalog |
| `ProductFormPage` / `_ProductFields` | catalog |
| `packaging_dialog.dart` | catalog |
| `category_create_field.dart` | catalog |
| `create_admin_form.dart` | users |
| `pin_form_dialog.dart` | users |
| PIN recovery (`recover_pin_page.dart` and its form) | users |

**Why not now:** the developer chose on 2026-12-10 to keep them out of the cash pull request, so its
review stays about cash. **Closes:** in its own pull request, right after the cash session merges
and before the sales screen. The forms whose fields are checked in the BLoC (quick add, the first
administrator) need validators in the widget too (ADR-0039, accepted costs).

**Added 2026-12-10 by the PR #6 review (S7):** the same pull request moves the catalog's
`CatalogStrings.detailSeparator` and the literal `' · '` in `user_row.dart` to
`AppStrings.detailSeparator`, which the cash rows already use.

### ~~D10 — No index on `cash_movements.cash_session_id`~~ — opened 2026-12-10, closed 2026-12-10

**Closed 2026-12-10** on `phase-2/sale-screen`, as written below: schema v5 adds
`idx_cash_movement_session` through `/drift-migration`, with its migration tests, in the same pull
request whose sales start writing one `sale` movement per cash sale. See Decisions made, "The sales
screen". The record as it was opened:

Raised by the PR #6 review (S3). The movement list and the expected-amount `SUM` filter
`cash_movements` by session, and both run on every write, once for the chip's BLoC and once for the
cash screen's. Without an index each is a full scan.

**Why not now:** today the table holds a few hand-entered movements a day, and the index is a schema
change (v5) that goes through `/drift-migration`. **Closes:** with the sales screen (F1), which
writes one `sale` movement per cash sale and is when the scan starts to cost.

### ~~D11 — The outbox write and the clock are copied in three datasources~~ — opened 2026-12-10, closed 2026-12-10

**Closed 2026-12-10** on `refactor/shared-outbox-write`, **not as written below**: the developer
chose on 2026-12-10 a separate `OutboxWriter` service (`core/database/outbox_writer.dart`)
instead of `BaseLocalDataSource`, because ADR-0009 keeps that class to error mapping and
transactions. The three datasources inject `OutboxWriter` and `Clock`, and every timestamp they
write comes from the clock. See Decisions made, "One outbox writer, beside the base class". What
it left uncovered is D13. The record as it was opened:

Raised by the PR #6 review (S8). `_writeOutbox` exists in the cash, catalog and users datasources,
and the copies already differ in signature; `_now()` is in users and catalog, while cash now reads
the injected `Clock` (`core/utils/clock.dart`, added for BR-76).

**Why not now:** the fix moves them to `BaseLocalDataSource` and touches catalog and users, which
belongs in a refactor pull request of its own, not in the cash review. **Closes:** before the sales
datasource is written, so it starts from the shared version instead of a fourth copy.

### D12 — Two minor gaps from the PR #6 review — opened 2026-12-10

- ~~**No length limit on free text.** `reason` and `notes` (cash), like every text field in the app,
  have no `maxLength`. Project-wide, not new in cash. **Closes:** with D9, which touches every form.~~
  **Closed 2026-12-10** with D9: BR-119 sets names to 60, reasons and notes to 200, barcodes to 32,
  with a counter from 80% of the limit (`TextLimits`). The limits were the developer's choice. See
  Decisions made, "The users and catalog forms follow ADR-0039". The item below stays open.
- **INV-15's index ignores `deleted_at`.** `idx_cash_session_open` is on `status = 'open'` alone. A
  soft-deleted open session would still block the next one. Nothing soft-deletes a session today,
  and none is planned. **Closes:** if a session can ever be deleted, the index gains
  `AND deleted_at IS NULL` through `/drift-migration`.

### D13 — Five places still read `DateTime.now()` for a stored time — opened 2026-12-10, narrowed 2026-12-10

**Narrowed 2026-12-10** on `phase-2/sale-screen`: `InventoryLocalDataSource` now takes `Clock` and
stamps its movements with it, with a test that pins the clock (the first bullet below is closed).
The other three places are **still open**: `CreateCategoryUseCase`, `QuickAddProductUseCase` and
`packaging_dialog.dart` are catalog code, and changing their constructors belongs in a catalog pull
request, not in the sales review. No rule depends on their time yet. **Closes:** when a rule
depends on one of those times, or in the next pull request that touches the catalog's write path.
The record as it was opened:

Found while closing D11, which covered only the three datasources it named. These still read the
wall clock directly instead of `Clock`:

- `InventoryLocalDataSource` (`core/datasources/`), twice;
- `CreateCategoryUseCase` and `QuickAddProductUseCase`, for the new row's timestamps;
- `packaging_dialog.dart`, for a new packaging's timestamps.

(`DemoSeed`, `FactoryReset`, the backup's file name, the logger and `AppDatabase.onCreate`, which
stamps the regulatory parameters, read it too, but no rule or test depends on their time.
`AppDatabase.onCreate` was missing from this list until the PR #9 review, S7.)

**Why not now:** no rule depends on the time these write, so no test is wrong because of it, and
two of them are in `domain/`, where injecting `Clock` changes the use cases' constructors and their
tests. **Closes:** when a rule depends on one of these times, or when the sales slice touches
`InventoryLocalDataSource` (stock movements), whichever comes first.

### ~~D14 — Stock movements write no outbox row~~ — opened 2026-12-10, closed 2026-12-10

**Closed 2026-12-10** on `phase-2/sale-screen`, as written below: `InventoryLocalDataSource`
injects `OutboxWriter` and writes one `stock_movements` outbox row, with every column, in the same
transaction as the movement. Two tests: one row per movement, and none when the movement is
rejected. `current_stock` still writes none (ADR-0029 rule 3). It stays in `core/datasources/`
because the demo seed and the sales datasource both use it. The record as it was opened:

Raised by the PR #9 review, outside its diff. `InventoryLocalDataSource.recordMovement` inserts into
`stock_movements` and writes no `sync_outbox` row, although ADR-0029 rule 3 says movements are what
syncs. Today only `DemoSeed` calls it, so no real movement is missing from the outbox yet.

**Why not now:** nothing but the demo seed writes a movement, and the payload of a movement is the
sales slice's design. **Closes:** when the sales slice makes `InventoryLocalDataSource` record real
movements. It then injects `OutboxWriter` (ADR-0029 rule 5), in the same change that closes D13.

### D15 — INV-13's named test does not exist by that name — opened 2026-12-11

The PR #11 re-audit (`50c7529`, approved) left one nit. `04-invariants.md` names
`INV-13: rejects voiding without a reason` as INV-13's mandatory test, and no test has that exact
name. The invariant is covered by `INV-13: a blank reason is refused, whatever the caller checked`
(`sales_local_data_source_test.dart`) and `INV-13: a void without a reason is refused`
(`void_sale_usecase_test.dart`). The developer chose to note it and approve the pull request as it
is. **Closes:** rename one of those tests to the documented name, or update the **Test:** line in
`04-invariants.md`.

This entry was lost for part of 2026-12-11; see the incident log.

### D16 — PR #17 audit suggestions not taken in that PR — opened 2026-12-12

The PR #17 audit (`17a1935`, 2026-12-12) found nothing that blocks and left five suggestions. The
developer chose to note them and approve the pull request as it is. The first four are about
`tool/src/architecture_checker.dart`, which that pull request adds. Each of the four was reproduced
on 2026-12-12 by running the checker on a sample.

| # | Suggestion | Closes with |
|---|---|---|
| D16.1 | **Dot shorthands are not checked.** `EdgeInsets a = .all(8)` and `const Color a = const .new(0xFFB23A5E)` report nothing; `EdgeInsets.all(8)` and `Color(0xFFB23A5E)` do (ADR-0010). | The checker handles the dot-shorthand nodes, with a test. It resolves no types, so rejecting a number in `.all`, `.only`, `.symmetric` and `.fromLTRB` is the practical form for sizes. |
| D16.2 | **`domain/` may import the data code in `core/`.** `core/database/`, `core/datasources/` and `package:sqlite3` report nothing, although prohibition 1 bars `domain/` from data code. | Those three are added to `_notForDomain`, with a test. |
| D16.3 | **A doc comment can fail the build.** `/// Never use [Colors.red] here.` is reported as a colour literal, against the checker's own promise that a comment never raises a false alarm. A `//` comment is not affected. | The checker skips the references inside a comment, with a test. |
| D16.4 | **Calls that use only tokens are reported.** `Color.lerp(AppColors.a, AppColors.b, t)` is reported as a colour literal, `TextStyle.lerp(...)` as a `TextStyle`, and `EdgeInsets.lerp(a, b, 0.5)` as a size. ADR-0019 expects an explicit, auditable exception route, and the checker has none. | Those calls are let through, with a test, or the exception route exists. |
| D16.5 | **The description of PR #17 does not say that `REVIEW.md` changes.** Reviews no longer report what `tool/check_architecture.dart` fails on, so the red Windows check is what stops it, and ADR-0040 says that check cannot be made required. The `audit-pr` review still treats a failing CI as blocking. | **Closed 2026-12-12**: the description of PR #17 says it now. See Decisions made, 2026-12-12. |

**Why not now:** nothing under `lib/` falls into the first four today, so no violation is hidden and
no build fails. **Closes:** D16.1 to D16.4 in the next pull request that touches the checker, or as
soon as one of them hides a violation or fails a build. D16.1 and D16.2 come first: they let
violations through in silence.

### D17 — A test that makes a tab sale by hand, and two screen details — opened 2026-12-12

The last PR #19 audit (`271f156`, 2026-12-12) found nothing that blocks and named four older
fixtures the store cannot record. Three are fixed. The rest is here:

| # | What | Closes with |
|---|---|---|
| ~~D17.1~~ | ~~**A tab sale made by hand** (`sales_local_data_source_test.dart`, "a sale with a tab part is refused…"): a cash sale is turned into a tab with an `UPDATE`, which leaves a tab with no customer (INV-23) and its cash still in the drawer.~~ | **Closed 2026-12-12** on `phase-2/tab`: the tests record real tab sales, and voiding one is no longer refused. |
| ~~D17.2~~ | ~~**"Venta N° 2 anulada." is still in Ventas** after going to another tab and back.~~ | **Closed 2026-12-12** on `phase-2/tab`: the message goes away when the tab is left, in Ventas, Clientes and Caja. |
| D17.3 | **"Recibido" keeps its blue border at checkout** while the cursor is in the Boleta's fields, so two fields look focused. | The border follows the focus. |

D17.2 and D17.3 were seen in the running app on 2026-12-12. **Why not now:** neither hides or
changes anything recorded. This said "and the tab reworks both screens"; the tab was written the same
day without closing them, and D17.2 then happened in Clientes too, until it was closed. D17.3 is still
open.

### ~~D18 — Left out of PR #21 when it was merged~~ — opened 2026-12-12, closed 2026-12-12

**Closed 2026-12-12** on `phase-2/tab`, before the tab's pull request: the button is off while an
amount cannot be read; Caja and Clientes give the same example as the other forms; and the Boleta's
fields use the theme's three lines, measured with the app's own font at checkout, in Ventas and at the
close, where "Serie" was cut too. The record as it was opened:

The last PR #21 audit (`3b46c2e`, 2026-12-12) found nothing that blocks and gave two suggestions
(D18.1, D18.2). D18.3 was seen in the running app while answering an earlier audit of the same PR.

| # | What | Closes with |
|---|---|---|
| D18.1 | **"Poner lo que falta" works with an amount that cannot be read** (`checkout_dialog.dart`): the mixed panel shows "—", but the button stays on and counts that amount as zero. With the cursor in the refused field, it overwrites what was typed. No wrong sale can be recorded. | The button is off while any part cannot be read, with a test. |
| D18.2 | **Two amount messages do not show the thousands** (`cash_strings.dart`, `customers_strings.dart`): they say "por ejemplo 50 o 12.50", while the checkout, price and surcharge messages show `1,526.50` (BR-120). | The same example as the others. |
| D18.3 | **The Boleta's "Serie" message is cut at checkout** ("De 1 a 4 letras o nú…"), and ADR-0039 says a message is never cut. `boleta_fields.dart` limits its errors to two lines; the theme allows three. | The message fits, with a test at the store's screen size. |

**Why not now:** none records anything wrong, and another push to PR #21 needed another audit.

### ~~D19 — At checkout, a click on an empty part leaves the keyboard dead~~ — opened 2026-12-12, closed 2026-12-12

**Closed 2026-12-12** on `phase-2/tab`, before its pull request: the dialogs that take Enter (checkout,
quantity, returnables brought back, voiding a sale, and the customers ones) use `DialogShortcuts`, which
keeps the focus inside them after such a click. With a test of the widget and one of checkout. The record
as it was opened:

Seen in the running app while closing D18. With the cursor in an amount, a click on an empty part of
the dialog, or on a button that is off, takes the focus out of it: Enter and the F keys do nothing until
a field or a method is clicked. It is older than the tab: `CallbackShortcuts` in `checkout_dialog.dart`
only hears keys while the focus is inside it. **Closes with:** the dialog keeps the focus after such a
click, with a test; check the other dialogs that take Enter. **Why not now:** it is outside what was
agreed for D18, and nothing is recorded wrong: "Confirmar cobro" still works with the mouse.

### D20 — Two screen details seen in the tab's second QA run — opened 2026-12-12

| # | What | Closes with |
|---|---|---|
| D20.1 | **The last sale of a closed session is still in Venta** ("Venta N° 6 registrada", with its change) after closing that session and opening another (`sale_bloc.dart`). | It goes away when its session closes, with a test. |
| D20.2 | **Impresora shows "Catálogo" as the open tab**, wherever it was opened from: its route is under the catalog's (`app_router.dart`). The other screens of the user's menu should be looked at too. **Seen 2026-12-12 in "Datos de la tienda" as well**, which follows the same pattern. | A decision on which tab they belong to, or none, and a test. |

**Why not now:** neither hides or changes anything recorded, and D20.2 is older than the tab.

### D21 — "Olvidé mi PIN" can lose the new recovery code — opened 2026-12-12

**Tracked in [#54](https://github.com/rrondan/licoreria_system/issues/54) since 2026-12-19.**

Recovering a PIN saves the new PIN and the new recovery code **before** showing the code
(`recover_admin_pin_usecase.dart`). If the app closes on that screen, nobody has the code, and the old one no
longer works. The PIN does work, so she can still sign in. The first-run wizard had the same defect and no
longer does: it saves on "Ya lo anoté" (BR-116).

**Why not now:** it is another flow, outside what was approved for the wizard. **Closes with:** the same
order as the wizard, and a test that closes the app with the code on screen.

### ~~D22 — Listing the printers failed once, with no trace of why~~ — opened 2026-12-12, closed 2026-12-13

**Closed the day after:** it happened again, and the cause was found. Listing takes two calls; the first one
fails on purpose, with "buffer too small" and the size needed. With the app busy, the code of that error was
read as 0, and the list was given up (304 of 2,684 calls with other isolates working; none with the app
idle). It happened where the setup ends, because the app is busy then. `WindowsPrinterDataSource` now goes by
the size and not by the code, and a test lists the printers with the app busy. What was **not** done: the
Win32 error of a failed listing is still not written to the log. Original text kept:

Driving the wizard, Impresora said once "Windows no pudo listar las impresoras." It did not happen again: 400
calls in a row outside the app and nine more visits to the screen were fine. The cause is **not known**. One
candidate, not proved: `WindowsPrinterDataSource._list` expects "buffer too small" from the first call, and
reads that error with `GetLastError`, which something else in the process can overwrite. "Actualizar" lists
them again.

**Closes with:** writing the Win32 error to the log, which today is dropped, so that the next time says what
it was; and relying on the size Windows returns instead of on the error. Look at it before the trip of
2026-12-27: that screen is the first one she sees after the setup.

### D23 — What the audit of PR #27 suggested for the backup and was left — opened 2026-12-13

**D23.1, D23.2 and D23.5 closed the same day**, on `phase-3/backup-audit-follow-up`; see Decisions made. **D23.7
and D23.8 closed 2026-12-15**, on `phase-3/backup-second-audit-follow-up`; see Decisions made. D23.3, D23.4, D23.6,
D23.9 and D23.10 stay open. The five of the audit of PR #27 held. None blocked, and the copy on the PC was made in
all of them. D23.11, added 2026-12-16 by the audit of PR #35, is open too.

| # | What | Closes with |
|---|---|---|
| ~~D23.1~~, closed 2026-12-13 | **The copies can stop with nothing on the dark bar**: when whether one is due cannot be read, only the log says so (`automatic_backup.dart`). The first one to do. | The failure on the status, and a test. |
| ~~D23.2~~, closed 2026-12-13 | A copy that fails to reach the stick is not tried again until the next copy that is due. The bar does say it. | A decision: BR-123 says that a copy that failed is tried again, and BR-124 does not say it of the stick. |
| D23.3 | A full stick does not free space by itself: the old copies are deleted only after the new one is in place. The screen says to free space. | A decision: deleting first leaves one copy less if the new one fails. |
| D23.4 | Anyone can make the `LicoreriaSystem\backups` folder on a stick of their own and receive the data. | A note in ADR-0041, or another way to recognize the stick. |
| D23.6, added 2026-12-14 by the audit of PR #28 | With two known sticks connected, if the first fails and the second works, the failure is removed: the notice goes away, and the first is not tried again until the next copy that is due (`automatic_backup.dart`). One stick did receive the copy. | Keeping the failure when any stick of the same pass failed, and a test with two sticks. |
| ~~D23.7~~, added 2026-12-14 by the second audit of PR #28, closed 2026-12-15 | While the copy on the PC is failing, or whether one is due cannot be read, the copy a stick is missing is not tried again (`automatic_backup.dart`, the two early returns of `_copyIfDue`). It takes two failures at once, and the bar says the one on the PC. The first one to do, with D23.8. | `_retryUsb()` on both exits, and a test of each. |
| ~~D23.8~~, added 2026-12-14 by the second audit of PR #28, closed 2026-12-15 | After a check that could not read whether a copy is due, a "Copiar ahora" that works leaves the notice on the bar until the next check, an hour at most (`backup_repository_impl.dart`, `makeCopy`). | Clearing `_scheduleFailure` when a copy works, and a test. |
| D23.9, added 2026-12-14 by the second audit of PR #28 | When the settings of the stick cannot be read for the status, the screen says so and the log has no reason. The folder and the cutoff are logged by the hourly check. | A log line where `watchStatus` throws the error again. |
| D23.10, added 2026-12-14 by the second audit of PR #28 | An hourly retry that falls inside a "Copiar a USB" queues a second copy behind it. If she takes the stick out right after "Copiado", a failure shows until the next retry with the stick connected. | Asking `usbFailure()` after the running copy, and a test. |
| D23.11, added 2026-12-16 by the audit of PR #35, widened the same day by its second audit | D23.7 does not cover a failure to read the cutoff, nor one to list the folder of copies: the retry to the stick does both too, so nothing reaches the stick, and the reason kept for the stick ("stick full", say) is replaced by the new one (`backup_repository_impl.dart`, `copyToUsb` calls `_today()`; `backup_files_data_source.dart`, `_copyNewest` lists the folder). The bar does say a failure. It takes the database or the folder itself to fail. | A retry that does not need the cutoff, without naming the copies by calendar date (ADR-0030); with a folder that cannot be listed there is nothing to send, so keeping the stick's own reason; and a test of each. |
| ~~D23.5~~, closed 2026-12-13 | A database error while reading the cutoff, the last close or the users shows the general message, not SQLite's (`backup_local_data_source.dart`). | `guard` on the three reads, and a test. |

**Why not now:** the audit has to be repeated after any change, and these do not lose a copy without saying so,
except the first, which needs the database itself to fail.

### D24 — The print queue can keep saying that it cannot be read — opened 2026-12-14

Seen while fixing B1 of PR #28, and older than it. `distinct` drops a good read that equals the one before a
failed one, so `PrintQueueState.failed` stays until the queue changes, with the next ticket for example. Found by
reading the code, not seen in the app. The other screens show their failed read as a message, and were not
checked one by one.

**Closes with:** comparing the failures too, in `BaseRepository.distinctList`, as `BackupRepositoryImpl.watchStatus`
does; and a test: good read, failed read, the same good read.

### D25 — Reactivating by barcode discards what was typed — opened 2026-12-14

**Tracked in [#57](https://github.com/rrondan/licoreria_system/issues/57) since 2026-12-19.**

Typing the barcode of an inactive product in "Nuevo producto" says the code is not in the catalog, asks for a name
and a price, and then reactivates the product with its old data: what was typed is discarded
(`QuickAddProductUseCase._reviveOrReject`). Older than the "Por revisar" view. The message and the form were seen
in its QA run. **Seen on screen with different data on 2026-12-18**, while writing the manual's catalog chapter, in
"Carga masiva": "Prueba Deshacer" at S/ 1.00 was saved and undone with "Deshacer último", which deactivates it; its
code typed again with "Prueba Bien" at S/ 2.00 brought back "Prueba Deshacer" at S/ 1.00. The manual says so.
*Until 2026-12-18 this read "the discarding was read in the code, not tried with different data."*

**Closes with:** a decision on whether the form should show the existing product before reactivating it, or apply
what was typed.

### ~~D26 — What the second audit of PR #31 suggested and was left~~ — opened 2026-12-14, closed 2026-12-15

**Closed 2026-12-15** on `phase-3/installer-second-audit-follow-up`, the four of them; see Decisions made. The
record as it was opened:

It found nothing blocking, and the four hold. **To take in Phase 3**, decided by the developer on 2026-12-14. They
were read in the code: none was seen failing.

| # | What | Closes with |
|---|---|---|
| D26.1 | **The installer's test accepts an app that fails to start**: `Start-App` only looks for a window, and since PR #31 a failed start has one (`installer/test.ps1`). | Checking that `logs\app.log` has no `Uncaught error`, outside the comparison of the data. |
| D26.2 | Opening the app again can still open nothing when the one closing takes more than 500 ms to end after its window was seen: the limit is not raised again when that window goes away (`windows/runner/main.cpp`, `IsOnlyInstance`). How long a close takes was not measured. | Going back to the 10 s limit once the window is gone, and reopening right after closing, many times. |
| D26.3 | No test takes a newer database to the message she reads. The only failed start tested is a damaged file (`test/main_test.dart`). | A case with a `user_version` above the code's that expects a `NewerDatabaseException` in the window. |
| D26.4 | A comment of the backup's test says that drift refuses to downgrade, and it does not. The same file holds a raw NUL byte, so Git takes it as binary and shows no diff (`test/core/database/database_backup_test.dart`). | Correcting the comment, and writing the byte as `\x00`. |

### D27 — What the second audit of PR #30 suggested and was left — opened 2026-12-14

It found nothing blocking, and the four hold. None was seen failing.

| # | What | Closes with |
|---|---|---|
| D27.1 | After a failed operation, saving the selected product out of "Por revisar" does not move the selection, so "Todas" jumps back to it (`CatalogBloc._onCatalogUpdated`, the loading and failure branch). | Following the pane in that branch too, and a test that starts from a failure. |
| D27.2 | The router test's fake save puts the default packaging back, so three products end up sharing one (`test/core/navigation/app_router_test.dart`). | Passing the product's own packagings. |
| D27.3 | Other fixtures share the default packaging between products (`catalog_bloc_test.dart`, `catalog_filter_bar_test.dart`). It hides no bug today. | One packaging for each product. |
| D27.4 | The note of ADR-0038 does not say that, when the view is left empty, the saved product stays selected. | One sentence in that note. |

### ~~D28 — What the audit of PR #32 suggested and was left~~ — opened 2026-12-15, closed 2026-12-16

**Closed 2026-12-16** on `phase-3/stocktake-audit-follow-up`, the three of them; see Decisions made. The record as
it was opened:

It found nothing blocking, and the three hold. **To take in Phase 3**, decided by the developer on 2026-12-15. They
were read in the code: no screen reaches any of them today.

| # | What | Closes with |
|---|---|---|
| D28.1 | "Only active products are counted" is kept only by hiding the "Contar" button: neither `RecordStocktakeUseCase` nor `CatalogLocalDataSource.recordStocktake` refuses an inactive product. | Checking `isActive` inside the transaction, answering `AppError.business`, with a test. |
| D28.2 | After a count is saved, `CatalogBloc._onStocktakeSubmitted` finds the product's name with `singleWhere` over the loaded list. If it is not there, it throws, and the dialog never gets its answer. | Taking the name from the event, or a lookup that cannot throw. |
| D28.3 | `recordStocktake` reads the product with `getSingle()` and no `deletedAt` filter, so a deleted product could be counted. An unknown id throws inside the transaction; `guard` turns it into an unexpected `AppError`, with no message of its own. | Filtering `deletedAt`, and a refusal with its own message, with a test. |

### D29 — `BaseLocalDataSource.mapSqliteException` is public and used only in its own file — opened 2026-12-16

`/review-architecture` reports it as a blocker under "public declaration with no call site": the method is a
public static (`lib/core/datasources/base_local_data_source.dart:121`), and its only callers are `guard` in the
same file (lines 60 and 67) and its own test (`test/core/datasources/base_local_data_source_test.dart:34`). It has
been public, and called only from its own file, since Phase 0 (`b2ebd10`); the backup (`40e2e4d`) added its second
call there. It loses no data and shows no wrong text: the mapping is right and tested, only wider than it needs
to be.

It predates `phase-4/merchandise-intake` and is not changed there, decided by the owner on 2026-12-16 in the spec of
merchandise intake: the change belongs to the data layer, not to the purchase, and is the one blocker that
branch's check accepts.

**Closes with:** making it private or library-private, and testing the mapping through `guard`, in a change of its
own.

### D30 — `AdministratorAuthorization.forTesting` is public in `lib/` — opened 2026-12-16

Suggestion 1 of the audit of PR #37. The factory that builds an authorization without a PIN, for tests, lives in
`lib/core/auth/administrator_pin.dart` (line 39), marked `@visibleForTesting`. Only the core PIN check is meant to
create an authorization (BR-115), and nothing in `lib/` calls this factory today: the annotation is what keeps it
out, and it is a lint, not a wall. Its callers are tests: `app_router_test.dart`, `record_purchase_usecase_test.dart`,
`purchase_bloc_test.dart` and `purchase_page_test.dart`.

It is not changed on `phase-4/suppliers`, which does not touch that file; decided by the owner on 2026-12-16 in the
spec of the suppliers. It builds the value through the private `_granted`, so moving it needs another way to
build one from `test/`.

**Closes with:** moving it to `test/support`, with the next change to `lib/core/auth/administrator_pin.dart`.

### D31 — Choosing a supplier leaves the keyboard on the picker — opened 2026-12-17

**Tracked in [#59](https://github.com/rrondan/licoreria_system/issues/59) since 2026-12-19.**

The QA run of the suppliers on 2026-12-17 noticed it; no case asks about it. After a supplier is chosen on a
purchase, the keyboard stays on the "Proveedor" picker
(`lib/features/purchases/presentation/widgets/organisms/supplier_picker.dart:97`), not in the search field. A
product scanned next would be lost: the digits go to no field, and the Enter that ends a scan opens the picker
again. Checked with the keys of the QA driver, not with a scanner. After "Descartar compra" the keyboard does not go
back to the search either, and after "Nuevo proveedor" saves one the search shows no cursor. It loses no data: she
clicks on the search field and scans again.

It is what the spec of the suppliers asks for, in its notes ("choosing a supplier does not move the keyboard to the
search"), so it is not a defect of the build. Choosing a packaging on a line does move the keyboard on, to
"Empaques", since the QA of merchandise intake.

**Since 2026-12-19 the search keeps the focus when something else is clicked** (`fix/before-store-install`, see Decisions
made), so after "Nuevo proveedor" the keyboard is back in it, if it was there before. Choosing a supplier still leaves
it on the picker. One more case is open, seen in the app that day: with the cursor in a field of a line, "Cambiar
usuario" and "Volver" leave the keyboard nowhere, and a product scanned next is lost. The search is not the only answer
there: she may have been writing that line.

**The catalog has the same gap**, noticed by the QA of the stock exits the same day. After "Registrar salida" or "Contar",
opened with a click, closes, the keyboard does not go back to the search field: an Enter did nothing there, so a product
scanned next would be lost. No rule and no spec says where it should go. Checked with the keys of the QA driver too.

**"Volver" in the catalog has it too** (audit of `294bec5`, PR #47, suggestion 1). With a cart waiting, "Cambiar usuario"
and "Volver" clicked from "Catálogo" leave its search without the focus, and a product scanned next is lost.
`CatalogSearchField` has no `onTapOutside`, which Venta and Compras got on 2026-12-19. Read in the code, not tried.
Adding it would also give the keyboard back to the search after the two dialogs, if it was there before.

**Closes with:** the owner's decision with the barcode scanner in hand, when it arrives on 2026-12-27: either the
keyboard goes to the search field after choosing a supplier, with the spec amended, or it stays as it is. The same
decision covers the catalog's two dialogs and its "Volver".

### D32 — What the audit of PR #38 suggested and was left — opened 2026-12-17

It found nothing blocking, and its seven suggestions hold. Suggestions 1, 3 and 7 were taken with the stock exits;
see Decisions made, 2026-12-17. The other four are here, in the audit's order. They were read in the code: none was
seen failing, and the owner left them for after the merge.

| # | What | Closes with |
|---|---|---|
| D32.1 | **The refusal stays after choosing another supplier.** When a purchase is refused with "Ese proveedor ya no está. Elige otro o «Sin proveedor».", choosing another one leaves the red text beside a valid choice until she edits a line, searches or records again (`purchase_bloc.dart`, `_onSupplierChosen`). It cannot happen today: nothing in the app deletes a supplier. | Clearing `message` there, also when the list had already cleared the choice, and a bloc test of what follows the refusal. |
| D32.2 | **The supplier's outbox payload does not carry `deletedAt`** (`purchases_outbox_serializer.dart`, `supplier`), though the class promises every column and the other two payloads of the file have it. It follows `docs/specs/suppliers.md`, which lists seven fields, and loses nothing today. Once a supplier can be deleted, its payload would not say so. | Adding it before anything deletes a supplier, with that requirement of the spec amended and the payload's tests. |
| D32.3 | **The supplier dialog closes as if it had saved when a read fails during the save.** The bloc leaves `SuppliersReady`, the page answers `null` (`suppliers_page.dart`, `_send`), and a refusal that arrives later is dropped (`suppliers_bloc.dart`, `_onSupplierSubmitted`). "Nuevo proveedor" on the purchase has the same gap when the catalog fails to read (`purchase_page.dart`, `_sendSupplier`). It needs a local read to fail in that short moment. | Keeping the screen when a read fails, as the cash and customers blocs do, and a test of each. |
| D32.4 | **Test data that cannot exist.** `suppliers_bloc_test.dart` saves "Bebidas Ándinas" with the RUC that another supplier of the same list has, which INV-26 refuses. `suppliers_local_data_source_test.dart` inserts a purchase with no lines and a total of 0, which the app does not record. Neither hides a bug that was found. | A RUC of its own, and a purchase with a line and its total. |

### ~~D33 — Discarding a purchase of one line says "Se pierden sus 1 líneas."~~ — opened 2026-12-17, closed 2026-12-17

**Closed 2026-12-17** on `phase-4/empties-to-supplier`, the next change to Compras, as the record asked: a purchase
of one line asks "¿Descartar esta compra? Se pierde su línea."; see Decisions made. The record as it was opened:

The QA run of the stock exits noticed it; the question was the same in merchandise intake. `docs/specs/merchandise-intake.md`
approved one text with `{n}`, so it is not a defect of the build
(`lib/features/purchases/constants/purchases_strings.dart:195`). It only reads wrong in Spanish.

**Closes with:** a singular text, with the spec's table and C10 of `docs/qa/merchandise-intake.md` amended, in the next
change to Compras.

### D34 — Suggestions of the PR #39 audit not taken in that pull request — opened 2026-12-17, two closed the same day

The audit of the stock exits found nothing blocking. The owner left the pull request as it was, because a new commit
would have needed another CI run and another audit, and the app is not installed at the store yet.

| # | Suggestion | Closes with |
|---|---|---|
| ~~D34.1~~ | **Closed 2026-12-17**, see Decisions made. **The stock exit dialog can get stuck.** "Tipo de salida" stays enabled while the exit saves (`stock_exit_dialog.dart:202`). If its list is open when the save answers, the list closes instead of the dialog. **To fix before the app is installed at the store.** | `onChanged: _isSaving ? null : _typeChosen`, and the open list, by mouse and by keyboard, in the test "should not close nor save again while it saves". |
| ~~D34.2~~ | **Closed 2026-12-17**, see Decisions made. **The count at the top of "Debt taken on purpose" is behind.** It says nineteen and leaves out D33; with D34 to D37 it leaves out five. | Counting again, and naming D33 to D37 there. |
| D34.3 | **`docs/domain/04-invariants.md:475` names a test that says "all 23 invariants".** The test says 26. | The test's name as it is. |

### ~~D35 — Closing the window loses a half-written purchase without asking~~ — opened 2026-12-17, closed 2026-12-17

**Closed 2026-12-17**: the owner decided that it asks first; see Decisions made. The record as it was opened:

Found while checking the user manual in the app. The purchase lives only in its bloc, so closing the program drops it,
its lines included, with no question. `docs/specs/merchandise-intake.md` says that "Cambiar usuario" discards it
without asking and says nothing of closing the window, so it is not a defect of the build. The manual warns about it.

**Closes with:** the owner deciding whether the program asks before closing, keeps the purchase, or stays as it is,
and the spec saying so.

### D36 — The "Nombre" label is cut in "Editar presentación" at 1366×768 — opened 2026-12-17

Found while taking the manual's screenshots. The dialog's content scrolls at that size, and the scroll view cuts the
upper half of the first field's label, which floats over its border
(`lib/features/catalog/presentation/widgets/organisms/packaging_dialog.dart:181`). 1366×768 is the size the
screens are laid out for (ADR-0038). It shows in `docs/manual/images/editar-presentacion.png`.

**Closes with:** room above the first field inside the scroll view, a widget test at 1366×768, the other dialogs that
scroll checked for the same, and the manual's screenshot taken again.

### D37 — What the first-day try of the user manual noticed in the app — opened 2026-12-17, one closed the same day

An agent with only the manual and the demo app did four tasks of a first day (`docs/qa/user-manual.md`). None of these
stopped it, and none goes against a spec: they are screen details that made it doubt.

| # | What happens |
|---|---|
| D37.1 | **The refusal outlives its cause.** After creating the missing product in Catálogo, Compras still shows "El código … no está en el catálogo…" in red, until the code is searched again. |
| D37.2 | **The black notice at the bottom covers buttons for a few seconds**: "Descartar compra" and "Registrar compra" in Compras, "Editar" and "Desactivar" in Catálogo. |
| ~~D37.3~~ | **Closed 2026-12-17**, see Decisions made. **A product just created is not the one selected.** Catálogo goes back with the first of the list in the detail pane, so "Editar" would open another product. |
| D37.4 | **"Precio" is offered for a "Solo compra" packaging**, with nothing saying that it can stay empty. |
| D37.5 | **The summary of a purchase does not show its document**, so the type and number cannot be checked after recording. |
| D37.6 | **"Nuevo producto" opens a screen titled "Alta rápida".** |

**Closes with:** the owner deciding which ones to take, with the next change to each screen.

### D38 — What the audit of PR #42 suggested, and what that pull request left — opened 2026-12-17

The audit of PR #42 (quick add and the dialogs that close under a question) found nothing blocking. Its three
suggestions are rows 1 to 3; rows 4 to 8 are what the pull request's description listed as left. The answer to the
audit promised this record for the first commit of the next branch
(https://github.com/rrondan/licoreria_system/pull/42#issuecomment-7825417366).

| # | What happens | Closes with |
|---|---|---|
| ~~D38.1~~ | **Closed 2026-12-19** on `fix/before-store-install`, see Decisions made. **The sale's field takes the focus under the closing question.** `_whileBusy` in `sale_page.dart` asks for the sale field's focus while the question still covers it: a scan goes into the cart, and F1 opens the help over the question. **To fix before the app is installed at the store.** | The focus asked for only once nothing covers the sale, and a widget test with the question open. |
| D38.2 | **`closeOwnDialog` assumes nothing of the dialog's own is open over it** (a dropdown, a picker) while it saves. If one is, it removes the dialog under it. Its comment does not say so. | The assumption said in its comment, or the dialog's own routes closed with it. |
| ~~D38.3~~ | **Closed 2026-12-21** (issue #56), see Decisions made. **Tracked in [#56](https://github.com/rrondan/licoreria_system/issues/56).** **Quick add, back pressed while it saves, and the save succeeds**: the sale gets `false` and the product does not enter the cart; the catalog gets `null` and selects nothing. **The owner decided on 2026-12-17 that the product still enters the cart.** Whether the catalog selects it is not decided: ask. `quick_add_page_test.dart` asserts the old behaviour and changes with it. | The page returning what was saved when its route is still there to take it, the cart test changed, and the owner's answer for the catalog. |
| ~~D38.4~~ | **Closed 2026-12-21** (issue #69), see Decisions made. **The manual's step for an unknown code does not say to choose «Todas» first** (`docs/manual/01-ingreso-de-mercaderia.md`, "El código no está en el catálogo", step 3), so an inactive product may not be listed. | The step saying it, checked in the app. |
| D38.5 | **The new quick add tests save a product with another price than the one they type**, and repeat their setup. | The tests' fixtures made to agree, and the setup shared. |
| D38.6 | **Why quick add pops its own navigator is only in a comment**, not in ADR-0013, which is where navigation is decided. | A paragraph in ADR-0013. |
| D38.7 | **No test opens a question over quick add while it saves.** | That test. |
| D38.8 | **`product_form_page.dart` goes to Catálogo when a save answers in a hidden tab.** It predates PR #42: quick add was fixed for the same case, the product form was not. | The same deferred leave as quick add's, with its test. |

**Closes with:** each row with the next change to its screen; D38.1 before the app is installed at the store.

### D39 — The designs do not draw the screens of Phase 4's steps 2 to 4 — opened 2026-12-17

**Tracked in [#53](https://github.com/rrondan/licoreria_system/issues/53) since 2026-12-19.**

`docs/specs/suppliers.screens.md`, `docs/specs/stock-adjustments.screens.md` and
`docs/specs/empties-to-supplier.screens.md` each say that "the designs are updated from them after QA passes". The QA
of the three has passed, and nothing records that the design canvas was updated for any of them: the suppliers and
the stock exits merged without it, and this file did not say so. The canvas lives outside the repository, so it cannot
be updated in a commit. The owner deferred it on 2026-12-17, before the pull request of
`phase-4/empties-to-supplier`: one pass for the whole phase costs less than one per step, and until then the screens
are checked in the app, as each `screens.md` says.

**Closes with:** the canvas updated from the three `screens.md`, and from the restocking panel's if it has one, once
step 5 of Phase 4 is merged; or the owner deciding that the canvas stops following these screens, with each
`screens.md` amended to say so.

### D40 — The sale reads returnables linked at once in the order of their ids — opened 2026-12-17

The purchase was fixed for it on `phase-4/empties-to-supplier` (Decisions made, 2026-12-17, item 5). The sale reads
the same links with the same `ORDER BY l.created_at, l.id`
(`lib/features/sales/data/datasources/sales_local_data_source.dart`, `_readDeposits`), so the deposits of a packaging
whose returnables were linked at the same instant, as both of each seeded jaba are, come in the order of their UUID
v7s, which is not stable between seeds. The owner left it out of that branch so that no QA case of the sale has to
run again there. **Seen on the sale's screen on 2026-12-18**, while writing the user manual: one database showed
"Botella 650ml retornable" above "Jaba plástica x12" in "Envases que trae", and the next showed them the other way
round. The manual's step was written to read each row's name, so it does not change when D40 closes.
*Until 2026-12-18 this read "Seen in the code only, not on the sale's screen."*

**Closes with:** the sale ordering them as the purchase does, by creation and then by the returnable's name, with a
test against a real database that fails before the fix, in the next change to the sale.

### D41 — The purchase's transaction does not refuse an empties count outside 0..carried — opened 2026-12-18

Suggestion 1 of the audit of pull request #43 (`117c0b9`). `_requireHandedAsShown`
(`lib/features/purchases/data/datasources/purchases_local_data_source.dart`) checks that the rows match the current
links and their `carried`, but not `count`. The loop that writes the empties skips only a count of 0 and writes
`baseQuantity: -row.count` for any other value. A count below 0 would bring empties into stock with no cost, and a
count above `carried` breaks BR-33. Only `RecordPurchaseUseCase._checkHanded` refuses these today, and the use case
is the only caller, so nothing can trigger it yet. The project refuses business rules inside the transaction whatever
the caller checked (INV-13), as BR-06, BR-115 and BR-127 already do on this purchase. The owner left it, with D42
and D43, for after the merge of #43.

**Closes with:** the transaction refusing `count < 0 || count > carried`, with a datasource test against a real
database for each bound that fails before the fix, in the next change to the purchase.

### ~~D42 — The manual's `compra-completa.png` shows the returnables in the old order~~ — opened 2026-12-18, closed 2026-12-18

**Closed 2026-12-18** on `docs/user-manual-sales-and-cash`, as the record asked: the screenshot was taken again
with "Botella 650ml retornable" above "Jaba plástica x12"; see Decisions made. The record as it was opened:

Suggestion 2 of the audit of pull request #43 (`117c0b9`). The screenshot shows "Jaba plástica x12" above "Botella
650ml retornable". It was taken at `b7b844e`, before `cf88685` ordered returnables linked at once by their name; the
app now lists "Botella" first, as R1 of the spec and QA case C2 of `docs/qa/empties-to-supplier.md` expect.

**Closes with:** the screenshot taken again in the app with the demo data at 1366×768, replacing the one in
`docs/manual/images/`, on `docs/user-manual-sales-and-cash`.

### D43 — A purchases datasource test inserts a returnable with no packaging — opened 2026-12-18

Suggestion 3 of the audit of pull request #43 (`117c0b9`). The test "a link added after the rows were shown"
(`test/features/purchases/data/datasources/purchases_local_data_source_test.dart`) inserts `prod-cap` as a
returnable with no packaging at all. That breaks INV-02 (every product has a factor-1 packaging) and INV-07 (a
returnable has its factor-1 sale packaging). The refusal under test depends only on the links, so it hides no bug.

**Closes with:** `prod-cap` given a factor-1 sale packaging with a price, as `prod-bottle` has in
`test/support/purchases_fixtures.dart`, in the next change to that test file.

### ~~D44 — What the audit of PR #44 suggested for the manual and was left~~ — opened 2026-12-18, closed 2026-12-18

**Closed 2026-12-18** on `docs/user-manual-catalog-stock`, in the commit that opened it and before any of that
branch's screenshots, as the owner asked: each row below names its fix; see Decisions made. The record as it was
opened:

The five suggestions of the audit of pull request #44 (`a583c2f`). All five hold, and the owner left them for after
its merge rather than add a commit to an audited branch (the answer on #44, issuecomment-7843760355).

| # | Finding | Fixed by |
|---|---|---|
| D44.1 | **The manual-page rule asks for the size D42 was about** (`CLAUDE.md`, "Every new spec names its manual page"): it says screenshots are taken "at 1366×768", while `tool/src/manual.dart` sizes an image as 1.5 pixels for each one of the app, 2049×1152. A session following the rule could save a 1366×768 image, which the PDF prints a third smaller. | The rule says the app is laid out at 1366×768 and the saved image of a whole screen is 2049×1152, with a dialog cropped at the same density. |
| D44.2 | **The S/ 5.00 Boleta threshold leaves out the deposits, and the manual does not say so** (`docs/manual/03-vender-y-cobrar.md`, step 5 of "Cobrar"; `docs/manual/02-abrir-y-cerrar-la-caja.md`, "Las ventas sin boleta al cerrar"). `callsForBoleta` compares the merchandise alone (`lib/core/boleta/boleta_book.dart`, BR-103); the S/ 700.00 DNI threshold uses the whole total. | Both places say the S/ 5.00 count what was sold, without the deposits; chapter 03 gives the seeded bottle at S/ 4.00 with its S/ 2.00 deposit. |
| D44.3 | **The assistant is sent to a screen they cannot open** (`docs/manual/02-abrir-y-cerrar-la-caja.md`, "Sale «Caja de ayer»"): the section is for both roles and points at «Datos de la tienda» for the hour the day ends, which BR-121 hides from the assistant. | The hour is named as the store's cutoff hour (the glossary's "hora de corte"), and the administrator is the one sent to «Datos de la tienda». |
| D44.4 | **Chapter 04 names one label of the edit button** (`docs/manual/04-anular-una-venta-y-anotar-boletas.md`, "Anotarla", step 2): it reads «Cambiar número» when the DNI is required (`lib/core/design_system/widgets/boleta_fields.dart`). | The step names both labels, and when each shows. |
| D44.5 | **The close's left side lists rows that come and go** (`docs/manual/02-abrir-y-cerrar-la-caja.md`, "Cerrar la caja", step 2): «Anulaciones», «Cobros de fiado», «Salidas externas» and «Otros movimientos» show only when not zero (`lib/features/cash/presentation/widgets/organisms/cash_summary.dart`). | The step lists the four rows that always show and says the others show only when they have an amount. |

### D45 — What writing the manual's catalog chapters noticed in the app — opened 2026-12-18, one closed the same day, D45.4 on 2026-12-23

Found on `docs/user-manual-catalog-stock` while trying each step of chapters 05 to 07 in the app with the demo data
at 1366×768, and in its first-day try. None stops a task, and the manual works around each. They are recorded, not
fixed, because that branch changes no code.

| # | What happens |
|---|---|
| ~~D45.1~~ | **Closed 2026-12-19** on `fix/bulk-load-counter-singular`: the counter says "1 producto agregado en esta sesión" (`CatalogStrings.bulkLoadCounterOne`), with a widget test in `bulk_load_page_test.dart`, see Decisions made. Until then "Carga masiva" said **"1 productos agregados en esta sesión"** after the first product (`CatalogStrings.bulkLoadCounter` had no singular), as D33 did in the purchase. |
| D45.2 | **The catalog's search hint is cut for the administrator**: "Buscar por nomb…", because "Carga masiva", "Categorías" and "Nuevo producto" take the room. The assistant, who has no buttons, reads it whole. Visible in `docs/manual/images/catalogo.png`. |
| ~~D45.3~~ | **Closed 2026-12-18** on `fix/product-form-before-install`, see Decisions made. **Leaving "Editar producto" without "Guardar" drops every change without asking**, the packagings saved with "Guardar presentación" too, except one: on a packaging already stored, "Presentación activa" is written to the database as soon as "Guardar presentación" is pressed (`ProductFormBloc._onPackagingSaved`), and leaving does not undo it. If that packaging was the default, INV-01 has already moved the default to another one. "Carga masiva" asks before dropping a half-written product; this form does not. The manual warns in bold and names the exception. **To fix before the app is installed at the store**, decided by the owner on 2026-12-18. **The fix moves that flag into the draft**, decided by the owner on 2026-12-18 on the audit of #45: nothing is stored until "Guardar", so the warning covers every change. `ProductFormBloc`'s class doc gives the reason the flag was made immediate (INV-01's promotion read from the database), and the fix answers it. *Until the audit of #45 this row said every change was dropped, the flag too.* |
| ~~D45.4~~ | **Closed 2026-12-23** on `rrondan/issue-72` ([#72](https://github.com/rrondan/licoreria_system/issues/72)), see Decisions made. **Quick add starts on the first category, and the assistant cannot create one**, so a product with no category of its own, added mid-sale, lands in "Cerveza" with nothing saying so. The first-day try did exactly that. The manual tells the assistant to leave it and the administrator to check the category on review. |
| D45.5 | **With a sixth category, the catalog's filter buttons take two rows** at 1366×768, "Inactivos" alone on the second, and the table loses a row. A real store will have more than the demo's five. |

**Closes with:** the owner deciding which ones to take, with the next change to each screen; D45.3 before the app is installed at the store, with a stored packaging's active flag kept in the draft until "Guardar", the form asking before it drops unsaved changes, a widget test of leaving it after switching that flag, and chapter 05's warning rewritten in the same change.

### D46 — Left by the fixes to the audit of #45 — opened 2026-12-18, two closed the same day

Found by the cold review of the fixes to the audit of #45 (`7fa749f` to `7c32bd6`), and left for the next branch by
the owner on 2026-12-18 so that #45's next audit reads only those commits. D46.5 and D46.6 are suggestions 2 and 3
of the audit of `7c32bd6` (#45), left for the next branch by the owner on 2026-12-18 with no commit on #45; its
suggestion 1 is D46.1.

| # | What happens | Closes with |
|---|---|---|
| D46.1 | **BR-62 still corrects a wrong exit's cash with a withdrawal only** (`docs/domain/02-business-rules.md`, its last bullet), as do `docs/product/03-operational-flows.md` (around line 299) and P7 of `docs/specs/stock-adjustments.md`. Item 11 of the undecided rules says since `f1e2b9d` that the owner decided a withdrawal or a deposit. | The three places say a withdrawal when the amount was typed too high and a deposit when too low, citing item 11. |
| ~~D46.2~~ | **Closed 2026-12-18**, see Decisions made. **D45.3's fix does not say who promotes the default** once a stored packaging's active flag moves into the draft. The dialog unticks the default when the switch goes off, the promotion runs only in `setPackagingActive`, and `SaveProductUseCase` refuses a draft without exactly one active default (INV-01). | D45.3's "Closes with" names the promotion (inside `saveProduct`'s transaction, or the form asking her to pick one) and an INV-01 test on the save path. |
| ~~D46.3~~ | **Closed 2026-12-21** (issue #69), see Decisions made. **Chapter 05, step 3 of "Cambiar un producto"**: «Con 0, solo sale «Sin stock», cuando se acaba» misleads with negative stock, which shows «Stock negativo». | «Con 0, nunca sale «Bajo el mínimo»». |
| ~~D46.4~~ | **Closed 2026-12-18, confirmed and fixed**, see Decisions made. **Possible, unconfirmed: moving the default to a packaging of smaller factor may fail on «Guardar»**. `CatalogLocalDataSource.saveProduct` writes the packagings one at a time with `replace`, in the draft's order, which follows `factor`. Moving the default from a «Jaba x12» back to «Unidad» would write «Unidad» with `is_default = 1` while the crate still has it, and `idx_packaging_default` (INV-01) is checked per statement, so the transaction would be refused. No test changes the default through `saveProduct`. Traced in the code, not run. **To fix before the app is installed at the store, if confirmed**, decided by the owner on 2026-12-18. | A test in `catalog_local_data_source_test.dart` that saves a product moving its default to a packaging of smaller factor. If it fails, the fix (for example, clearing the old default before writing the new one) lands with it; if it passes, the test stays and this row closes as not a defect. |
| ~~D46.5~~ | **Closed 2026-12-21** (issue #69), see Decisions made. **Chapter 07 does not say which correction fixes a wrong cash amount** (`docs/manual/07-registrar-salidas.md`, «Qué no se puede deshacer»): «corrige la caja con un retiro o un ingreso» sends her to chapter 02, which gives the direction only for the opening amount. Suggestion 2 of the audit of `7c32bd6` (#45). | The bullet says it as item 11 decides: «Si anotaste de más, haz un retiro por la diferencia; si anotaste de menos, un ingreso, cada uno con su motivo.» |
| ~~D46.6~~ | **Closed 2026-12-21** (issue #69), see Decisions made. **QA task n expects a message the manual now avoids** (`docs/qa/user-manual.md`, row n): it says the app first shows «No hay una caja abierta para anotar el cobro…», but step 6 of chapter 07 tells her to open the cash before typing the amount. Suggestion 3 of the audit of `7c32bd6` (#45). | Row n accepts both ways: opening the cash first, or seeing the message and then opening it from Caja. |

### ~~D47 — Two ways out drop unsaved work without asking~~ — opened 2026-12-18, closed 2026-12-19

**Closed 2026-12-19** on `fix/before-store-install`, both rows and two more ways found on the way; see Decisions
made. `GoRoute.onExit` was looked into and does not fit. The record as it was opened:

Left out of `fix/product-form-before-install` by the owner on 2026-12-18, to fix the purchase and the product form
together. That branch made "Editar producto" ask before the back arrow or closing the program drops a change (D45.3),
as the purchase already did for closing the program (D35). Two ways out still skip the question. **To fix before the
app is installed at the store**, decided by the owner on 2026-12-18.

| # | What happens |
|---|---|
| D47.1 | **"Cambiar usuario" drops a half-written purchase, and an unsaved product edit, without asking.** For the purchase this is BR-115 as written, on purpose: "without asking, so its costs do not stay on screen for the next person". The fix has to keep that reason, so BR-115 changes with it, by the owner's decision. |
| D47.2 | **Tapping the open "Catálogo" tab again leaves "Editar producto" without asking.** The shell calls `goBranch(index, initialLocation: true)` (`lib/core/navigation/app_shell.dart`), which takes the route away without a pop, so the page's `PopScope` never gets to ask. Seen in a widget test on 2026-12-18, not kept. Found while closing D45.3; the owner took it into D47 on 2026-12-18, with D47.1, and will review BR-115 when D47 is taken. Chapter 05 warns about both ways. |

**Closes with:** both ways asking the same question as the back arrow, in the purchase and in the product form, with a
widget test each, BR-115 updated as the owner decides, and chapter 05's warning (and chapter 01's, for the purchase)
rewritten in the same change. go_router's `GoRoute.onExit` is a candidate mechanism, not tried.

### D48 — Suggestions of the PR #46 audit not taken in that pull request, and how an ADR may be amended — opened 2026-12-19

The audit of `d007bd4` (PR #46, https://github.com/rrondan/licoreria_system/pull/46#issuecomment-7847996987) found
three blocking problems, fixed on `fix/product-form-before-install`, and made three suggestions, rows 1 to 3, left by
the owner on 2026-12-19. Row 4 came up while answering its third finding, and row 5 in the review of the fixes.

| # | What happens | Closes with |
|---|---|---|
| D48.1 | **The packaging that takes the default keeps its old `updated_at`** when the product form hands it on. `ProductFormBloc._onPackagingSaved` changes only `isDefault`, and `saveProduct` writes the row, and its outbox payload, as the draft has it. `setPackagingActive` stamps its own. Phase 6's last-write-wins relies on `updated_at` moving. Suggestion 1. The same happens to a packaging she has changed and quick add then reactivates: the draft keeps the time of her change, older than the stored row's, and «Guardar» takes `updated_at` back. Found by the review of the fixes, before they were pushed. | The promoted packaging stamped, by the form or by `saveProduct` for every packaging it changes, with a test. Before Phase 6 at the latest. |
| D48.2 | **Two new tests use states the store cannot reach, and one branch has no caller.** "ADR-0029: writes an outbox row for the packaging promoted to default…" switches off the base packaging, which the dialog locks on (INV-02), and `packaging_default_rule_test.dart` uses an inactive and a deleted «Unidad». The `loseDefault` branch of `setPackagingActive` no longer runs in the app: quick add only reactivates. Suggestion 2. | The tests on a crate that is the default and is switched off, with «Unidad» taking it; and that branch removed, or kept with its reason written. |
| ~~D48.3~~ | **Closed 2026-12-19** on `fix/before-store-install`, see Decisions made. **Closing the program with the packaging dialog open asks nothing.** `hasUnsavedChanges` sees the form's draft, not what is typed in a dialog not yet confirmed, while chapter 05 says that closing the program asks. Suggestion 3. | The dialog counted when the program closes, with a widget test, or chapter 05 saying that the dialog does not count. |
| D48.4 | **`REVIEW.md` and ADR-0038's three dated amendments do not agree.** `REVIEW.md` blocks a change that contradicts an accepted ADR "unless the pull request supersedes it with a new one". ADR-0038 was amended in place instead, twice on 2026-12-14 ("Por revisar" and the kept view; "Contar") and once on 2026-12-17 (the pane's two rows of buttons). The README of the ADRs sits between the two: a dated note may clarify or record a detail decided later, and a changed decision gets a new ADR. Nothing says which of the three were details. ADR-0013 has dated amendments too. For #46 the owner chose a new ADR (ADR-0042). | The owner deciding one rule, written the same in `REVIEW.md` and in that README, and what to do with the amendments already there: keep them as they are, or move the ones that changed a decision to an ADR. |
| D48.5 | **Moving a factor or a barcode between two packagings in one edit can be refused** by `idx_packaging_factor` (INV-03) or `idx_packaging_barcode` (INV-04), with «Ese dato ya está registrado…», which names neither. `saveProduct` writes the rows one by one, and frees first only the default and the active flag. Older than PR #46, and seen on 2026-12-19 in a test not kept: «Pack x4» taking factor 6 while the six-pack goes to 8, both active; and a code cleared from one and typed on the other. Saving in two steps works, but a swap needs three. The same message comes when quick add reactivates a packaging whose factor the open draft has given to another: there the draft does break INV-03, and one of the two has to be switched off. Found by the review of the fixes, before they were pushed. | The factor and the barcode freed first too, with a test each; and a message that names the two packagings when the draft really has two active with one factor, for example from `SaveProductUseCase`. |

**Closes with:** each row as said; D48.3 with the next change to the product form, which may be D47's.

### ~~D49 — Suggestions of the second PR #46 audit, left for after the merge~~ — opened 2026-12-19, closed 2026-12-19

**Closed 2026-12-19** on `fix/before-store-install`, the four rows as each asks; see Decisions made. The record as it
was opened:

The audit of `50b357d` (PR #46, https://github.com/rrondan/licoreria_system/pull/46#issuecomment-7866300107) found
nothing that blocks and made four suggestions. All four hold, and the owner left them for after the merge on 2026-12-19.

| # | What happens | Closes with |
|---|---|---|
| D49.1 | **The back arrow during a save asks a question whose answer is false.** `_onExitRequested` in `product_form_page.dart` checks `isSaving`, and `_leave` does not: «¿Salir sin guardar? Se pierden los cambios de este producto.» can open while the changes are being stored. Suggestion 1. | The check moved into `_mayLeave`, which both ways out use, with a page test of each with a save in progress. |
| D49.2 | **BR-114 does not say that saving the form after only switching a packaging clears «Por revisar».** It says that activating or deactivating a packaging does not, which was true while the switch was stored on its own. The owner confirmed the new effect on 2026-12-19: saving the product form clears the mark, whatever changed. `pending_review_test.dart` still deactivates through `setPackagingActive`, which no screen does. Suggestion 2. | BR-114 saying so with that date, its exception left for quick add's reactivation, and a test that saves the form's use case with only the flag changed. No change in the code. |
| D49.3 | **Three texts describe the old way to deactivate a packaging**: the doc of `packagingSaved` in `product_form_event.dart`, the doc of `saveProduct` in `catalog_repository.dart`, and INV-02's second test in `04-invariants.md`. INV-01 does not name the "D46.2, INV-01" tests of `product_form_bloc_test.dart`. Suggestion 3. | The three texts corrected, and those tests named in INV-01. |
| D49.4 | **The packaging rows of `product_form_page_test.dart` use a product the store cannot hold**: not chillable with a chilled surcharge (INV-05), and two packagings with one barcode (INV-04). The dialog returns no surcharge, so the draft differs even if the flag is ignored. Older than PR #46. Suggestion 4. | `chilledSurcharge: null` on both packagings and `barcode: null` on the six-pack, and the leaving tests seen to fail when `hasUnsavedChanges` ignores the flag. |

**Closes with:** each row as said, with the next change to the product form.

### D50 — What is still dropped without asking — opened 2026-12-19

Left out of D47 by the owner on 2026-12-19, who took the purchase, the product form and the cart on "Cambiar usuario".

| # | What happens |
|---|---|
| ~~D50.1~~ | **Closed 2026-12-20**, see Decisions made. **Tracked in [#55](https://github.com/rrondan/licoreria_system/issues/55).** **Quick add ("Alta rápida") asks nothing on any way out**: its back arrow, "Cambiar usuario", closing the program, and, from the catalog, tapping the open "Catálogo" tab and the user menu's screens. Read in the code, not tried. |
| ~~D50.2~~ | **Closed 2026-12-20**, see Decisions made. **Tracked in [#55](https://github.com/rrondan/licoreria_system/issues/55).** **"Carga masiva" asks on "Salir" and on its back arrow only.** "Cambiar usuario", tapping the open "Catálogo" tab, the user menu's screens and closing the program drop the half-written product. The products already saved stay. Read in the code, not tried. |
| ~~D50.3~~ | **Closed 2026-12-19** on the same branch, see Decisions made. **Closing the program with products in the cart asks nothing**, while a purchase and the product form do. Seen in the app on 2026-12-19. Chapter 03 of the manual warns about it. It was not part of what the owner decided on the cart: ask. |
| D50.4 | **Closing the program with two things half done asks the second question even after "Volver" on the first.** Each page listens to the closing by itself, and Flutter asks every listener though one already said no. Nothing is lost: one "Volver" keeps the program open. "Cambiar usuario" stops at the first "Volver". Seen in the app on 2026-12-19 with a cart and a purchase; a purchase and a product edit did the same before. Closes with one listener in the shell that asks `LeaveQuestions`. |

**Closes with:** the owner deciding which ones ask. Each page registers its question with the shell (`AsksBeforeLeaving`,
`lib/core/navigation/leave_questions.dart`), and listens to the program closing as the purchase does, with a widget test
of each way, and chapter 05 in the same change; D50.4 as its row says.

### D51 — What the audit of PR #47 left, and the widget tests that run as Android — opened 2026-12-19

The audit of `75cbeb7` (PR #47, https://github.com/rrondan/licoreria_system/pull/47#issuecomment-7867224878) found one
blocking problem and made five suggestions. The problem and suggestions 1 to 4 were answered on
`fix/before-store-install`, see Decisions made. The owner left D51.1 and D51.2 on 2026-12-19. The audit of `294bec5`
(https://github.com/rrondan/licoreria_system/pull/47#issuecomment-7879667001) added D51.3, and `p-crate-6` to D51.1, the
same day.

| # | What happens | Closes with |
|---|---|---|
| D51.1 | **The fixture D49.4 corrected still breaks INV-04** (`product_form_page_test.dart`): `p-crate`, `pa` and `pb` share the default barcode of `buildPackaging`, and `pa` and `pb` keep `productId: 'prod-1'` under `prod-a` and `prod-b`. `p-crate-6`, in a test of the same file (line 706), shares that barcode too, and has a chilled surcharge on a product that is not chillable (INV-05). No test was found that passes wrongly because of it. Suggestion 5. | Each with its own product, and a barcode of its own or `null`. |
| D51.2 | **Widget tests run as Android, and the app runs on Windows.** `flutter test` takes Android as the platform and a plain `tester.tap` is a touch, and there Flutter leaves the focus in a field when something else is tapped. On Windows it takes it away. The test of "Volver" on the cart's question passed for that reason while the scan was lost in the app. | The widget tests reviewed to decide which should use Windows (`TargetPlatformVariant.only(TargetPlatform.windows)` and `PointerDeviceKind.mouse`), starting with those that check the focus, and those changed. |
| D51.3 | **No test sees the copies' warning open its screen** (`app_router_test.dart`, "the copies' warning"): it answers only "Volver", so the navigation after the question could stop working with the tests green. Suggestion 2 of the audit of `294bec5`. | The test also answers "Salir sin guardar" and expects the backup screen. |

**Closes with:** each row as said.

### D52 — What writing the manual's customers and tab chapters noticed in the app — opened 2026-12-19

Screen details, none of which changes anything recorded. Not fixed on the manual's branch, as the owner asked. The first
three were seen in the app with the demo data.

| # | What happens | Closes with |
|---|---|---|
| D52.1 | **In the list, a customer who is over their limit and no longer allowed a tab says only "Pasó su límite"**, never "Sin fiado" (`customer_list_row.dart:27`: the first mark wins). The detail does say it. Chapter 08 explains it meanwhile. | Both marks, or "Sin fiado" first, with a test. |
| ~~D52.2~~ | ~~**Voiding a tab payment always says "Devuélvele …"**, also when the payment was only recorded on the wrong customer and no money has to be given back. Chapter 09 says when not to.~~ **Closed 2026-12-21** (issue #71): moved to Decisions made. | Closed. |
| D52.3 | **In Clientes, the first arrow key after a dialog closes does nothing**; the second one moves the selection. Seen twice, with the keys of the `verify` driver, not with a keyboard. | Trying it with a real keyboard and, if it holds, giving the focus back when the dialog closes. D31 is about the same kind of loss. |
| ~~D52.4~~ | ~~**"La caja abierta es de un día anterior: ciérrala antes de anular." tells her to do something that does not help**: once that session is closed, its payment cannot be voided either. Ventas says the same of a sale. Read in the code (`customers_strings.dart:188`, `sales_strings.dart:413`), not seen in the app.~~ **Closed 2026-12-19** (issue #58): moved to Decisions made. | Closed. |

**Closes with:** each row as said.

### ~~D53 — What the audit of PR #48 suggested for the manual and was left~~ — opened 2026-12-19, closed 2026-12-20

**Closed 2026-12-20** (issue [#64](https://github.com/rrondan/licoreria_system/issues/64)): both rows are in chapter 09 of
the manual; see Decisions made. The record as it was opened:

The audit of `74e8c1b` (PR #48, https://github.com/rrondan/licoreria_system/pull/48#issuecomment-7880015916) found
nothing blocking and made two suggestions. Both hold, checked in the code. The owner left them on 2026-12-19 for the
first commit of the manual's next pull request, before the store install of 2026-12-27.

| # | What happens | Closes with |
|---|---|---|
| D53.1 | **Chapter 09 does not say when "el mismo día" ends** (`09-cobrar-el-fiado.md`, lines 38 and 106). The void compares business days (`customers_local_data_source.dart:283`), with the cutoff at 05:00 by default, so at 00:20 a payment of 23:30 can still be voided, and the reader may think that it cannot. Suggestion 1. | A sentence in "Anular un pago mal registrado": the day ends at the store's cutoff hour, not at midnight. |
| D53.2 | **The note on not enough cash is wrong for a cash payment recorded on the wrong customer** (`09-cobrar-el-fiado.md`, line 52). It says that the difference will show at the close, but recording the right payment in cash puts the amount back and none is left. Suggestion 2. | The note says that "Anular igual" is right in this case too, and that no difference is left once the right payment is recorded. |

**Closes with:** each row as said.

### D54 — No button shows that the keyboard is on it — opened 2026-12-30

Seen in the app in the QA of issue #108: Tab reaches "Cancelar" and "Guardar" of "Contar stock" and Enter does what each
one says, but neither changes how it looks. The theme draws nothing for the focus: `overlayColor` is transparent in the
filled, outlined and text buttons (`lib/core/design_system/theme/app_theme.dart`), so it is the same in the whole app. It
was not made by that issue. Seen with the keys of the `verify` driver, not with a keyboard. Whoever moves with Tab cannot
tell what Enter will do. Recorded by the owner on 2026-12-30.

**Closes with:** a mark for the focus in the three button themes, with the `focus` colour the fields already use, a widget
test of each, and a look at it in the app with a real keyboard.

### ~~D3 — `suppliers` is the only table without a business rule of its own~~ — closed 2026-12-16

**Closed 2026-12-16** on `phase-4/suppliers`, by BR-127; see Decisions made. The record as it was opened:

Unchanged since Phase 0. It appears in F5 and in Phase 4, so it is not redundant, but no `BR-XX`
governs it directly.

---

## Phase 4, in steps

Written 2026-12-16, when Phase 4 started. The order follows `docs/plan/roadmap.md`, Phase 4.

1. **Merchandise intake (F5)**, with the warning when a price falls below cost (BR-66). **Merged on 2026-12-16**
   (PR #37, `f0443fb`). No schema change. Both of the phase's exit criteria fall here; the timed one is the QA case
   "Ten products in packs, timed" (`docs/qa/merchandise-intake.md`). Its `/review-architecture` accepts one blocker
   that predates it, recorded as D29. **That timed case waits for the barcode scanner, which arrives 2026-12-27;
   until it is timed, the exit criterion is not met.**
   *Until 2026-12-16 this step read "On `phase-4/merchandise-intake`, written, not yet merged."*
2. **Suppliers** (BR-127). Choosing one on a purchase comes with it. **Merged on 2026-12-17** (PR #38, `32441c4`).
   No schema change. QA cases in `docs/qa/suppliers.md`, which ran before the merge. It closes D3, and its audit left
   D32.
   *Until 2026-12-17 this step read "Written on `phase-4/suppliers`, not yet merged."*
   *Until 2026-12-16 this step read "Choosing one on a purchase comes with it; until then every purchase stores
   `supplier_id` NULL."*
3. **Shrinkage, adjustment, own use and external withdrawal** (BR-62, BR-63). **Merged on 2026-12-17** (PR #39,
   `44006c5`). No schema change. The adjustment is the count, merged in Phase 3
   (BR-65), so the step adds the other three. Its 13 QA cases, in
   `docs/qa/stock-adjustments.md`, passed on 2026-12-17, before the merge. Its audit left D34.
   *Until 2026-12-17 this step read "Written on `phase-4/stock-adjustments`, not yet merged."*
4. **The empties handed to the supplier** (BR-32), on the purchase. **Written on `phase-4/empties-to-supplier`**,
   not yet merged, from `docs/specs/empties-to-supplier.md`. No schema change. The purchase shows "Envases entregados
   al proveedor", one count per returnable its lines carry, starting at all of them; each count above 0 is a
   `purchase` movement with a negative quantity and no cost, after the lines. It closes item 10 of "Rules not yet
   decided" and opens items 12 and 13. **Its 12 QA cases, in `docs/qa/empties-to-supplier.md`, ran on 2026-12-17**
   at `471b6e0`: 11 passed, and C10 was left unproven, since the driver cannot scroll the lines. The fixes that QA
   asked for are in Decisions made, 2026-12-17. **The cases those fixes touch ran again on 2026-12-18** at `219b9a8`,
   on fresh demo data whose two crate links had ids that sort the crate first: C2 to C12 passed, C10's scroll checked
   by hand by the owner at 1366×768, and so did C10 of merchandise intake. C1 did not run again; nothing it covers
   changed. In C4 and C9 the counts were reached with Tab, not a click: the driver's tap on a label does not focus
   its field. The timed case of
   merchandise intake now expects the empties of its four jabas to leave.
   *Until 2026-12-18 this read "QA cases in `docs/qa/empties-to-supplier.md`, not yet run; the timed case of
   merchandise intake now expects the empties of its four jabas to leave."* **The manual's `compra-completa.png` was
   taken again on 2026-12-17**, with the section, in the app with the demo data at 1366×768: two lines, Pilsen 650ml
   by the "Jaba x12" and Pilsen lata by the "Six-pack", each set to "Compra y venta" in that throwaway data first,
   as the QA's setup does, since the seed sells them only. It is 1366×768 pixels; the one it replaces was 2049×1152,
   taken at 150 %.
   *Until 2026-12-17 this read "The manual's `compra-completa.png` is to be taken again, with the section, in the app
   with the demo data at 1366×768, before the pull request: the build wrote the manual's text only."*
   **For the reports of Phase 5:** a `purchase` movement can now be negative, with no `base_unit_cost`: the empties
   handed. A report that sums the `purchase` movements for what was bought would subtract them and meet NULL costs;
   the purchases total is `purchases.total`, never a sum of movements.
   *Until 2026-12-17 this step read "A purchase records the contents only, and nothing makes the stock of empties go
   down (item 10 of "Rules not yet decided")."*
   *Placed 2026-12-17; see Decisions made. Until then it was "still to place", after the steps: "It becomes a step of
   its own, or part of step 3."*
5. **The restocking panel** by reorder level (BR-64). Tracked in [#50](https://github.com/rrondan/licoreria_system/issues/50). *It was step 4 until 2026-12-17.*

## Next concrete step

**After the merge of the store license ([#93](https://github.com/rrondan/licoreria_system/issues/93)), and before the first
installation ([#52](https://github.com/rrondan/licoreria_system/issues/52)): the owner rehearses it** with the installer of `main` and the real key, following "The rehearsal with the real installer" in
`docs/qa/store-license.md`. Written 2026-12-25. What is left before that merge is in "What is half-finished".

**Since 2026-12-19 the pending work that is ready to be taken is in the repository's
[issues](https://github.com/rrondan/licoreria_system/issues)**, see Decisions made: the restocking panel ([#50](https://github.com/rrondan/licoreria_system/issues/50)),
the timed QA case with the scanner ([#51](https://github.com/rrondan/licoreria_system/issues/51)) and the checks at the store ([#52](https://github.com/rrondan/licoreria_system/issues/52)).

**Done 2026-12-18:** the step this section asked for before. PR #43 was merged into `main` as `0a71191`. That step's text is
kept below.

**Done 2026-12-18 (PR #43, `0a71191`), kept as written: audit and merge `phase-4/empties-to-supplier`.** It is step 4 of Phase 4, see above: the empties handed to the
supplier (BR-32), written on the purchase, its QA passed. Step 5, the restocking panel (BR-64), comes after it.
**Then time the QA case "Ten products in packs, timed" of merchandise intake once the barcode scanner arrives, on
2026-12-27**: until then Phase 4's first exit criterion is not met. D31 is decided with that scanner too.

**To check at the store, at the installation from 2026-12-27: how the cash drawer opens with no sale.** The system
opens it only with the receipt of a cash sale (BR-94). A tab payment in cash, a withdrawal and a deposit print
nothing, so it stays shut, and the app has no button to open it. Until it is seen there, the manual only says "guarda
el efectivo en el cajón". Asked by the owner on 2026-12-19.

**Done 2026-12-18:** the step this section asked for before, in part: the screenshot was taken again on 2026-12-17
and the QA cases passed on 2026-12-18; the audit and the merge are the step above. That step's text is kept below.

**Take the manual's screenshot `compra-completa.png` again, run the QA cases of `docs/qa/empties-to-supplier.md`,
then audit and merge `phase-4/empties-to-supplier`.** It is step 4 of Phase 4, see above: the empties handed to the
supplier (BR-32), written on the purchase. No schema change. The screenshot is taken in the app with the demo data at
1366×768, as the other three, with "Envases entregados al proveedor" on screen, and replaces the one in
`docs/manual/images/`; no image is added. Step 5, the restocking panel (BR-64), comes after it. **Then time the QA
case "Ten products in packs, timed" of merchandise intake once the barcode scanner arrives, on 2026-12-27**: until
then Phase 4's first exit criterion is not met. D31 is decided with that scanner too.

**Done 2026-12-17:** the step this section asked for before, "build step 4 of Phase 4", in part: the code, its tests
and the documents are written on `phase-4/empties-to-supplier`; the screenshot and the QA cases are not. That step's
text is kept below.

**Build step 4 of Phase 4, the empties handed to the supplier, on `phase-4/empties-to-supplier`**, from its
approved spec, `docs/specs/empties-to-supplier.md`: a section of the purchase where she writes the empties handed
over, which go out of the stock of empties (item 10 of "Rules not yet decided"). No schema change. **Then time the QA
case "Ten products in packs, timed" of merchandise intake once the barcode scanner arrives, on 2026-12-27**: until
then Phase 4's first exit criterion is not met. D31 is decided with that scanner too.

**Done 2026-12-17:** the step this section asked for before, "audit and merge `phase-4/stock-adjustments`". PR #39
was merged into `main` as `44006c5`, after its QA. Pull requests #40 to #42 followed the same day: the user manual of
merchandise intake, three fixes before step 4, and the five suggestions of the audit of #41. That step's text is kept
below.

**Audit and merge `phase-4/stock-adjustments`.** Its 13 QA cases (`docs/qa/stock-adjustments.md`) passed on 2026-12-17, at
`a499431`, across two runs of the same code: in the first, the app did not get the keys of three cases, which were run again
on new data. It is step 3 of Phase 4, see above: the stock exits (BR-62, BR-63), recorded by the administrator with
"Registrar salida" in the catalog's detail pane. No schema change. Step 4, the empties handed to the supplier, comes
after it. **Then time the QA case "Ten products in packs, timed" of merchandise intake once the barcode scanner
arrives, on 2026-12-27**: until then Phase 4's first exit criterion is not met. D31 is decided with that scanner too.

**Done 2026-12-17:** the step this section asked for before, "audit and merge `phase-4/suppliers`, then walk its QA
cases", except the timed case, which still waits for the scanner. PR #38 was merged into `main` as `32441c4`. Its
QA ran on 2026-12-17, before the merge and not after it: the six cases passed, across two runs of the same code. Step
3, the stock exits, was written the same day on `phase-4/stock-adjustments`. That step's text is kept below.

**Audit and merge `phase-4/suppliers`, then walk its QA cases (`docs/qa/suppliers.md`).** It is step 2 of Phase 4,
see above: the suppliers (BR-127), registered and edited by the administrator in "Proveedores", a sub-screen of
Compras, and chosen, optionally, on the purchase. No schema change. **Then time the QA case "Ten products in packs,
timed" of merchandise intake once the barcode scanner arrives, on 2026-12-27**: until then Phase 4's first exit
criterion is not met.

**Done 2026-12-16:** the step this section asked for before, "audit and merge `phase-4/merchandise-intake`, then
walk its QA cases, the timed one included", in part. PR #37 was merged into `main` as `f0443fb`. Its QA cases were
run twice before the merge (`docs/specs/merchandise-intake.md`, "Changes"); the timed one, driven that way, proves
only that every step can be done, and a person times it with the scanner. Step 2, the suppliers, was written the
same day on `phase-4/suppliers`. That step's text is kept below.

**Audit and merge `phase-4/merchandise-intake`, then walk its QA cases (`docs/qa/merchandise-intake.md`), the timed
one included.** It is step 1 of Phase 4, see above: recording a purchase by pack with the weighted average cost,
in a sixth tab, Compras. No schema change. The timed case is Phase 4's first exit criterion, and a person times it.

**Done 2026-12-16:** the step this section asked for before, "audit and merge `phase-3/stocktake-audit-follow-up`
(D28), before the first installation at the store". PR #36 was merged into `main` as `314f60f`. Phase 4 started
the same day with merchandise intake on `phase-4/merchandise-intake`. That step's text is kept below: what it says
about the first installation, the trip to the store from 2026-12-27, the checks by hand of Phase 2's exit criteria
and what to ask at the store still holds.

**Audit and merge `phase-3/stocktake-audit-follow-up` (D28), before the first installation at the store.** With it,
nothing that was planned in code is left before the trip. What is installed there has to come from `main` since `d9db652`: before it there is no
way to type the opening quantities, and `main` since `bc49e17` refuses a newer database. With D26 merged, opening
the app right after closing it no longer depends on how long the process takes to end once its window is gone,
unless that takes more than 10 s. It
still does on the window going away within 500 ms of being seen; how long a real close keeps it up on the store's
PC was not measured. The developer's trip to the store is from 2026-12-27. The
store's real data
(trade name, RUC, address, NRUS category) is typed there, on the store's PC, and never in this repository.
Two of Phase 2's exit criteria
(`roadmap.md`) are still to be checked by hand: the sale of five lines in under 30 seconds with no mouse, by
the developer; and unplugging the printer in the middle of a sale, at the store. Checking the printing on
the store's printer waits for the same trip (open question 1). **Before the store uses the Boleta, the accountant confirms BR-43's two readings**: that
only sales of up to S/ 5 are consolidated, and that deposits stay off the Boleta.

**To ask at the store before the trip**: whether its PC has Windows 10 or 11 and is 64 bits, whether "Control
inteligente de aplicaciones" is on, and whether `Documentos` is in OneDrive (`docs/product/05-installing.md`).

**Done 2026-12-16:** the step this section asked for before, "audit again and merge
`phase-3/backup-second-audit-follow-up` (PR #35: D23.7, D23.8, and the answer to its first audit), then take D28,
before the first installation at the store", in part. PR #35 was merged into `main` as `d124fcd`, after three
audits; D28 is closed on `phase-3/stocktake-audit-follow-up`, still to audit and merge.

**Done 2026-12-15:** the step before that one, "audit and merge
`phase-3/installer-second-audit-follow-up` (D26), before the first installation at the store. Then D23.7, D23.8 and
D28", in part. PR #34 was merged into `main` as `e5def83`; D23.7 and D23.8 are closed on
`phase-3/backup-second-audit-follow-up`, still to audit and merge, and D28 is still to be taken.

**Done 2026-12-15:** the step before that one, "take D26, before the first installation at the
store", in part: D26 is closed on `phase-3/installer-second-audit-follow-up`, which is still to audit and merge.

**Done 2026-12-15:** the step before that one, "walk the stocktake of `phase-3/stocktake`, then its
pull request, review and merge, and take D26", in part. PR #32 was merged into `main` as `d9db652`; D26 is still to
be taken.

**Done 2026-12-14:** the step before that one, "decide how the opening quantities are entered (open
question 11), and take D26", in part: the question is decided (see Decisions made); D26 is still to be taken.

**Done 2026-12-14:** the step before that one, "audit and merge
`phase-3/installer-audit-follow-up`, before the first installation at the store", in part. PR #31 was merged into
`main` as `bc49e17`; D23.7 and D23.8 are still to be taken.

**Done 2026-12-14:** the step before that one, "finish, audit and merge the installer". PR #29 was
merged into `main` as `26784cf`.

**Done 2026-12-14:** the step before that one, "audit and merge `phase-3/backup-audit-follow-up`,
then the installer", in part. PR #28 was merged into `main` as `3b94f5d`.

**Done 2026-12-13:** the step before that one, "audit and merge `phase-3/backup`, then the
installer", in part. PR #27 was merged into `main` as `40e2e4d`.

**Done 2026-12-13:** the step before that one, "merge `phase-3/setup-audit-follow-up`, then the
backup and the installer", in part. PR #26 was merged into `main` as `507a7f9`, and the backup is written.

**Done 2026-12-13:** the step before that one, "walk, audit and merge `phase-3/first-run-wizard`". PR #25 was merged into `main` as `674fd92`. Whether the developer walked the setup
before merging is not recorded.

**Done 2026-12-12:** the step before that one, "merge `phase-2/close-out`, then start Phase 3
with the first-run wizard". PR #24 was merged into `main` as `cc4497e`, and the wizard is written.

**Done 2026-12-12:** the step before that one, "merge `phase-2/tab-audit-follow-up`, then check
the exit criteria of Phase 2". PR #23 was merged into `main` as `c0f4916`, and the day of forty sales is
`test/features/cash/day_of_forty_sales_test.dart`.

**Done 2026-12-12:** the step before that one, "the owner reviews schema v8 and walks the tab
on Windows, and the pull request of `phase-2/tab` is audited and merged". PR #22 was merged into `main` as
`ec78f12`. The developer reviewed schema v8 (`2fee16e` on that branch) and found it right. The suggestions
of its second audit were taken after the merge; see Decisions made.

**Done 2026-12-12:** the step before that one, "merge the fixes found while testing the
Boleta". PR #21 was merged into `main` as `f988c9a`, its audits answered; what was left out is D18.

**Done 2026-12-12:** the step this section asked for before that, "merge the follow-up to the last audit of
PR #16". PR #19 was merged into `main` as `60b74e3`, and the Boleta's QA cases (PR #20) as `b33ed06`.

**Done 2026-12-12:** the step before that one, "finish walking the Boleta on Windows,
then open its pull request". PR #16 was merged into `main` as `c59c3ca`. The
developer confirmed the same day that the walkthrough is finished.

**Done 2026-12-11:** the step this section asked for before, "merge the closing summary's pull
request". PR #13 was merged into `main` as `5932335` after its review was answered, and its branch
was deleted locally and on origin.

**Done 2026-12-11:** the step this section asked for before, "review and merge the printing layer's
pull request". PR #12 was merged into `main` as `7382dcb` after its review was answered, and its
branch was deleted locally and on origin.

**Done 2026-12-11:** the step this section asked for before, "walk the printing layer on Windows,
then open its pull request". The owner walked the demo build with "Archivo (sin impresora)": a sale
with no printer chosen waiting in the queue and showing on the bar, discarding and retrying, the
test page with its 48-column ruler, a cash receipt with the drawer pulse first and the `DEPOSITOS`
block, a reprint with no pulse, and the assistant with no "Impresora". Reading the files found one
defect, fixed the same day: the date line was padded with trailing spaces when there was no
business day to print. The engine's `accessibility_bridge … AXTree` lines in the console are Flutter
Windows noise, not the app.

**Done 2026-12-11:** the step this section asked for before, "review and merge the sales list and
voiding pull request". PR #11 was merged into `main` as `5df6fad` after its review and re-audit,
and its branch was deleted locally and on origin. The re-audit's one nit is D15.

**Done 2026-12-11:** the step this section asked for before, "the owner walks the sales list and
voiding in the running app, then it goes up as a pull request". The owner walked it; the one
question it raised was answered by the UX review (see Decisions made), and it went up for review.

**Done 2026-12-11:** the step this section asked for before, "review and merge the sales screen and
shell pull request (PR #10), then the sales list with voiding". PR #10 was merged into `main` as
`6cf1622` after its review was answered, and its branch was deleted locally and on origin. The
sales list with voiding is written (see "What is half-finished").

**Done 2026-12-10:** the step this section asked for before, "the owner walks the sales screen and
the shell in the running app, then it all goes up as one pull request". The developer walked it and
found one defect, fixed before the commit (a product created from the sale never reached its cart;
see "The persistent dark shell and the second sale redesign" in Decisions made).

**Done 2026-12-10:** the step this section asked for before, "review and merge the outbox pull
request (`refactor/shared-outbox-write`, D11), then the sales screen (F1), which writes the `sale`
cash movement, adds the index of D10, starts its datasource from `OutboxWriter` and `Clock`, and
closes D13 and D14 when it records stock movements". PR #9 was merged as `c9bf17a` and its branch
deleted. The sales screen is written; it closed D10 and D14, and narrowed D13 instead of closing it
(see D13 for why). Until 2026-12-10 this paragraph went straight from the cash pull request to the
sales screen; D9 was put between them that day, and D11 after the PR #6 review.

**Done 2026-12-10:** the step this section asked for before, "review and merge the forms pull
request". PR #8 was merged into `main` as `6950a22` after its review was answered, and its branch
was deleted locally and on origin.

**Done 2026-12-10:** the step this section asked for before, "the forms pull request (D9,
ADR-0039)". Every users and catalog form follows ADR-0039, and it went up as PR #8. The owner
walked every form in the running app with the demo seed on 2026-12-10 and found nothing to fix. The
first administrator's form only shows on an empty database, so it was covered by its tests alone.

**Done 2026-12-10:** the step this section asked for before, "review and merge the cash session
pull request, then mark ADR-0039 `Accepted`". PR #6 was merged into `main` as `073a138`, its
branch was deleted locally and on origin, and ADR-0039 was marked `Accepted`.

**Done 2026-12-10:** the step this section asked for before, "the owner reviews the cash session
slice on `phase-2/cash-session`, walks it in the running app, and it goes up as a pull request".
The walkthrough found three things, all fixed and walked again (see "What is half-finished").

**Done 2026-12-10:** the step this section asked for before, "merge PR #5 (users and PIN), then the
cash session (open with a float, close with a count, BR-70–74)". PR #5 was merged; the cash
session is written (see "What is half-finished"). Until 2026-12-09 this section said "Phase 2,
starting with the cash session"; users came first because the cash session's `opened_by_user_id`
needs them.

**Done 2026-12-09:** the step this section asked for before, "approve PR #3 and mark ADR-0037 and
ADR-0038 `Accepted`". The owner walked the five screens in the running app, every finding of the
council audit (B1, B2, S1 to S12) was answered, and the owner approved PR #3. It was merged into
`main` as `2b91f0a`, and both ADRs were marked `Accepted`. The step before that one is done too:
`phase-1/catalog-crud` was merged into `main` on 2026-12-09 (PR #1), with both workflows green.

The printing layer (ESC/POS, behind its contract, with the `FakePrinter`) may be written alongside
the sales screen; since 2026-12-10 it no longer waits for open question 1. What still waits is the
check on the unit: on or after 2026-12-27 the developer prints the self-test page at the store and
runs the PowerShell test in `docs/hardware/escpos-printer.md`. Until 2026-12-10 this paragraph said
"before the sales screen itself, get an answer to open question 1 (ESC/POS vs TSPL — the PowerShell
test in `docs/hardware/escpos-printer.md`)". Questions 2 (the
assistant) and the two rules in 3 (BR-19, question 6) were answered 2026-12-09. W4, listed here as a
side task when this section was first written, was fixed the same day because it failed PR #1's CI.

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

# To exercise AppLogger at a level other than the info default:
fvm flutter run -d macos --dart-define=LOG_LEVEL=debug
```

All of the above run today. `-d windows` verifies the deployment target and is **not available from
this machine**; that is what the CI workflow covers, and it was not exercised this session (nothing
was pushed).

**On Windows (2026-12-08):** the same commands with `-d windows`. Needs Visual Studio 2022 with the
"Desktop development with C++" workload, and FVM's `fvm.bat` on `PATH`
(`%LOCALAPPDATA%\Pub\Cache\bin`). Without an attached terminal, build and launch directly:

```powershell
fvm flutter build windows --debug --dart-define=SEED=demo
.\build\windows\x64\runner\Debug\licoreria_system.exe
```

The database lands in `Documents\LicoreriaSystem\` exactly as ADR-0031 says.

---

# Archive

Everything below is the record of how the project got here. It is kept rather than
summarised away: this repository has three logged occasions on which a record vanished
because something around it was rewritten, and the convention in `CLAUDE.md` now forbids it.

---

## Decisions made

All design-phase decisions are recorded as ADRs. Of the 43, two are superseded (ADR-0008 by
ADR-0023, ADR-0032 by ADR-0035) and the rest are `Accepted`; ADR-0010 stays accepted with its
palette and typography values amended by ADR-0037, and ADR-0038 with item 10 of its §5 superseded by ADR-0042. ADR-0037 and ADR-0038 were `Proposed` until PR
#3 was approved and merged on 2026-12-09, and ADR-0039 until PR #6 was merged on 2026-12-10. The count was updated 2026-12-13; it had said 33, then
36, then 37, then 38, then 39. Counted again 2026-12-16: still 41, since Compras and its sub-screen
took a dated amendment of ADR-0013 rather than an ADR of their own; 42 since 2026-12-19, with ADR-0042; 43 since
2026-12-25, with ADR-0043, accepted that same day. Modelling decisions worth revisiting before coding are listed at the end of `docs/domain/01-data-model.md`.

### 2026-12-29 — Counting in packs and loose units: what the owner decided before writing it

On `rrondan/issue-108` (issue [#108](https://github.com/rrondan/licoreria_system/issues/108), spec count-in-packs, BR-65, no
schema change). Asked by the owner at the first installation: 20 boxes of 20 and 7 loose ones had to be multiplied by hand
and typed as 407.

**Decided by the owner on 2026-12-29:**

- **One field per pack, plus the loose units**, for a product with several packs. Boxes and six-packs on the same shelf are
  counted in one go; choosing one pack from a list would leave a sum to do by hand.
- **Only the packs a purchase offers have a field.** One that is only sold, such as "3 cigarros", is not how goods sit
  closed on the shelf, and "Tipo" already says it.
- **An empty field counts as 0 if another one has a number**, so she does not type zeros. With every field empty, saving is
  refused.
- **Enter goes to the next field and saves on the last**, so Enter after the boxes does not save 400 without the 7 loose
  ones.
- **"Registrar salida" stays in units, for now**: what leaves is usually a few units.
- **A screen detail that the spec does not decide follows the design, or else the closest screen of the app**; with none, the
  builder chooses. The owner checks each one. What changes what a user can do, the data or a business rule is asked.

What is recorded does not change: one movement in base units for the difference, with no trace of how many packs were
counted.

**Closed on 2026-12-29, before the pull request:**

- **The QA cases are written**, in `docs/qa/count-in-packs.md`, because the spec asks for them and what is read whole at
  1366×768 is also checked in the app. Running them is still in "What is half-finished". Original text: "The
  QA in the app: `docs/qa/count-in-packs.md` is not written yet, and nobody has seen the dialog in the running app."

**Closed on 2026-12-30, before the pull request:**

- **The QA cases ran in the app**, at `34950a4`, with the demo data at 1366×768: 12 of 12 passed. C9 was changed before
  the run, with the owner's yes: eight packs fit whole, so it takes twelve to make the fields scroll. Original text: "Those
  QA cases have not been run: nobody has seen the dialog in the running app."
- **The screenshot `contar-en-empaques.png` is taken and linked** in `docs/manual/06-contar-el-stock.md`, after
  `contar-stock.png`, with the demo data and the six-pack as "Compra y venta", cropped to the dialog at 1.5 pixels for each
  one of the app.
- **The owner accepted the screen choices** of `docs/specs/count-in-packs.screens.md`. Two were shown again from the app
  and kept: with twelve packs the total scrolls out of view with the fields, because so many packs are very rare; and the
  message of a total over 99,999 takes two lines, read whole. Original text: "The owner checks the screen choices that the
  spec does not decide."

### 2026-12-25 — The store license: what the owner decided before writing it

On `rrondan/issue-93` (issue [#93](https://github.com/rrondan/licoreria_system/issues/93), spec store-license, BR-128,
ADR-0043, no schema change). The app is not installed in any store yet.

**Decided by the owner on 2026-12-23:**

1. **A license covers one PC until a date**: first a trial of 3 months, then a year each time.
2. **The trial does not start by itself**: a new installation has no license.
3. **It warns from 15 days before**, and after the last day there are 7 days of grace with everything working.
4. **With no license two things stop**: selling, and money in a "Salida externa". Nothing else.
5. **Renewing early loses no days**: the year is added to the old date.
6. **The vision's "never prevent a sale" gets this one exception**, with its rule and its ADR.
7. **Someone who builds the app from its source can remove the check**, and that is accepted.

**Decided by the owner on 2026-12-25:**

1. **Windows' `MachineGuid` identifies the PC.** It is always there and simple to read, and some cheap PCs have the
   motherboard's identifier empty or repeated. After Windows is reinstalled, the developer issues a license for the new
   code with the same last day.
2. **A clock that is behind stops the sale until the date is corrected**, and says so. She corrects it herself, and those
   sales would have gone to the wrong day. What this does not prevent is accepted, and is in ADR-0043.
3. **Both roles may load a license.** Only one signed by the developer is accepted, so it does no harm, and the store is
   not stuck while the administrator is away.
4. **A late renewal counts from the old date during the 7 days of grace**, because they were used, and from the day it is
   issued after them, because days without selling are not part of the year.
5. **A screen detail that the spec does not decide follows the closest screen of the app**, "Respaldo" first; with none,
   the builder chooses. The owner checks each one: they are in `docs/specs/store-license.screens.md`.

**Closed on 2026-12-25, before the pull request:**

- **ADR-0043 is `Accepted`.** The owner accepted it, which was its exit condition.
- **The screen choices are accepted.** The owner accepted the ones in `docs/specs/store-license.screens.md`, so none is left
  to check.
- **The QA cases are run.** The ten of `docs/qa/store-license.md` passed in the app at `69464f2`, on throwaway data and with
  a throwaway key.
- **The screenshot `licencia.png` is in chapter 15**, taken in the app without `SEED`, with fictional data, a throwaway key
  and the code `TEST-TEST-TEST-TEST`, at 2049×1152.

The developer's public key is in the source since `4113cf3`. The private one is on the owner's PC, never here. The owner
confirmed on 2026-12-25 that its folder has a second copy in a safe place.

**Checks run on 2026-12-25**, on Windows, at `4113cf3`: `flutter analyze` with no issues; `flutter test`, 2902 passing across
299 files; `check_architecture`, 565 files and no violation; the format check of the Windows workflow, clean. The QA cases
passed later that day, at `69464f2`. Not run yet: `installer/test.ps1` and the two workflows, which run on the pull request.

### 2026-12-25 — Quick add: "Cancelar" is disabled while it saves, and a stored product is not asked about

On `rrondan/issue-74` (issue [#74](https://github.com/rrondan/licoreria_system/issues/74)), from the audits of #62 and #73.
No schema change. While "Alta rápida" saves, "Cancelar" is disabled, as "Guardar" is; since D38.3 it looked enabled and
did nothing. The back arrow still waits for the answer. Once the product is stored, leaving asks nothing, also when the
save answered with the tab hidden: `hasWrittenInput` no longer counts what a save that is not chained leaves in the
fields. "Carga masiva" does not change.

### 2026-12-25 — Until when a wrong cash amount can be corrected

On `rrondan/issue-95` (issue [#95](https://github.com/rrondan/licoreria_system/issues/95)), from the audit of #94. No code
changes: the app already worked this way. **Decided by the owner on 2026-12-23**, extending the decision of 2026-12-21: a
withdrawal, a deposit, an opening float or the cash of a stock exit typed wrong is corrected only while that cash session
is open and belongs to today's business day. Once it is closed, nothing is corrected in the next session, because the
difference already stayed in that close (BR-72). One left open from an earlier day takes no withdrawal or deposit (BR-76):
it is closed with its difference. Chapters 02 and 07, BR-62, BR-73 and item 11 of "Rules not yet decided" say so.

### 2026-12-23 — The gaps in chapters 05 and 07, and BR-114 names the category

On `rrondan/issue-78` (issue [#78](https://github.com/rrondan/licoreria_system/issues/78)), from the audits of #76 and
#91. No code changes. **Decided by the owner on 2026-12-21**: a wrong cash amount on a stock exit is corrected with a
withdrawal or a deposit only while that cash session is open; afterwards the difference already stayed in that close, and
correcting it in the next session would leave a false one there (item 11 of "Rules not yet decided", BR-62, chapter 07).
**Approved by the owner on 2026-12-23**: BR-114 says that the assistant fills in the category too, the closest one if
none fits, as the app has asked since #91. In chapter 05, "Agregar un producto nuevo" now says to press "Todas" before
searching, because the name search keeps the chosen filter, and to look for the category before opening "Alta rápida",
because leaving it discards what was typed.

### 2026-12-23 — D45.4 closed: quick add starts with no category chosen

Closed on `rrondan/issue-72` (issue #72, no schema change). **Decided by the owner on 2026-12-21**: "Alta rápida" opens
with no category chosen, from a sale and from the catalog, and saving without one says "Elige una categoría.". Until
then it started on the first one, and a product that fitted none landed there with nothing saying so. In "Carga masiva"
only the first product starts empty: the next one keeps the category of the one before (2026-08-16 decision). Chapters
03 and 05 of the manual and task **q** of `docs/qa/user-manual.md` say it. An assistant with no category that fits
chooses the closest one, and the administrator corrects it on review (BR-114).

### 2026-12-22 — The void dialog of a tab payment covers a wrong amount or method, and a short drawer

On `rrondan/issue-89` (issue [#89](https://github.com/rrondan/licoreria_system/issues/89)), from the audit of #88. The
texts of D52.2, below, named only the wrong customer, and the short-drawer warning announced a difference that there is
only when the money is given back. **Decided by the owner on 2026-12-22**: "Si solo lo registraste mal (cliente, monto o
forma de pago), no devuelvas nada y registra el pago correcto.", for cash and for the other methods, and a warning that
says so (`CustomersStrings.voidPaymentCash`, `voidPaymentOther`, `voidOverdraw`). No rule changes. Chapter 09, its
screenshot `anular-pago.png` and task x of the QA sheet agree with it.

### 2026-12-21 — D52.2 closed: voiding a tab payment no longer always says to give the money back

Closed on `rrondan/issue-71` (issue [#71](https://github.com/rrondan/licoreria_system/issues/71)). The text told her to hand
back the money also when the payment was only recorded on the wrong customer. **Decided by the owner on 2026-12-21**: it now
says to give it back if the customer wants it, and to give nothing back and record the payment on who paid if it was the
wrong customer (`CustomersStrings.voidPaymentCash`, `voidPaymentOther`). No rule changes. Step 4 of "Anular un pago mal
registrado" in chapter 09, its screenshot `anular-pago.png` and task x of the QA sheet agree with it. That re-recording a
cash payment leaves no difference is still to be checked at the store, from 2026-12-27.

### 2026-12-21 — Chapter 14 of the manual shows its four sections

On `rrondan/issue-84`. `reportes-resumen.png` and `reportes-productos.png` were taken again, because the section pills
and "Exportar CSV" changed the top of the screen, and `reportes-pagos-y-horas.png` and `reportes-anuladas-y-salidas.png`
are new. All four are of November 2026, taken in the app with `SEED=history` in a window of 1366×768 at 150 %, saved at
2049×1152. None shows the notice of the export, whose path can hold the name of a Windows user.

### 2026-12-21 — Chapter 14 of the manual has its screenshots

"Resumen" and "Productos" of November 2026, taken in the app with `SEED=history` in a window of 1366×768 at 150 %,
saved at 2049×1152.

### 2026-12-21 — `SEED=history` is in the project commands of `CLAUDE.md`

The approved spec of the reports asks for it: the flag exists on `rrondan/issue-77` and the command list named only
`SEED=demo`. The screenshots of chapter 14 stayed open then; they are closed in the entry above.

### 2026-12-21 — Open question 13 closed: a sale with no cost is left out of the profit and the margin

Decided by the project owner (spec business-reports). The lines with no cost yet are in neither the gross profit nor
the margin, and the screen says how much was sold with no cost; with no line with a cost, both read "—". Counted as
cost 0 they would show a 100% margin while products still have no purchase. The same spec settles the reports
(BR-100, BR-101, BR-103), leaves the NRUS indicator out of this version, and builds them in two pull requests: first
"Reportes" with "Resumen" and "Productos" and the demo history behind `SEED=history`, on `rrondan/issue-77`.

### 2026-12-21 — D38.4, D46.3, D46.5 and D46.6 closed: the manual and the QA sheet corrected before the install

Closed on `rrondan/issue-69` (issue #69, documents only). Chapter 10 now creates the categories before "Carga masiva",
and chapter 05 no longer says that one comes chosen when there is none: on a new install the first save answered
"Elige una categoría.", checked in the app on an empty database. D38.4: chapter 01 says to press «Todas» before
searching the catalog, checked in the app on demo data (with «Cerveza» chosen, the inactive product was not listed).
D46.3: chapter 05 says that with a minimum of 0 «Bajo el mínimo» never shows. D46.5: chapter 07 says a withdrawal when
the amount was typed too high and a deposit when too low (item 11). D46.6: task n of the QA sheet accepts both ways.
D46.1 stays open.

### 2026-12-21 — D38.3 closed: going back while quick add saves no longer loses the product

Closed on `rrondan/issue-56` (issue #56, no schema change). While it saves, the back arrow and "Cancelar" wait for the
answer, and so do the open tab, the user menu's screens and "Cambiar usuario". A save that succeeds closes the page
with the product: it goes into the cart (the owner, 2026-12-17) or the catalog selects it and clears the search (the
owner, 2026-12-20). A save that fails keeps the form, with the error. This amends point 2 of D50.1 below: nothing is
asked while it saves, and only closing the program still goes ahead.

### 2026-12-20 — D50.1 and D50.2 closed: "Alta rápida" and "Carga masiva" ask before dropping what was typed

**Done on `rrondan/issue-55`** (issue #55, no schema change). Both pages register with the shell (`AsksBeforeLeaving`)
and listen to the program closing, as the product form does, so every way out asks when something is written: the back
arrow, "Cancelar" (quick add), "Salir" (bulk load), "Cambiar usuario", closing the program, the open "Catálogo" tab and
the user menu's screens. Over a sale, quick add answers to the open "Venta" tab instead.

1. **What counts as "written", decided by the owner on 2026-12-20**: the name, the price or the surcharge filled in, or a
   code that is not the one the page opened with. A code that came from a scan or a sale is not something she wrote, and
   neither are the category and "Permite frío" that bulk load carries over. Bulk load used the name alone before.
2. **While quick add saves, nothing is asked**, as before (D38.3): going back then is how she leaves while it answers.
3. Bulk load keeps its own question ("¿Salir de la carga masiva?"); quick add gets the product form's wording.
4. Chapter 05 of the manual and task **z** of `docs/qa/user-manual.md` say it. D50.4 (two questions on closing) stays
   open.

### 2026-12-19 — D52.4 closed: an earlier-day payment or sale says it can no longer be voided

Closed on `rrondan/issue-58-void-earlier-day-text` (issue #58). The refusal of BR-76 told her to close the session first, but a closed session does not let its payment or sale be voided either. Both texts now say it can no longer be voided (`CustomersStrings.voidPaymentEarlierDay`, `SalesStrings.cannotVoidEarlierDay`); the rule does not change. Chapters 04 and 09 of the manual quote the new texts. How such a payment is corrected stays open question 14.

### 2026-12-19 — The user manual's customers and tab chapters (D52 and question 14 opened)

**Decided by the owner on 2026-12-19**, on `docs/user-manual-customers-tab`, the third of the manual's four pull
requests (item 2 of the entry of 2026-12-18 on the cash, sale and voiding chapters).

1. **Two chapters**: 08, registering customers; 09, collecting the tab. Selling on the tab stays in chapter 03. Every
   step was done in the app on demo data, except the notices of a session left open from an earlier day, which need
   the clock of Windows moved: their texts come from the code.
2. **A balance in the customer's favour**: the manual says that it stays for their next purchase on the tab, that the
   program does not record giving it back yet, and to ask the administrator. Question 9 stays open.
3. **A payment recorded wrong and the session already closed, or open from an earlier day**: check the payments each day
   before closing; after it, tell the administrator. Recorded as question 14.
4. **The drawer**: the manual says only "guarda el efectivo en el cajón". How it opens with no sale is checked at the
   store, see "Next concrete step".
5. **Five screenshots, at 1.5 pixels for each one of the app**: `clientes.png`, a whole screen at 2049×1152, and
   `nuevo-cliente.png`, `deuda-anterior.png`, `cobrar-fiado.png` and `anular-pago.png`, dialogs cropped to their edges.
6. **The first-day try of chapters 08 and 09** was run once, by an agent that had only the manual and the app with new
   demo data: tasks u to y of `docs/qa/user-manual.md`. It finished all five, each on what the sheet expects. It found
   that chapter 09, read to the letter, had the money given back to the wrong customer; that a tab sale's Boleta was
   not said; and that where "Impresora" and "Cambiar usuario" are was hard to find. Each was answered in the manual.
   The agent did not try the corrected text again. A person has not tried these chapters yet.
7. **That a payment recorded on the wrong customer is voided without giving the money back is the manual's advice**,
   confirmed by the owner on 2026-12-19: the void and the right payment leave the expected cash where it was.

### 2026-12-19 — Pending work goes to GitHub Issues

**Decided by the owner on 2026-12-19.** The pending work that can be taken is an issue of the repository, so that there is
one list to choose from. The phases, the rules, the ADRs, the specs and the decisions stay here.

1. **The first ten are [#50](https://github.com/rrondan/licoreria_system/issues/50) to [#59](https://github.com/rrondan/licoreria_system/issues/59)**: the restocking panel, the
   timed case with the scanner, the store's checks, and the records D21, D25, D31, D38.3, D39, D50.1, D50.2 and D52.4 ([#58](https://github.com/rrondan/licoreria_system/issues/58), closed).
   The other open records have no issue yet.
2. **A record keeps its text here and links to its issue.** When the issue is closed, the record is closed here too, with
   its date and reason.
3. **The repository is public**: an issue never carries the store's data.

### 2026-12-20 — D53 closed: two corrections to chapter 09 of the manual

**Done on `rrondan/issue-64`** (issue #64), before the store install of 2026-12-27. Documents only.

1. **D53.1**: "Anular un pago mal registrado" says that the day ends at the store's cutoff hour, 05:00 by default, not at
   midnight, with the example of 00:20 and a payment of 23:30. The record named lines 38 and 106; the expression is also
   on lines 31 and 98, which the new sentence covers.
2. **D53.2**: the note on "Según el sistema hay … en caja" says the difference shows at the close only when the money
   was really given back. For a payment recorded on the wrong customer "Anular igual" is right too, and recording the
   right payment in cash leaves no difference.
3. **The wording of the other two points**: D52.4 now links to #58, and the "Next concrete step" paragraph about
   `phase-4/empties-to-supplier` says it was done (PR #43). Neither was deleted.

### 2026-12-19 — The bulk-load counter in the singular (D45.1 closed)

**Done on `fix/bulk-load-counter-singular`** (PR #49). After the first product, "Carga masiva" says "1 producto agregado en
esta sesión"; any other count keeps the plural. Same reason as D33 in the purchase: "1 productos" is wrong
Spanish. The two suggestions of its audit are answered by this entry and by the row's new wording.

### 2026-12-19 — What was left before the store install (D47, D49, D38.1, D48.3 and D50.3 closed, D50 opened)

**Done on `fix/before-store-install`, because the owner wants them in before the app is installed at the store.** No
schema change.

1. **D47: the dark bar asks before it drops what a page has half done.** "Cambiar usuario" asks about the purchase and
   the product form, one question after the other, and drops nothing until every answer is yes. Tapping the open
   "Catálogo" tab asks about the product form. So do two ways D47 did not name, taken by the owner the same day: the
   user menu's screens ("Usuarios", "Impresora", "Datos de la tienda", "Respaldo"), also from another tab, and the
   copies' warning. The pages register their question with the shell (`LeaveQuestions`). D47's candidate,
   `GoRoute.onExit`, does not fit: go_router 17.5.0 also runs it when another tab opens, and after the sign-out.
2. **The owner changed BR-115 and BR-114's text, and wrote the cart's rule in BR-111**, all on 2026-12-19. With
   products in the cart, "Cambiar usuario" asks «¿Descartar esta venta?»; empty, it does not.
3. **D49.1: while the product saves, no way out asks or leaves.** The check is in `mayLeave`, which all of them use.
4. **D48.3: what is typed in an open packaging dialog counts when the program closes.** "Volver" goes back to the
   dialog as it was. "Cancelar" in the dialog still asks nothing.
5. **D38.1: the sale's field takes the focus only when nothing covers the sale** (`isCovered`,
   `lib/core/navigation/is_covered.dart`). Closing the question gives it back.
6. **D49.2 to D49.4**: BR-114's test saves the form with only a packaging switched, the three texts say how a packaging
   is deactivated today, INV-01 names its "D46.2" tests, and the form's fixture keeps INV-04 and INV-05.
7. **ADR-0013 and ADR-0042 got a dated note each**, with the detail and no change of decision, as the owner asked.
   D48.4, the rule for amending an ADR, is still open.
8. **D50.3: closing the program with products in the cart asks the same as "Cambiar usuario"**, decided by the owner
   the same day and added to BR-111 and chapter 03. While the sale is being recorded the window stays. Seen in the app:
   from Venta, from another tab and over the checkout, with both answers.
9. **Seen in the app** with the demo data on 2026-12-19, through the `verify` driver: the cart's and the purchase's
   questions from another tab, both answers; the product form's on every way of item 1 except the copies' warning,
   which the demo does not show; and closing the window with the packaging dialog open. D38.1 and D49.1 last only while
   a save is being written, so they are covered by widget tests alone. Every test of items 1 to 5 was seen to fail
   without its fix.

**The audit of PR #47** (`75cbeb7`) was answered on the same branch the same day. The owner took its blocking problem
and suggestions 1, 3 and 4, counted suggestion 2 as solved with the first, and left the fifth as D51.

10. **The sale's field keeps the focus when something else is clicked** (`onTapOutside` in `SaleSearchField`). On Windows
    a click took it away and the route forgot it, so "Volver" on the cart's question left the next scan nowhere. A click
    on another field still moves the focus there.
11. **Tapping the open "Venta" tab over quick add goes back to the sale as the back arrow does**: `AppShell` pops a pushed
    screen. Before, the sale waited for its answer for good and could not charge. What was typed in quick add is
    dropped without asking, as with the arrow (D50.1), and a tap while it saves does what the arrow does (D38.3).
12. **Two short windows closed**: a packaging dialog that finishes closing no longer erases the watch of the next one,
    and a page that has gone while another one asks is not asked.
13. **Items 10 and 11 were seen in the app** with the demo data, through the `verify` driver: both failed before the fixes
    and passed after them, up to a sale recorded. The tests of items 10 to 12 were seen to fail without their fix.
14. **Compras' search field keeps the focus the same way**, added by the owner the same day: this branch made "Cambiar
    usuario" ask about the purchase too, so "Volver" lost the next scan there as well. Its test was seen to fail
    without the fix, and the app to lose the scan before it and take it after. A click on the document number, the
    packs or the cost of a line still moves the focus there. What is left of Compras' focus is in D31.

### 2026-12-18 — The product form before the store install (D46.4, D46.2 and D45.3 closed, D47 opened)

**Closed on `fix/product-form-before-install`, because the owner wants them in before the app is installed at the
store.** No schema change.

1. **D46.4 was a real defect, and is fixed.** Its test, written first as the owner asked ("D46.4, INV-01: should
   move the default to a packaging of smaller factor" in `catalog_local_data_source_test.dart`), failed as traced:
   moving the default from a «Jaba x12» to «Unidad» was refused by `idx_packaging_default` with SQLite's code 2067,
   and she read «Ese dato ya está registrado. Revisa si el producto o el código de barras ya existe.», which names
   neither the default nor the packaging. `CatalogLocalDataSource.saveProduct` now clears the stored default of every
   packaging the draft writes again as not default, in the same transaction and before any packaging is written.
   Only those rows are touched, so the outbox row of each is the one its own write adds.
2. **D46.2: the draft hands the default on, visibly**, the owner's option (a) of 2026-12-18. Once a stored
   packaging's active flag is drafted (D45.3), switching off the default leaves the draft with none, which
   `SaveProductUseCase` refuses (INV-01). `PackagingDefaultRule.successor` (`domain/usecases/`) now names the active
   packaging of smallest factor, and both callers read it: `ProductFormBloc`, against the draft, so the table shows
   the new default before «Guardar»; and `CatalogLocalDataSource.setPackagingActive`, against the rows, for quick
   add's reactivation. The use case still only validates. The bloc tests "D46.2, INV-01: …" pin the promotion and
   the save it sends, with one active default. This reverses item 3 of the decisions of 2026-08-16 ("the BLoC does
   not predict the promotion locally") on purpose: that item was about a second copy of the rule, and there is
   still one.
3. **`setPackagingActive` now writes an outbox row for the packaging it promotes.** Found while it was made to read
   the rule: only the packaging set aside had one, so a sync would never have learnt of the new default (ADR-0029).
   Tested by "ADR-0029: writes an outbox row for the packaging promoted to default, as well as for the one set aside".
4. **`SetPackagingActiveUseCase` was removed with its test.** The product form was its only caller; quick add calls
   the repository. Left in place, it would have been a public declaration with no call site.
5. **D45.3: nothing in "Editar producto" is stored before «Guardar», and leaving with a change asks first.** The
   owner's decision (b) of 2026-12-18: a stored packaging's active flag is drafted like every other field, and
   `ProductFormBloc` no longer takes every packaging flag and the default from the catalog stream once seeded (item 7
   says what it still takes). The state
   keeps what the form loaded (`stored`, `storedLinks`), and `hasUnsavedChanges` compares the draft with it, ignoring
   the `updatedAt` the packaging dialog stamps and an empty list of links. The back arrow and closing the program ask
   «¿Salir sin guardar? Se pierden los cambios de este producto.», with «Volver» and «Salir sin guardar», tested in
   `product_form_page_test.dart` (group "leaving with something unsaved — D45.3"). Chapter 05 was rewritten in the
   same change, and task s of `docs/qa/user-manual.md` tries it; no screenshot changes, since nothing on screen does
   until she leaves. "Cambiar usuario" and tapping the open «Catálogo» tab again still leave without asking: D47,
   left for its own change by the owner on 2026-12-18, and chapter 05 says so.
6. **Seen in the app** with the demo data on 2026-12-18, through the `verify` driver, on Cerveza Pilsen 355ml lata: the
   question and both answers after switching the six-pack off; no question with nothing changed; the six-pack made
   default, then switched off, with the dot moving to «Unidad» before «Guardar» and «Producto guardado.» after it; and the
   default moved from the six-pack back to «Unidad», D46.4's case, saved without «Ese dato ya está registrado».
7. **The audit of PR #46 found three blocking problems, all confirmed, answered on 2026-12-19.**
   - **Switching a packaging off and giving its factor to another in one edit was refused** by `idx_packaging_factor`
     (INV-03), as D46.4 was by the index of the default: since D45.3 both are written in the same save.
     `saveProduct` now switches off first. Two "INV-03: …" tests in `catalog_local_data_source_test.dart` failed
     before it with code 2067.
   - **«Guardar» undid a reactivation made in the sale while the form was open.** The form stays alive in its tab, and
     quick add can bring back one of its packagings. One she has not touched now follows its stored row; one she has
     touched stays hers, except for a flag she did not switch. Only the packagings of `stored` follow the stream, so a
     sale that moves the stock does not count as her change. `hasUnsavedChanges` compares by id, not by order.
   - **ADR-0038 §5 item 10 said the opposite.** ADR-0042 supersedes it, a new ADR and not an amendment by the owner's
     decision of 2026-12-19, who accepted its text the same day.

   Both fixes were seen in the app with the demo data on 2026-12-19, on Cerveza Pilsen 355ml lata: a «Pack x4» taking
   factor 6 while the six-pack was switched off, saved; and the six-pack reactivated from Venta with the form open,
   shown active on coming back, and still active after «Guardar». The three suggestions are D48.

### 2026-12-18 — The user manual's catalog, stocktake and exits chapters (D44 closed, D45 opened)

**Decided by the owner on 2026-12-18**, on `docs/user-manual-catalog-stock`, the second of the manual's four pull
requests (item 2 of the entry below).

1. **D44 is recorded and closed in this branch's first commit**, before any of its screenshots is taken, so that the
   rule they follow already says 2049×1152. Its five suggestions came from the audit of #44 and were left for after
   that merge. Each one's fix is in its row. The S/ 5.00 sentence was checked against `callsForBoleta`, the button
   labels against `boleta_fields.dart`, and the rows of the close against `cash_summary.dart`.
2. **Three chapters, in the order the owner named them**: 05, the catalog; 06, counting stock; 07, stock exits. Item 2
   of the entry below listed them the other way round. The catalog goes first because the other two start from a
   product chosen in it. Chapter 05 covers searching and the marks, adding a product, changing it and its packagings
   with their returnables, reviewing what the assistant added, deactivating, categories and the bulk load. Every step
   was done in the app on demo data before it was written.
3. **Four screenshots, at 1.5 pixels for each one of the app**: `catalogo.png` and `editar-producto.png`, whole
   screens at 2049×1152, and `contar-stock.png` (611×370) and `registrar-salida.png` (611×626), dialogs cropped to
   their edges. A dialog's crop is the bounding box of its pure white, since the app dims everything behind it.
   **Item 4 of the entry below no longer held on this machine**: a PowerShell process that is not DPI-aware, asking
   for a client of 1366×768, gave shots of 2050×1153. The window was sized instead by a per-monitor DPI-aware process
   to a client of 2049×1152 physical pixels, and every shot then came out at 2049×1152.
4. **The first-day try of chapters 05 to 07** was run once, by an agent that had only the manual and the app with
   new demo data: tasks l to r of `docs/qa/user-manual.md`. It finished all seven, each on what the sheet expects.
   It found that the assistant's quick add says nothing when no category fits (D45.4); that the paid external
   withdrawal does not say before saving that the cash must be open; that a broken returnable beer may seem to need
   an exit of its bottle too; that changing user is not said where the review needs it; that a pack going out is
   not said in units; and that two refusals were quoted in part. Each was answered in the manual, and task n now gives
   the float. The agent did not try the corrected text again; the sentences added were checked against the app, its
   code or BR-32. A person has not tried chapters 05 to 07 yet.
5. **What chapter 07 says about a broken full returnable beer comes from BR-32**, not from a new rule: a returnable's
   stock counts the empties on hand, so the exit is of the beer only. Its advice for a wrong exit (a count for the
   stock, a withdrawal or a deposit for the cash) follows BR-62; the deposit, for an amount typed too low, is the
   same advice as chapter 02's, which item 6 of the entry below leaves for the owner to confirm. **Confirmed by the
   owner on 2026-12-18**, on the audit of #45: see item 7.
6. **D45 records five screen details** found while writing and in the try, and D25 was seen on screen with different
   data for the first time. No code changes on this branch. **The owner decided on 2026-12-18 that D45.3, the product
   form dropping unsaved changes without asking, is fixed before the app is installed at the store**, as D38.1 is.
   **On the audit of #45 the owner decided how**: a stored packaging's "Presentación activa", which today is written
   as soon as "Guardar presentación" is pressed, moves into the draft, so that nothing is stored until "Guardar".
   Chapter 05 describes the app as it is until that fix, which rewrites it.
7. **Correcting the cash with a deposit or a withdrawal is the owner's advice, not only the manual's**: confirmed on
   2026-12-18, on the audit of #45, as decided on #44. A wrong opening float is corrected with a deposit or a
   withdrawal for the difference, a wrong withdrawal or deposit with the opposite one, and a wrong amount collected
   on a stock exit with a withdrawal if it was too high or a deposit if it was too low, each with its reason (BR-73).
   Item 11 of the undecided rules in `docs/domain/02-business-rules.md` records the exit's half as decided; how the
   exit itself is undone stays open there. This closes item 6 of the entry below and item 5's open half.

### 2026-12-18 — The user manual's cash, sale and voiding chapters (D42 closed)

**Decided by the owner on 2026-12-18**, on `docs/user-manual-sales-and-cash`, before writing.

1. **D42: `compra-completa.png` was taken again** in the app with the demo data, laid out at 1366×768, as the record
   asked. It now shows "Botella 650ml retornable" above "Jaba plástica x12", the order since `cf88685`. Everything
   else is the purchase it showed before: Factura F001-000123, Distribuidora Demo SAC, two "Jaba x12" at S/ 42.00
   and four "Six-pack" at S/ 18.00, each set to "Compra y venta" in that throwaway data first. The dark bar now says
   "Caja abierta · hoy". **It is 2049×1152 again, 1.5 pixels for each one of the app**, which is what
   `tool/src/manual.dart` assumes when it sizes an image to two thirds of its width; the one taken on 2026-12-17
   had been scaled down to 1366×768, so the PDF printed it a third smaller than the screen it shows.
2. **The manual grows in four documentation-only pull requests**, in the order of the store's day. This one adds
   chapter 02, opening and closing the cash; 03, selling and taking payment; and 04, voiding a sale and the Boleta
   from Ventas, which the owner moved here from the third pull request because both roles use them at the counter
   every day. The second adds the stock exits, the stocktake and the catalog. The third adds customers and the tab.
   The fourth adds users and PIN (with recovering the PIN), the printer, the store's data and the backup. **The
   first run stays in `docs/product/05-installing.md`**, not in the manual: whoever installs the app does it. The
   cash before the sale, as 02 and 03, follows the day.
3. **Every new spec names its manual page in "Done when"**, a rule added to `CLAUDE.md`. A spec with no change on
   screen says "no manual page", so that leaving the manual out is a decision.
4. **Screenshots keep 1.5 pixels for each one of the app.** The app is laid out at 1366×768 and the driver's shot,
   2049×1152, is used as is for a whole screen; a dialog is cut to its own edges at the same density, as the three
   crops of chapter 01 are. The window is sized from outside the app with win32's `SetWindowPos`, by a PowerShell
   process that is not DPI-aware, so the size it asks for is the app's logical size.
5. **The first-day try of chapters 02 to 04** was run once, by an agent that had only the manual and the app with
   new demo data: tasks e to k of `docs/qa/user-manual.md`, as Asistente Demo. It finished all seven, each on what
   the sheet expects. It found D40 on screen (the empties' dialog showed the crate first, where the screenshot
   shows the bottle first), and that the mixed payment did not say where the cursor starts or what the fill button
   fills; that the close's right side can be empty; that a voided sale stays in "Ventas en efectivo"; that the
   Boleta's empty boxes show a grey example; and four smaller omissions. Each was answered in the manual. The agent
   did not try the corrected text again; the sentences added were checked against the app or its code. A person has
   not tried chapters 02 to 04 yet.
6. **Two pieces of advice in chapter 02 are the manual's, not a rule of the app**, and are for the owner to confirm:
   a wrong opening float is corrected with a deposit or a withdrawal for the difference, and a wrong withdrawal or
   deposit with the opposite one for the same amount, each with its reason. The app has no way to change either.
   **Confirmed by the owner on 2026-12-18**, on the audit of #45: see item 7 of the entry above.

### 2026-12-17 — The QA of the empties handed to the supplier, and what it left (D33 closed)

**Decided by the owner after the QA run at `471b6e0`** (11 cases passed, C10 unproven), before the pull request of
`phase-4/empties-to-supplier`.

1. **D33: a purchase of one line asks "¿Descartar esta compra? Se pierde su línea."**, and one of two or more keeps
   "Se pierden sus {n} líneas." It closes here because the record said "in the next change to Compras", and this
   branch is one. `docs/specs/merchandise-intake.md` gains the singular text in its table, and step 2 of C10 of
   `docs/qa/merchandise-intake.md` expects it.
2. **A row's refusal or stock warning takes one line under the row**, aligned to end under its field, not the
   field's helper text. As the helper it was as narrow as the field, so "No puedes entregar más de 60." took three
   lines at 1366×768 (C4 of the QA), and every line was taken from the lines above the section, which C10 showed
   at about two of eight. With up to three rows the section has no height cap, so three rows with long messages
   would have squeezed them further. The texts and the spec are unchanged; the choice is in
   `docs/specs/empties-to-supplier.screens.md`, and a widget test at 1366×768 holds each message to one line.
3. **The designs are not updated from this step's screen choices yet: D39.** They wait for the end of Phase 4, with
   the suppliers' and the stock exits', which have no record of it either.
4. **"Descartar compra" leaving the keyboard off the search field stays in D31**, which already records it and is
   decided with the barcode scanner in hand, on 2026-12-27, together with the supplier's picker and the catalog's
   two dialogs. Fixing this one alone would split that decision.
5. **Links created at the same instant follow the returnable's name.** Taking the manual's screenshot showed
   "Jaba plástica x12" above "Botella 650ml retornable", where the QA had shown them the other way round. Both
   links of each seeded jaba share `created_at`, so `ORDER BY l.created_at, l.id` fell to their ids, and UUID v7s
   of one millisecond are not in order: C2 could fail on a new seed. One save in the catalog links them the same
   way. The owner chose to keep R1's order by creation and break the tie by the returnable's name, which keeps C2
   as written; R1 says so now, with a test against a real database that failed before the fix. The sale reads the
   links with the same order: D40.

### 2026-12-17 — The empties handed to the supplier: twelve questions answered (item 10 of "Rules not yet decided" closed)

**Closed, because nothing ever took the empties out of stock**: every customer exchange brings empties in (BR-32),
and the distributor takes them back when it brings full crates, but a purchase recorded the contents only, so the
stock of "Botella 650ml retornable" and "Jaba plástica x12" only grew and stopped meaning anything. The project owner
approved `docs/specs/empties-to-supplier.md` on 2026-12-17, step 4 of Phase 4, written on
`phase-4/empties-to-supplier`. No migration: `stock_movements` takes a signed `purchase` movement since v1.

1. **Where she writes them: once per returnable type, summed over the lines**, in a section of the purchase,
   "Envases entregados al proveedor". She hands the distributor a stack of crates, not crates per brand; the sale
   counts per line because each customer's line is charged apart, and the purchase charges nothing for them.
2. **Each count starts at what the lines carry and follows them** until she types, with "No entregué ninguno" to set
   0 and "Entregué todos" to follow again. Handing them all is the usual case: starting at 0 would leave the stock of
   empties high every time she forgets.
3. **Never more than the lines carry**, as the sale's exchange (BR-33): a count over it is refused and the purchase
   waits until it is fixed. Handing extra empties for money is the supplier refunding deposits, which moves cash: it
   is item 13 of "Rules not yet decided".
4. **An empty that leaves is a `purchase` movement with a negative quantity**, referenced to the purchase, with no
   cost, and no average cost is recomputed for it. The schema has no other type for it, and it mirrors the sale,
   whose empties come in as `sale` movements with a positive quantity.
5. **More empties than the stock says there are warns and is allowed**, as a sale is (BR-23): the empties did leave,
   and a negative stock says some came in unrecorded. **Only a count above 0 warns**, as the stock exit does: a count
   of 0 takes nothing out, and a warning on it would show on every purchase while that stock stays negative. This
   one was decided when the first build stopped on it.
6. **An inactive returnable moves all the same**: the stock counts what is in the store, and they left.
7. **The authorized assistant writes the counts too**: they are part of the purchase the administrator authorized
   (BR-115).
8. **The deposits the supplier charges for empties not handed are not recorded in this step**: she types the cost
   per pack without the deposit and pays the deposit as she pays the rest. There is no column for it, and a deposit
   mixed into the cost per pack would raise the average cost (BR-61). It is item 12 of "Rules not yet decided".
9. **The name**: "envases entregados al proveedor" is **Returnables handed to the supplier**, `HandedReturnable` for
   one row and `RecordedPurchase.handedReturnables` for the summary. "Exchange" is the customer's, and the glossary is
   the naming authority; the entry is in `docs/product/02-glossary.md`.
10. **Each line's "Quitar" and "Descartar compra" stay in the Tab order** on the way from the last cost to the counts
    and to "Registrar compra"; only the section's two buttons leave it, as the exchange dialog's do. Taking them out
    would stop a line from being removed, or the purchase from being discarded, by keyboard. Decided when the first
    build stopped on it.
11. **The manual's `compra-completa.png` is taken again after the build, in the app**, with the demo data at
    1366×768, as the other three, before the pull request; the build writes the text. A rendered test image would
    not match the other screenshots' fonts and size. Decided when the first build stopped on it.
12. **A screen detail the spec does not decide** follows a design, or the closest screen of the app, the sale's
    exchange dialog here, and the builder lists every such choice as an assumption for the owner to check; one that
    changes what a user can do, the data or a business rule is a question for the owner.

The rules are written into BR-32 and "Rules not yet decided" (item 10 struck through and decided, items 12 and 13
added) in `docs/domain/02-business-rules.md`, `stock_movements` in `01-data-model.md`, the glossary, F5, the user
manual of merchandise intake, and `docs/qa/empties-to-supplier.md`. `docs/specs/merchandise-intake.md` keeps the
requirement and the decision this replaces, each marked as replaced. The twelve questions, with their reasons, are
in the spec's "Decisions".

### 2026-12-17 — The audit of PR #40, and three defects before step 4 (D35, D34.1, D34.2 and D37.3 closed)

**Closed on `fix/before-phase-4-step-4`, because the owner wanted them in before step 4 of Phase 4.** No schema change.

1. **D35: closing the program with a half-written purchase asks first**, the same as discarding it. The owner's
   decision: typing the lines again takes time, and a window is easy to close by mistake. It is R39 and P30 of
   `docs/specs/merchandise-intake.md`. "Cambiar usuario" still discards it without asking (BR-115).
2. **D34.1: "Tipo de salida" is disabled while the exit saves**, so the answer closes the dialog and not its list. It had
   to be fixed before the app is installed at the store.
3. **D37.3: a product just created comes back selected**, with the search and the chip cleared, since either could hide
   it. It covers "Nuevo producto" and the unknown code; "Carga masiva" creates many and leaves the selection alone.
4. **The seven suggestions of the audit of PR #40 hold, and all are taken.** The manual says to look for a product by
   name before creating it, and quotes the cost notice that the app really shows. Its tool prints with Edge when there is
   no Chrome, refuses the Markdown it used to let through, and keeps a tall screenshot in proportion. The exception
   to English names the manual and the sheet of tasks wherever it is written, and the open debts are counted again, which
   closes D34.2.

### 2026-12-17 — The stock exits: thirteen questions answered

**Closed, because merchandise that left without a sale could only be counted away**: the stock ended up right and the
cause was lost, so nobody could tell a broken bottle from one that was drunk or one that is missing. The project
owner approved `docs/specs/stock-adjustments.md` on 2026-12-17, step 3 of Phase 4, written on
`phase-4/stock-adjustments`. No migration: both movement tables accept these types since v1.

1. **Who and where: the administrator only, from the product in the catalog**, with "Registrar salida" beside
   "Contar", one product at a time. An exit can hide a shortfall, as a count can, and `stock_movements` has no user:
   letting the assistant record one would need a migration to say who did it. The pane's buttons go in two rows, a
   dated amendment of ADR-0038.
2. **What: shrinkage, own use and external withdrawal**, with no manual adjustment, since the count already is the
   adjustment (BR-65). The three together are a "salida de stock", `StockExit`, in the glossary and the lexicon.
3. **How much: units only, and active products only**, as the count. **More than there is warns and is allowed**, as a
   sale is (BR-23).
4. **The money of an external withdrawal is cash, optional, and needs today's open session**; with nothing paid, no
   session is needed. Only cash enters the drawer (BR-71), and a cash movement belongs to a session. It has a line of
   its own in Caja and on the closing summary.
5. **Each exit keeps the product's average cost of that moment.** Not stored now, what the losses cost could never be
   known later, and a report never reads today's cost for something past (BR-104).
6. **An exit recorded wrong is not voided yet**: voiding needs a list of exits to void from. A count corrects the
   stock, and a withdrawal in Caja the cash. It is item 11 of "Rules not yet decided".
7. **The empties handed to the supplier are a step of their own, right after this one, on the purchase**: they leave
   when the purchase arrives, not as a loose exit. This closes what "Phase 4, in steps" had still to place. How the
   purchase records them stays open, as item 10 of "Rules not yet decided".
8. **The count's dialog is fixed with the exit's.** Another operation of the catalog that ended during a save, such as
   a barcode lookup, could close it as if it had saved, or drop a refusal. Both dialogs wait for the same state, so one
   fix covers the two.
9. **A screen detail the spec does not decide** follows a design, or the closest screen of the app, and the builder
   lists every such choice as an assumption for the owner to check; one that changes what a user can do, the data or a
   business rule is a question for the owner.
10. **What the audit of PR #38 left goes in with this step**, since a change to that pull request would have needed
    another audit. It found nothing blocking and made seven suggestions, and all hold. Three are taken here: the
    uniqueness of the suppliers is an invariant, **INV-26**, checked in code and named by its two tests; BR-110's list
    names registering and editing a supplier; and "Next concrete step" says that the suppliers' QA ran before the
    merge. The other four are D32.

The rules are written into BR-62, BR-63, BR-74 and BR-110, `stock_movements` in `01-data-model.md`, F8, and "Closing
summary layout" in `docs/hardware/escpos-printer.md`. The thirteen questions, with their reasons, are in the spec's
"Decisions".

### 2026-12-16 — The suppliers: seven questions answered (D3 closed)

**Closed, because a purchase did not say who sold it**: every purchase stored `supplier_id` NULL, since nothing
created a supplier, and `suppliers` was the one table with no rule of its own (D3). The project owner approved
`docs/specs/suppliers.md` on 2026-12-16, step 2 of Phase 4, written on `phase-4/suppliers`. No migration: the
table exists since v1, and no store database holds a row of it.

1. **BR-127 is the rule D3 asked for**: the administrator registers and edits the suppliers, no two not deleted
   share a name or a RUC, the supplier is optional on a purchase and never carried to the next, and none is deleted
   yet. Written into `docs/domain/02-business-rules.md` §17; BR-119 gains the supplier's name, phone and note, and
   `01-data-model.md` §3 points to BR-127. D3 is closed under "Debt taken on purpose", struck through with its text
   kept.
2. **Where they are kept: inside Compras.** The picker "Proveedor" on the purchase, "Nuevo proveedor" beside it, and
   "Proveedores" in the purchase's title row, which opens the sub-screen `/purchases/suppliers`. Not a seventh tab,
   since only a purchase uses them and the bar holds six at 1366×768 (ADR-0038), and not the user menu. Written
   into ADR-0013 as a dated amendment for the sixth tab, Compras, and its sub-screen, which takes suggestion 4 of
   the audit of PR #37.
3. **Who: the administrator only creates and edits**; the authorized assistant chooses among the suppliers there
   are; **the supplier is optional**, and every purchase starts with "Sin proveedor", so a missing supplier never
   holds up the assistant's authorized purchase (BR-113, BR-115).
4. **BR-122 checks a supplier's RUC when one is typed**; an empty RUC is accepted. The demo's `00000000000`, which
   fails the check digit, became `20000000001`, fictional and valid (`docs/domain/03-test-data.md`); a demo database
   created before keeps the old one until it is created again. The store's seeded RUC, which fails it too, is the
   store's and was left.
5. **Two suppliers with the same name or RUC are both refused**, among those not deleted, the name compared
   ignoring case, accents and the spaces around it: two equal names cannot be told apart in the picker, and one RUC
   is one taxpayer.
6. **No deleting or deactivating a supplier in this step**: the table has no `is_active`, and no rule says what a
   deleted supplier's purchases show. A misspelled one is corrected with "Editar".
7. **A screen detail the spec does not decide** follows a design, or the closest screen of the app, and the builder
   lists every such choice as an assumption for the owner to check; one that changes what a user can do, the data
   or a business rule is a question for the owner.

The same step brought this file up to date after step 1 was merged (PR #37, `f0443fb`), recorded that step's timed
QA case as waiting for the barcode scanner, and opened D30 for the factory for tests that the audit of PR #37 found
public in `lib/`.

### 2026-12-16 — Merchandise intake: twenty-nine questions answered (open question 12 closed)

**Closed, because a purchase after a stocktake would have averaged its cost with the counted stock's 0**: 100 units
counted and 10 bought at S/ 3.00 give S/ 0.27, and every product of the store starts with counted stock. The project
owner decided, on `phase-4/merchandise-intake`, every question as recommended:

1. **An average cost of 0 means "no cost yet"** (open question 12). The purchase sets its own cost, as BR-61 already
   does for stock of zero or less. No migration. A product whose cost is 0 because everything bought so far came
   free (a *bonificación*, typed as S/ 0.00) falls in the same case, so the next paid purchase takes its own cost; a
   free purchase over a cost above 0 is averaged and lowers it. The alternatives added work on go-live day (a cost
   on the first count) or a column. Written into BR-61, §7 of `01-data-model.md` and INV-20.

The other twenty-eight — the rounding, the warning before and after, the Compras tab and the assistant's
authorization, the document, what a purchase refuses, the empties handed to the supplier, correcting a purchase
recorded wrong, the "Producto" label over each line's name, the one earlier blocker of `/review-architecture` the
branch accepts (D29), the three gaps its first QA run found (Enter in a line's "Empaques" goes to its "Costo por
empaque", a wrong PIN leaves the authorization's field empty with the keyboard still in it, and every error on a
line is read whole at 1366×768), the two its second QA run found (the packaging picker shows when it has the
keyboard, and choosing a packaging takes the keyboard to that line's "Empaques"), and the rest — are in
`docs/specs/merchandise-intake.md`, "Decisions", with their reasons. The ones that change a rule are written into
BR-61, BR-66, BR-115 and BR-119; the two left open are items 9 and 10 of "Rules not yet decided". A sale of a
product with no cost yet is open question 13. The count said twenty-two until the "Producto" label and D29 were
decided the same day, while it was built, then twenty-four until the first QA run's three were decided the same day,
before it was merged, then twenty-seven until the second QA run's two were decided the same day. The first QA run
found the "Empaques" error drawn cut as "Escribe cuántos empaques l…"; the field is now as wide as the cost, so the
error reads in two lines. It also found the two keyboard gaps. Enter in a line's "Empaques" now asks for that line's
"Costo por empaque" itself, since `TextInputAction.next` alone left the keyboard nowhere on Windows; and after a
wrong PIN the authorization's field takes the keyboard back once it is enabled again, after the frame, where before
it asked while still disabled and was refused. A page test pins each. The second QA run found that the packaging
picker showed no sign of the keyboard, so adding a product again with no packaging chosen sent the keyboard there
unseen, and that choosing a packaging left the keyboard on the picker. The picker's decorator now takes the picker's
focus state, as `DropdownButtonFormField` does, so it draws the theme's focus border; and choosing a packaging, by
mouse or by keyboard, asks for that line's "Empaques" after the frame, keeping the packs already typed. A page test
pins each.

With the assistant's authorization written, the BR-115 item that the users and PIN slice left under "What is
half-finished" — "Purchases do not exist yet, so neither does the administrator's PIN typed on the spot." — is
closed there, struck through with its text kept.

### 2026-12-16 — D28 closed: the three suggestions of the audit of PR #32

**Closed, because the stocktake is how the opening quantities are typed at the store, and a count must not land on
a product that is not there to sell.** Taken in Phase 3, as the developer decided on 2026-12-15, on
`phase-3/stocktake-audit-follow-up`, one commit each. Each test failed before its fix, for the reason the audit gave:

1. **D28.1**: `CatalogLocalDataSource.recordStocktake` refuses an inactive product inside the transaction, with
   `AppError.business` (`BR-65`) and "No se puede contar un producto inactivo." Before, the count was recorded.
2. **D28.3**: it reads the product with `deletedAt IS NULL` and `getSingleOrNull()`, and refuses a deleted or unknown
   one with "No se encontró el producto.", as `packagingNotFound` does for a packaging. Before, a deleted product was
   counted, and an unknown id ended as an unexpected error with the general message.
3. **D28.2**: `CatalogEvent.stocktakeSubmitted` carries the name the dialog showed, and the notice takes it from
   there. Before, `singleWhere` over the loaded list threw when the product had left it, and the dialog waited for
   an answer that never came.

The two messages were approved by the developer on 2026-12-16. No screen reaches any of the three today: the button
is hidden for inactive products, and deleted ones are not listed.

**The audit of PR #36, on `f39c909`, found nothing blocking.** Its three suggestions held and were taken on the same
branch, as the developer decided: the debt introduction said "six opened since" and named five; a page test now
saves a count, checks the product id and finds the name in the notice, since the event takes two strings in a row;
and BR-65 says that only active products are counted, which was decided on 2026-12-14 and written only here.

### 2026-12-16 — The audit of PR #35: a copy sent to the stick is dated when it was made

**The audit of PR #35 blocked on one finding, B1, and it held: D23.7 opened it.** While no copy can be made on the
PC, the retry D23.7 added sends the stick the newest copy there is, which can be days old, and `copyToUsb` saved it
as a USB copy made now. "Respaldo" showed today under "Última copia en USB", and the 7 days of BR-125 counted again
from today, while the stick held nothing newer than that old copy.

**Decided: the old copy is still sent, since it is the newest there is, and what is saved is when it was made.**
`BackupFilesDataSource.copyNewestTo` answers the `takenAt` of the copy it sent, and that is what
`saveLastUsbCopy` keeps. After "Copiar a USB" or an automatic copy, the copy was just made, and nothing a person
sees changes. Its test, in the repository, has a copy of 8 days ago: `lastUsbCopyAt` is that day and the notice is
on. It failed before the fix, saving now.

Its three suggestions held:

1. **D23.7 does not cover a failure to read the cutoff**: the copy to the stick needs the business day to choose the
   copy and to delete the old ones, and naming them by calendar date would go against ADR-0030. Recorded as D23.11
   instead of redesigned. D23.7 holds for the other failures: whether there is data, and the last close. Not for the
   folder of copies, which this said too until the second audit of PR #35 found that the retry lists the same folder:
   D23.11 holds it as well.
2. The comment in `makeCopy` gave a reason that is not so. It now gives BR-125's: a failure stays until a copy
   works.
3. Two tests of D23.7 set up something other than what they said: the retry while the copy here fails now has a
   copy from yesterday, and the test that sends nothing to the stick says that no stick copy is missing there.

**The second audit of PR #35, on `53d1c01`, found nothing blocking.** Its three suggestions held and were taken on
the same branch, as the developer decided, though they could have waited: D23.11 holds the folder of copies too; the
D23 introduction names the audit of PR #27 where it reads "that audit"; and the old-copy test makes the stick fail
first, so that it checks the failure is cleared. The count of open debt, which had stayed at eleven since D20, was
corrected to seventeen in the same commit.

### 2026-12-15 — D23.7 and D23.8 closed: the first two suggestions of the second audit of PR #28

**Closed, because the copies are what the store falls back on, and these two left a stick without its copy or the
dark bar saying a failure that was over.** Taken before the first installation at the store, on
`phase-3/backup-second-audit-follow-up`, one commit each. Each test failed before its fix, for the reason the audit
gave:

1. **D23.7**: `AutomaticBackup._copyIfDue` tries the stick again also when whether a copy is due cannot be read, and
   when the copy on the PC fails. The stick gets the newest copy there is, as BR-124's hourly retry asks.
2. **D23.8**: a copy that works clears `_scheduleFailure` too, so "Copiar ahora" takes the notice off the dark bar at
   once instead of at the next check.

D23.9 and D23.10, the other two suggestions of that audit, stay as debt.

Amended 2026-12-16 by the audit of PR #35: the copy D23.7 sends is dated when it was made, and D23.7 does not cover a
failure to read the cutoff (D23.11). See the entry of that day.

### 2026-12-15 — D26 closed: the four suggestions of the second audit of PR #31

**Closed, because what is installed at the store on the trip of 2026-12-27 has to open every time, and its test has
to notice when it does not.** Taken in Phase 3, as the developer decided on 2026-12-14, on
`phase-3/installer-second-audit-follow-up`, one commit each:

1. **D26.1**: `Stop-App` in `installer/test.ps1` fails when a `logs\app.log*` holds `Uncaught error`, apart from
   the comparison of the data. Checked by running the script's own functions against a fake log, with and without
   that line: two of four cases failed before, none after. The whole script runs in CI, on the real installer.
2. **D26.2**: when the window a start saw goes away within its 500 ms, `IsOnlyInstance` waits up to 10 s again
   for the process to end. A window that stays up longer than that still ends the start, as before.
   It has no unit test: it is the C++ runner. Checked with release builds on a throwaway data folder, closing and
   opening again at once: with a delay of 1.5 s added at exit, and never committed, 10 of 10 reopenings were lost
   before and 0 of 30 after; without it, 0 of 30. A second start with the app open still ends by itself, in about
   0.6 s, and leaves the first one open (10 of 10).
3. **D26.3**: `test/main_test.dart` takes a database with a `user_version` above the code's through `launch()`, and
   expects a `NewerDatabaseException` in the window. It passes today; with the refusal in `database_opener.dart`
   taken out, it fails.
4. **D26.4**: the backup test's comment says that drift does not refuse to downgrade, and its NUL byte is written
   as `\x00`, so Git shows its diffs again.

### 2026-12-15 — The audit of PR #32: nothing blocking, three suggestions left as debt

The three hold, and no screen reaches any of them today. They are D28, to take in Phase 3. The stocktake's 13 QA
cases (`docs/qa/stocktake.md`) passed on the app before the audit.

### 2026-12-14 — The stocktake comes to Phase 3 (open question 11 closed)

**Closed, because no screen added stock**: without one, every product of the store starts at 0 and goes negative
as it is sold, and the second pass of `opening_stock` that Phase 3 asks for cannot be recorded. The stocktake of
F8 is small and covers both needs until Phase 4: the first count when the store goes live, and a correction
whenever the shelf and the screen disagree. The project owner decided, on `phase-3/stocktake`:

1. **Only the administrator counts**, because a count can hide a shortfall (BR-62). It uses the catalog's
   permission, `editCatalog`, rather than a new one.
2. **A product's first count is `opening_stock`, later ones `adjustment`**, so the first count is never confused
   with a later correction (BR-65).
3. **A "Contar" button in the catalog's detail pane.** F8's screen of a whole category, one field per product,
   is left out.
4. **Only active products.** An inactive one is counted after reactivating it.
5. **A limit of 99,999 units** for one count.
6. **The roadmap moves the stocktake to Phase 3.** Intake, shrinkage, own use, external withdrawal and the
   restocking panel stay in Phase 4.

The cost of the counted stock is open question 12.

### 2026-12-14 — BR-114's review side in the catalog

**Closed, because the administrator had no way to know which products the assistant had created**, and could
keep a wrong price or category. On `catalog/pending-review`: the "Por revisar" label in the table and the pane,
and the "Por revisar" filter. A QA run in the app at 1366×768, with screenshots of the label and the filter bar,
passed 9 of its 10 cases and failed none; C8, a saved product still in view, was not run as written, and a test
covers it. The audit of PR #30 then changed what stays selected when a write hides a product, which that run did
not see. The owner then walked the branch in the running app with the demo seed, the same day, and found nothing to fix;
the missing way to add stock that the walkthrough brought up is open question 11. While it was built, the owner decided:

1. **After a save, a product still in view stays selected.** The first one left is selected only when the saved
   product leaves the list.
2. **The pills sit closer together**, `AppSpacing.xs` to `xxs`, in the table and the pane, so an inactive
   pending "Permite frío" product is read whole at 1366×768. The space between their lines went from `xxs` to
   `xxxs` for the same reason, so that two lines fit in a row; that one was taken while building, not by the owner.

### 2026-12-13 — The backup: seven questions answered before writing it

The rules are in BR-123 to BR-126 and the design in ADR-0041. The developer decided:

1. **It copies by itself** when the cash session closes, and when the last copy is of an earlier day.
2. **One copy per day, the last 14 days.**
3. **The stick starts with the button.** From then on, if it is connected, each automatic copy goes there too.
4. **After 7 days with no copy on a stick, the dark bar says so**, to the assistant too.
5. **"Respaldo" is the administrator's.** The automatic copies are made whoever is signed in.
6. **A copy is put back by hand for now**, with a guide (`docs/product/04-restoring-a-backup.md`) and a test
   that opens a copy and finds the same data. A button may come later.
7. **The copy is not encrypted.** The screen says to keep the stick somewhere safe.

### 2026-12-14 — The installer: what was decided before writing it

The developer decided, with the plan: the app is called **"Licorería"** where she sees it; it installs **for one
Windows user**, with no administrator password; the pilot's version is **0.9.0**, and 1.0.0 waits for the end of
Phase 3; and the app gets an icon of its own. The reasons are in the notes of ADR-0031, and the steps for the
store in `docs/product/05-installing.md`.

Found on the way: the app would not have opened on a PC without the Visual C++ runtime, and opening it twice would
have sent the same pending prints twice. Both are fixed on `phase-3/installer`.

**Checked on 2026-12-14** in Windows Sandbox, a clean Windows 11 without that runtime: `installer/test.ps1` passed
whole, and the windows of the installer were looked at one by one. Not checked: the SmartScreen warning, an update
that changes the database, and Windows 10.

### 2026-12-14 — The audit of PR #29: nothing blocking, three of four suggestions taken after the merge

- **S1, fixed.** Uninstalling and then running an older installer left an older app on a newer database, and drift
  wrote the lower version in it. The app now refuses to open it and changes nothing (note in ADR-0025). **It has to
  be in the first version the store gets**: a later one cannot protect an older one.
- **S2, fixed.** A start right after closing opened nothing, 9 of 24 times in the first 165 ms. Now 0 of 60.
- **S3, fixed.** `installer/test.ps1` starts the app twice, reopens it right after closing, and checks that the
  preferences survive an update. It passed whole in Windows Sandbox, and its new step fails with the installer of
  PR #29.
- **S4, not taken.** Inno Setup is not pinned in CI: CI installs and tests the same file that it publishes,
  whatever Inno Setup 6 built it.

**Found while checking S1, and fixed**: a start that failed left the app running with no window. Since it opens
only once, later double clicks did nothing until the process was killed. The log had no trace of it either,
because the logger was created after the database. Now a window says so.

### 2026-12-14 — The second audit of PR #28: nothing blocking, four suggestions left as debt

Three of the four hold and the other holds in part. They are D23.7 to D23.10. None loses a copy, and the installer
has a date.

### 2026-12-14 — The audit of PR #28: one blocking finding and three suggestions

- **B1, fixed.** "No se pudo leer la carpeta" did not go away when the next good read equalled the one before the
  failure: `distinct` dropped it. S4 of PR #27 brought the notice, and its test gave the bloc a stream that skips
  the repository. The test is now in the repository.
- **S2, the text.** BR-125 promised that both failures are remembered after a restart. **The developer decided to
  keep only the one of the stick**: on start, a copy on the PC that is due is tried again.
- **S3, the text.** The end of the restore guide named `anterior`, which can be from an earlier restore.
- **S1, left as D23.6**: it needs two known sticks connected at once, and one of them does receive the copy.

### 2026-12-13 — The second audit of PR #27: nothing blocking, five suggestions and three debts taken after the merge

**The developer decided that a copy that did not reach the stick is tried again every hour** while a stick the
system recognizes is connected (BR-124, D23.2 closed). Before, it waited for the next close or the next day.

- **S1.** The restore guide moved the database into the same folder on a second attempt, which could have
  replaced the original. It now asks for a new folder each time.
- **S2.** A failed copy to the stick was forgotten on restart. "The bar does say it", the reason D23.2 gave
  for waiting, was only true while the app stayed open. It is kept on the PC now.
- **S3.** After a close made with the clock ahead, the app copied every hour, and the real closes no longer
  started a copy at once, which the audit had not seen. A close dated after now does not count.
- **S4.** "No se pudo leer la carpeta" has a place of its own, goes away with the next good read, and shows on
  the dark bar.
- **S5.** A test for the sticks that cannot be listed.
- **D23.1.** Not being able to read whether a copy is due is said on the dark bar.
- **D23.5.** The three reads before a copy say SQLite's own message.

### 2026-12-13 — The audit of PR #27: four blocking findings and three suggestions, all taken

Two came from the PC's clock being wrong. **The developer decided that a copy dated after today is set apart**
(BR-123): not deleted, not one of the 14, not taken to the stick. The other option was to make no copy and say
that the date is wrong, which would leave the store without copies until someone corrected it.

- **B1.** After the clock was ahead, "Copiar a USB" took the old copy with the later date and said it was saved.
- **B2.** With the clock behind and 14 copies there, the new one was deleted as soon as it was written.
- **B3.** A file kept by hand whose name ended like a copy's was counted and deleted.
- **B4.** An unfinished copy that could not be deleted was not in the log. It had been left so on purpose;
  prohibition 5 has one exception, and this was not it.
- **S1.** An old copy open in another program made the new one be reported as failed.
- **S4.** A USB copy dated in the future kept the 7-day notice quiet.
- **S7.** The restore guide now says to take the stick out before opening the app.

Suggestions 2, 3, 5, 6 and 8 hold and are D23.

### 2026-12-13 — What a real stick showed that the simulated one did not

Both were in the copy to the stick, with every test passing, and each is now covered by a test except the
freeze, which needs a slow stick.

- **The app froze for ten seconds** on the first copy: the folder was created on the isolate that draws the
  screen. The whole copy to the stick now runs in another.
- **A stick pulled out too soon could keep a file for good.** On Windows, `File.copy` writes first under a
  random name that nothing would clean up. The copy now writes `copying.tmp` itself, which the next one
  deletes.

### 2026-12-13 — SQLite's errors had no message of their own in the app

Found while writing the backup, and older than it. The app's database runs in an isolate of its own, and drift
wraps what fails there in a `DriftRemoteException`. `BaseLocalDataSource` only looked for `SqliteException`, so
a full disk, a locked or a damaged database all said "Ocurrió un error inesperado". The tests did not see it
because theirs runs in memory, with no isolate. It now looks inside, with a test over a database opened as the
app opens it.

### 2026-12-13 — An accepted ADR may take a dated note

The audit of PR #26 saw that the ADR index forbids editing an accepted ADR, while several already carry dated
notes. The developer decided to allow them: a note may clarify it or record a detail decided later, and a
change to the decision itself still needs a new ADR. Written in `docs/architecture/adr/README.md`.

### 2026-12-13 — The second audit of PR #25: nothing blocking, six suggestions taken after the merge

None was about a sale or stored data, and another commit needed another audit, so the developer left them for
`phase-3/setup-audit-follow-up`.

- **S1.** The test that keeps the recovery code out of `AdminWithRecoveryCode.toString` is back.
- **S2.** In Clientes, a failed session read is said again when there are no customers. It only happened when
  the session answered before the customers; in the running app the customers answered first.
- **S3, S4.** ADR-0029 says that the store writes no outbox row, and INV-24 describes today's first screen.
- **S5.** The entry on D22 below.
- **S6.** The store's form and its validators have test files of their own.

### 2026-12-13 — Listing the printers goes by the size, not by the error code (D22 closed)

Windows' first answer is "buffer too small" on purpose, with the size needed, and with the app busy the code of
that error was read as 0, so the list was given up. The size comes in the answer of the call itself, so it is
what tells that answer from a failure. **Left out:** the Win32 error of a failed listing is still not written to
the log.

### 2026-12-13 — The audit of PR #25: one blocking finding and two suggestions, all taken

All three are about a database with users and no store, or about the demo data; a new install reaches none.

- **B1.** "Cambiar usuario" on the missing store's form signed the administrator out and left the app there,
  with no way to the sign-in, so the assistant could not get in to sell (BR-121). The test of the button only
  counted its calls; there is now one through the real router.
- **S1.** Filling in the missing store also skipped the question of BR-75, which only the first run skips.
- **S2.** The demo store's RUC is refused by the form (BR-122). It stays, and `03-test-data.md` says so.

### 2026-12-13 — No offer to open the cash session right after the first setup (question 10 closed)

Found driving the wizard. The question of BR-75 opened over Impresora with the catalog still empty, and
answering it would have locked the cutoff (BR-11) before the first sale. The developer decided not to ask
that one time. BR-76 is unchanged: if the assistant left a session open from an earlier day before the
store's data existed, the administrator is still led to close it.

### 2026-12-12 — The first-run wizard: eight questions answered before writing it

The rules are in BR-11, BR-110, BR-116, BR-119, BR-121, BR-122 and F10. The developer decided:

1. **The store's data can be corrected later**, in "Datos de la tienda", by the administrator only.
2. **The cutoff can change only until the first cash session**, from 2:00 to 9:00: after it, sales already
   recorded would move to another day.
3. **The RUC is checked with its check digit**, not only its eleven digits: a wrong one would be printed on
   every ticket.
4. **The message at the end of the ticket is optional** and is in the same form.
5. **The administrator is saved only on "Ya lo anoté".** Before, closing the app on that screen lost the
   recovery code for good.
6. **Limits:** trade name 60 characters, phone 20, address 100, message 200.
7. **Names:** `Store` is "Datos de la tienda"; the first-run setup is "Configuración inicial".
8. **The store's data writes no outbox row for now.** Phase 6 decides whether it is synced.

Also approved: each step is saved on its own and the app reopens on the missing one; an administrator with no
store is asked for it on signing in, while the assistant can sell; the backup folder is left to the backup's
pull request.

The same branch took suggestions 1 and 2 of PR #24's audit (`a259a32`): Clientes reads the session again when
another customer is shown, and a failed read of the session is no longer lost when it comes before the
customers.

### 2026-12-12 — The tab: eleven questions answered

The rules are in BR-24, BR-74, BR-80 to BR-85 and BR-120. The developer decided:

1. **A typed comma before exactly three digits groups thousands** (the entry below).
2. **The assistant sells on the tab and takes payments.** Only the administrator registers customers,
   allows a tab and sets limits.
3. **The debt in the old notebook is entered as one amount with a note**, by the administrator, so it
   is not mistaken for a sale of the day.
4. **A payment cannot be more than the debt.** The rest is change.
5. **Voiding a sale on the tab takes its debt back.** If it was already paid, the customer is left with
   a balance in their favour.
6. **A mistaken payment is voided like a sale:** with the session open, with a reason, and the
   assistant only their own.
7. **Each payment keeps its method and who took it**, and needs the open session of today, so the close
   balances.
8. **The receipt says the customer's name and what went on the tab**, not what they owe in total: other
   people see the paper.
9. **A wrong old debt is voided by the administrator at any time.** It moved no money in any session.
10. **The printed close says "TOTAL VENDIDO"**, with "Fiado" among the methods, and lists apart the tab
    payments of the day. "TOTAL COBRADO" would be false with a sale nobody has paid.
11. **A payment prints nothing for now.**

Also approved: the fifth tab, Clientes, and rebuilding `tab_movements` in schema v8.

### 2026-12-12 — The tab's QA: three rules confirmed, and what it found

The 18 cases of `docs/qa/fiados.md` passed at `8a16002`. Writing them raised three rules nobody had
confirmed. The developer decided:

1. **An earlier debt needs the tab allowed** (BR-80, BR-84). It is a charge like any other.
2. **A new customer starts allowed a tab** (BR-80).
3. **A limit of zero, or empty, is no limit** (BR-82), and the form says so where it is typed: an empty
   field looked like something left to fill in.

The run also showed what no case asked about. Fixed before the pull request, as the developer asked:

- **Enter alone put the sale on the first customer's tab** (F3, Enter, Enter). Now Enter picks nobody
  until she types or uses the arrows.
- **Confirming was below the edge of the dialog** in a mixed payment with a tab. It no longer scrolls
  away, and the customer the arrows reach is brought into view.
- **Voiding a sale already paid said "Se descuenta de lo que debe"**, when nothing was owed.
- **Checkout did not say what stays in the customer's favour** after the sale.
- **D17.2 and D19**, closed here.

Whether a balance in the customer's favour can be given back in cash was not decided: open question 9.

**The second run**, at `f7fbd6a`, passed the 22 cases. The developer chose what to do with what it showed:

- Fixed: **that a Boleta is due was out of sight** in a mixed payment with a tab (BR-43); it stays with
  the confirm button now. **The detail of a customer with no tab allowed** said "puede pagar lo que debe"
  to who owed nothing, and "Sin límite".
- Written down: D20, and one more case in open question 9.

**The audit of PR #22**, at `cbd6602`, found two defects and made four suggestions. All of them held and
were taken:

- **Checkout listed four customers at most**, so one with four others before them in the alphabet could
  not be picked. The list now scrolls to all of them. The developer also chose that the exact name comes
  first, then those that start with what was typed: "Rosa" and Enter picked "Ana Rosa".
- **A limit that could not be read was saved as no limit** when the tab was switched off before saving.
  The one there was is kept.
- Enter on "Puede llevar fiado" saved the customer instead of turning the switch; a void's reason is
  checked in the transaction too; BR-83 and open question 9 name the earlier debt; and the tab's test
  data are states the store can reach.

**The second audit of PR #22**, at `c38c766`, found nothing that blocks, so it was merged first. Its four
suggestions held and went to `phase-2/tab-audit-follow-up`, with the same defect in two more places:

- **Dates read month-first** in a customer's history and in Caja. They have the day first, as the receipt.
- **Names that start with an accent or Ñ were listed after Z**: the customers, and also the products. Ñ is
  sorted with N, as the search already treats it.
- **"Anular" was offered on a payment of an earlier day's open session**, and refused after the reason was
  typed (BR-76). The history says why in its place.
- **Clientes and Ventas did not follow the arrows** past the edge of the list.

**The audit of PR #23**, at `0a0ee2a`, found nothing that blocks either, and it was merged first too. Its four
suggestions held and went to `phase-2/close-out`:

- **A customer found by searching was out of sight once saved**, and so was one whose new name moved them.
- **"Anular" stayed after being refused** when the day turned with Clientes open. The session is read again,
  as the sales do.
- **The users' list** had the order of the customers' one.
- **No test listened while the store changed its cutoff.** One does now.

Taken with them: **"Cobrar fiado" is off with no session open, or one of an earlier day, and says why.** It
opened its dialog and was refused after the amount was typed (BR-20, BR-76). For that, `SellingStatus` moved
from the sales feature to `core/cash/`, which both features read.

### 2026-12-12 — Found testing the Boleta: a typed comma, the receipt's notice, taking a Boleta off

Found while running the QA cases of the Boleta and in the audits of PR #19 and PR #20. The developer
decided each one, before starting the tab, which takes amounts too:

- **A typed comma can group the thousands.** `1,526` was stored as S/ 1.53, with no warning when
  opening the cash session or setting a price, and `1,526.50` was refused although the screen shows
  it so. Now BR-120. `Money.parse` no longer uses a `double`.
- **The receipt does not offer a Boleta the sale already has** (BR-40). "ESTE DOCUMENTO NO ES
  COMPROBANTE DE PAGO" is always printed.
- **Taking a Boleta off in Ventas asks first** (BR-41): it took one press, and who did it is not kept.

The fixtures the PR #19 audit named and what was left for later are in D17.

### 2026-12-12 — The third audit of PR #16: merged, five of seven suggestions taken after it

The audit of `43f6009` found nothing that blocks, so PR #16 was merged first and the suggestions went
to `phase-2/boleta-audit-follow-up`:

- **1, what "the series recorded last" means.** Correcting the number of an old book's sale moved the
  suggestion back to that book. The developer chose: recording a Boleta, or changing its series,
  moves it; correcting its number does not. Written in BR-41. The audit of PR #19 (`ae58d6e`) found
  one more case, taking off the only Boleta of a new book: the developer chose to keep what the app
  does, going back to the book before, rather than store the last book for it.
- **3** and **4**, tests that were missing: a dialog whose save was not taken, and every column of a
  closed session in the outbox. **6**, three fixtures the store cannot reach. **7**, this document.

Not taken:

- **2, a refusal lost when Esc comes in the same frame as Enter.** The gap is one frame, and the
  screen behind shows that nothing was recorded: the cart is still there, the session still open.
- **5, a suggestion past `99999999`.** It takes a hundred million Boletas in one series.

### 2026-12-12 — The PR #17 audit: nothing blocking, five suggestions noted as D16

The audit of `17a1935` found nothing that blocks. The developer chose to merge the pull request as
it was and note its five suggestions as D16.

- **5, the description did not say that `REVIEW.md` changes: taken (D16.5 closed).** The developer
  agreed to add it to the description of PR #17, after the merge. No file changed.
- **1 to 4, gaps in the architecture check: not taken yet.** They stay open as D16.1 to D16.4.

### 2026-12-12 — The second audit of PR #16: nothing blocking, seven of ten suggestions taken

The audit of `3b3d2f6` found nothing that blocks. Each suggestion was checked against the code, and
the developer agreed to take seven:

- **2, leaving a dialog while it saves.** Worse than reported: when the save ended while the dialog
  was still fading out, the dialog closed itself a second time and took the page behind with it.
  Checkout, the Boleta dialog and the close now stay until the answer arrives.
- **1**, a saved Boleta reported as refused; **9**, fixtures the store cannot reach; **6** and **10**,
  documents that did not match the code; **5**, the second v7 column named in the pull request.
- **7, who recorded a Boleta later: not kept.** Written in BR-41.

Not taken:

- **3, the uniqueness of a paper as an invariant with an index.** It is enforced inside the
  transactions and tested under BR-41. An index can come in a later schema change.
- **4, normalizing inside `requireUsable`.** Its only caller already normalizes.
- **8, the old total after a "price changed" refusal.** No way was found for a price to change with
  checkout open on a single PC.

### 2026-12-11 — The Boleta: four questions answered before writing it

BR-41 to BR-43 said what is recorded, not when nor how it adds up. The developer answered each
before any code:

1. **When is it recorded?** At checkout, so the receipt prints it, and later from Ventas, for the
   customer who asks afterwards.
2. **What does the single Boleta add up?** Only the undocumented sales of up to S/ 5. The larger ones
   called for a Boleta each: they go on a line apart.
3. **A sale over S/ 5 with no Boleta?** A line at checkout that does not stop her: the queue at the
   counter comes first.
4. **Deposits?** Left out of both amounts and of the S/ 5 limit, as BR-103 does with revenue.

Answers 2 and 4 are readings of the tax rule that no source was checked for: **the accountant
confirms them before the store uses it.** The smaller choices made in writing it are in BR-41 to
BR-43: the suggested number, a paper recorded twice being refused, the DNI of 8 digits, one single
Boleta per session, and that the single one is recorded only at the close. Both thresholds are read
from `parameters`, never written in code. No schema change: the columns were there since v1.

**Corrected 2026-12-12:** that held when this was written. The audits of PR #16 then added schema v7,
with two columns: `cash_sessions.consolidated_boleta_threshold` and `sales.boleta_recorded_at`.

Driving the running app on 2026-12-11 (`.claude/skills/verify`) found what the tests had not, fixed the
same day: at the close, the single Boleta was below the fold with nothing to show it, so the
undocumented sales now go beside the count; in the Ventas dialog, Enter on "Cancelar" or "Quitar
boleta" saved, and the series was cut off; and F4 started at the number with the series still empty.
Checkout had the same Enter defect on "Volver", from before this branch: it charged the sale. Fixed
here too, in `DialogActions`, so every dialog with that foot goes back.

**The developer's walkthrough, the same day, changed two things:**

1. **The system fills in the number.** Typing the series and number of every Boleta made no sense to
   the developer. Asked how to record it, they chose: F4 shows "Boleta 001-000046" already there,
   with no fields, and "Cambiar número o DNI" opens them. She types only the first one, a new book's,
   or when the paper differs; over S/ 700 the DNI is asked for beside it. Ventas and the close do the
   same (BR-41).
2. **A refusal stays in the dialog.** Checkout, the Boleta dialog and the close used to close first
   and say why on the screen behind, so she had to type everything again. They now wait for the answer
   (`core/utils/submission.dart`) and close only when it was saved. This covers every refusal of the
   three, not only a repeated Boleta. The void and the cash movement dialogs still close first.

The developer also asked why the receipt leaves out the DNI: no document said. Decided: it stays
out, and the sale's detail in Ventas shows it, as it already did (BR-42).

**Coming back to Venta left its field without the focus**, so a scan was lost until someone clicked
it. Older than this branch; found by a test on the real shell, since the scanner is not at hand
either. `SalePage` now takes the focus back when its tab is shown again. **On 2026-12-27, at the
store, with the scanner:** that it reads the codes, sends Enter, and lands in the field after
another tab.

### 2026-12-11 — The PR #13 review: approved, four of nine suggestions taken

The review council approved PR #13 at `8bdad7c` with nothing blocking. Each suggestion was checked
against the code, and the developer agreed to take four:

- **1 and 3, missing tests.** The closing summary's reads are tested with a discount, a deposit,
  mixed payments and a voided sale; a deleted close does not offer the reprint.
- **4, the store's cutoff read in three places.** One read now, `AppDatabase.readCutoffMinutes`
  (`core/database/store_cutoff.dart`).
- **7, a double click printed two copies.** The button was off only while queueing, which takes
  milliseconds. It now stays off two seconds after a copy is queued
  (`ReceiptPrinting.reprintPause`), in Caja and in Ventas, which had the same defect. A copy that
  could not be queued can be asked for again at once.

Not taken, and why: **2**, `FALTAN` was already asserted by the template test and the end-to-end
one; **5**, splitting `ReceiptPrinting` before the Boleta grows it, because the Boleta is recorded
and never printed (BR-41); **6** and **8** asked for no change today; **9**, the assistant printing
the close again, is the developer's decision of the same day, written in BR-74.

### 2026-12-11 — The closing summary: three questions answered before writing it

BR-74 lists what the close prints, and left three things open. The developer answered each before
any code, with the layout in view:

1. **Withdrawals and cash deposits: the total, or each one?** Each one, with its reason, under its
   total. They are what explains a count that does not balance.
2. **Printing it again.** A "Reimprimir último cierre" button in Caja, with no session open, for
   both roles. Only the latest close; older ones wait for the reports.
3. **The undocumented-sales line (BR-43).** Left out until the Boleta, which comes next. No sale can
   be documented yet, so the line would report every sale as undocumented. ~~**Pending**, and named
   in "Next concrete step" so the Boleta's pull request brings it.~~ **Done 2026-12-11** on
   `phase-2/boleta`, in two lines (see the Boleta's entry above).

Two smaller choices were made in writing it and are in the template rules of `escpos-printer.md`:
a movement with no line of its own prints under "Otros movimientos", so the page always adds up to
the expected amount; and the summary has no store header, since it never leaves the store.

### 2026-12-11 — The printing layer: four questions answered before writing it

The docs leave four things open about printing. The developer answered each before any code; the
store's printer is not at hand until 2026-12-27 (open question 1), and the layer is written for
ESC/POS behind its contract, as decided on 2026-12-10.

1. **What this pull request covers.** The sale receipt, the persistent queue (ADR-0027) with its
   retries and visible state, the cash drawer on cash payments (BR-94), and reprinting a sale from
   Ventas. The closing summary (BR-74) is the next pull request.
2. **Which Windows printer.** F10's first-run wizard does not exist yet. An administrator-only
   "Impresora" screen lists the printers installed in Windows, keeps the chosen one as an app
   preference in `shared_preferences` (it is not domain data), and prints a test receipt (F10
   steps 2 and 3).
3. **Where the queue's state is seen (BR-91).** In the shell's dark bar, always visible: nothing
   when every receipt printed, the count of receipts not printed and a way to retry when one
   failed. A click shows the queue.
4. **Retries.** Automatic, every few seconds, three times; after the third failure the receipt is
   `failed` and waits for her to retry by hand (after loading paper, say).

A fifth question came up while writing the renderer, because the template contradicted the data:

5. **Where the deposits print.** `escpos-printer.md` put each deposit indented under its product,
   but a deposit line in `sale_lines` is not linked to the product that charged it (one line per
   returnable type, BR-35), so the receipt cannot know where it came from. Asked, the developer
   answered **a `DEPOSITOS` block of its own, after the merchandise**. The template rule was
   corrected, not deleted: it says what it used to say and why it changed.

Three smaller choices were made in writing it and are recorded in the template rules of
`escpos-printer.md`, so they can be undone once the printer is at hand: the receipt is **ASCII**
(`N°` became `Nro.`; accents are transliterated), because the code page is unknown; `DESCUENTO`
prints only when the sale had one; and the drawer opens before the receipt prints. A sale's
"Reimprimir ticket" stays offered on completed sales only — a voided sale is not reprinted.

The architecture review of the layer raised two questions, answered by the developer the same day:

- **`PrintJob` and `QueuedPrint` were not in the glossary.** Added to it and to the lexicon, under
  "Local infrastructure".
- **Three failures are not reported where they happen.** All three were accepted as written,
  because each still reaches her (prohibition 5 is about an error nobody sees): the worker ignores
  an error reading the queue's stream, which the dark bar's bloc shows from the same stream; it
  stops draining when the queue cannot be read, until the queue next changes; and when the spooler
  will not give the printer's status, the print is attempted anyway and fails, or not, on its own.
  **Corrected the same day by the PR #12 review (suggestion 3): the second did not reach her.** A
  ticket never tried yet shows nothing on the bar, so a queue that could not be read stopped in
  silence. Both of the worker's failures are now logged.

### 2026-12-11 — The PR #12 review: one blocking bug, thirteen suggestions, all taken

The review council asked for changes on PR #12 at `168ab73`. Each claim was checked against the code
and held. It left three questions, and the generated macOS file raised a fourth. The developer
answered all four:

1. **The cash drawer (BR-94): only on the first attempt.** A receipt printed later, after paper was
   loaded or the app was reopened, does not open it. The pulse is taken out of the stored bytes when
   an attempt fails, and out of everything still waiting when the app starts.
2. **A sale voided while its receipt waits (BR-24): the receipt leaves the queue.**
3. **Discarding a receipt (BR-110): both roles, with no record of who.** As it was; now written down.
4. **`macos/Flutter/GeneratedPluginRegistrant.swift`: committed this once**, for the registration of
   `shared_preferences`: the tracked copy was behind the plugins in use. The file stays out of every
   other commit, as before.

**B1, the blocking one.** A cash receipt with change printed the sale's total as the cash received:
S/ 32.00 paid with S/ 50.00 read `Efectivo 32.00`, `Vuelto 18.00`. `sale_payments.amount` is what
the sale kept (INV-10, BR-22), and the renderer took it for what the customer gave. It now prints
the two together. **Why nothing caught it:** the test fixture had cash of 2400 on a total of 1100,
which no stored sale can have; and the walkthrough's cash sale was paid exactly. The fixture now
balances, and `test/core/printing/receipt_printing_test.dart` goes from a sale recorded through
`RecordSaleUseCase` to the file the printer writes, with every real piece between.

What the suggestions changed:

- **3 and 4, the worker.** Every failure is logged whole, the Win32 code and the status bits
  included. A receipt that printed but could not be marked is never sent again in that run.
- **5, the spooler.** A list that fails is no longer read as "no printers"; a job written in part is
  aborted instead of ended; a printer paused in Windows is refused with its reason; and the calls run
  in an isolate, so an unreachable network printer does not freeze the window. Listing was run on the
  development PC. **Nothing was sent to a printer**: that still waits for 2026-12-27.
- **6, the text.** `ä ö ë ç` and the rest of the Latin letters of imported brands are
  transliterated, and a quantity of 1,000 or more keeps its line aligned.
- **7 and 8, tests.** Besides the one above: the app starts the worker (`startApp`, split from
  `main()` so it can be checked), a reprint after the catalog changed, a discount, the store's own
  cutoff hour, every queue command, the page's reprint button, and the status bits, now apart from
  the FFI in `WindowsPrinterStatus`. The worker's retry delay is tested on a fake clock.
- **9.** The "Impresora" screen no longer undoes a choice made during a test print, and pressing
  "Reimprimir ticket" twice queues one.
- **10.** `SelectPrinterUseCase` and `PrintTestPageUseCase` check the role behind the hidden screen.
- **11.** A choice that cannot be read says so and keeps the printer list on screen.
- **12.** `BarAlertChip` and `PaymentMethod` moved to `core/`, each shared by two features, and the
  receipt's amounts use `Money`.
- **13.** D15 restored (see the incident log); ADR-0027, ADR-0028 and ADR-0036 brought up to date.

### 2026-12-11 — The PR #11 review: approved, ten suggestions, all taken

The review council approved PR #11 at `11e914a` with no blocking issue and ten suggestions. Each
was checked against the code. One detail was wrong: the index it asked for on
`stock_movements(reference_id)` exists since v1, as `idx_stock_movement_reference`. It also left
unconfirmed whether the sale's outbox payload carries the `void_*` fields; it does
(`SalesOutboxSerializer.sale`). The developer chose to take every suggestion in the same pull
request and answered the two questions it left:

- **The total of the sales list (suggestion 7).** "N ventas · S/ X" summed each sale's total,
  deposits included, and BR-103 says deposits are not revenue. Asked, the developer answered **what
  was sold, deposits left out**. `SessionSales.completedRevenue` sums `Sale.merchandiseTotal`
  (BR-103, updated).
- **A sale with a tab part (suggestion 6).** `tab` is in the schema but cannot be sold yet. A void
  would have treated it as Yape and left the debt on the customer. The developer chose to **refuse
  voiding such a sale** until the tab (F9) can take the debt back. The transaction refuses it and
  the list says why (BR-24, updated).
- **Suggestion 1, indexes.** Schema v6 (`/drift-migration`): `idx_sale_session`,
  `idx_sale_line_sale` and `idx_sale_payment_sale`. Index creations only, no row changes; the v5 →
  v6 test checks a voided sale, its line, two payments and a cash movement survive, and the chained
  test now runs v1 → v6.
- **Suggestion 2.** A selling status read before the first sales arrived was dropped, so an
  earlier-day session showed the void button. The bloc keeps the last status and applies it when
  the list arrives.
- **Suggestion 3, BR-110.** The use case no longer decides against a `Sale` its caller passes in:
  it sends the user and `mayVoidOthers`, and the transaction compares them with the stored sale's
  author.
- **Suggestion 4, the reason.** The transaction refuses a reason blank once trimmed (INV-13's
  `CHECK` only refuses `NULL`). The 200-character limit stays in the field only. BR-119 decided on
  2026-12-10 that every free-text field stops taking characters at its limit, with no refusal at
  save, and cash's reasons work the same way. A data-layer check only here would break that
  consistency.
- **Suggestion 5.** A BR-77 refusal at submit (the drawer lost cash while the dialog was open) now
  reopens the dialog with her reason and the warning, so the next press confirms.
- **Suggestion 8, duplication.**
  - The cash part of a sale's payments is `SalePayment.cashPartOf`, used by the sale, the void and
    `Sale.cashPart`.
  - The BR-77 comparison is `CashOverdraw.exceeds` in `core/utils`: both dialogs use it, and so does
    `CashSessionLocalDataSource.expectedCashIfShort`, which both datasources call.
  - The status subscription and the BR-20/BR-76 re-read are the `SellingStatusWatch` mixin, shared
    by `SaleBloc` and `SalesListBloc`.
  - The deposit chip is `SaleChip.deposit`.
- **Suggestion 9.** Who is looking and whether they may void others' sales are part of the list's
  state. `whyCannotVoid` is a view of that state, asserted with `bloc_test`.
- **Suggestion 10.** Tests added:
  - repository tests for `watchSessionSales` (dedup) and `voidSale` (pass-through and errors);
  - the datasource's `not-found`, BR-110, INV-13 and tab refusals;
  - dialog tests: a blank reason, the second press sending `allowOverdraw: true`, and the reopened
    dialog;
  - the rollback test also checks that no `void` stock movement and no outbox row are left.

### 2026-12-11 — Caja's movement list: a UX review, the list kept, four changes taken

Walking the sales list, the developer asked why Caja's "Movimientos" shows a void but neither the
sales nor the money they brought in. Three answers were on the table: list every sale there too,
list nothing that comes from a sale, or keep withdrawals, deposits and voids. The developer asked
for a UX review by a subagent before deciding. It recommended keeping the third: every sale is
already one row in Ventas, the summary already carries their cash total, and a void is listed
because it takes money out of the drawer with a reason someone typed, which is what she checks
the count against. What was missing was telling her so. The developer took its four changes:

1. A caption under "Movimientos": "Retiros, ingresos y anulaciones. Cada venta se ve en la pestaña
   Ventas."
2. The empty text says the same: "Todavía no hay retiros, ingresos ni anulaciones."
3. The summary line reads "Ventas en efectivo (N)" with a "Ver ventas" link to the Ventas tab. A
   voided sale still counts, because its cash came in and its void is the line below. The close
   dialog shows the count without the link, since it cannot leave the screen.
4. A void's row names the sale it undid: "Anulación · Venta N° 12". `OpenCashSession` carries the
   receipt number of each sale a movement belongs to.

Not taken now, and kept here so they are not lost: a line under a count difference at closing,
"Revisa en Ventas si alguna venta se cobró con otro medio.", and a filter by payment method in
Ventas. Neither is scheduled; each waits for the owner to ask for it.

### 2026-12-11 — The sales list and voiding: four questions answered before writing it

The docs left four things open about F7. The developer answered each before any code:

1. **Who sees which sales.** Both roles see every sale of the open session; the assistant voids only
   their own (BR-110, updated). The drawer is shared (BR-112), so the list adds up to what Caja
   shows. This was left for "when the list is written" on 2026-12-10.
2. **A sale paid partly by Yape, Plin or card.** Only the cash part leaves the drawer. The void dialog
   says how much to give back by each way it was paid; the rest goes back outside the system
   (BR-24, updated).
3. **A cash refund larger than the expected cash** asks to confirm first, as a withdrawal does
   (BR-77), rather than being refused or let through silently (BR-24, updated).
4. **The design.** There is no board for the tab in the design canvas. The developer chose to have it
   built in the current style (ADR-0037), list on the left and detail on the right as the catalog,
   and walked before the pull request.

Also decided while writing it, without a new question because an existing rule settles each:
a session from an earlier business day refuses a void as it refuses a sale (BR-76); the reversing
stock movements are type `void`, referenced to the sale with `reference_type = 'void'`, as
`01-data-model.md` spells it; and the assistant's "whose sale" check is a new `Permission`,
`voidOthersSales`, so the role model stays one function of the role (ADR-0036 decision 2).

### 2026-12-11 — The PR #10 review: two blockers fixed, nine suggestions taken

The review council audited `411ca0e` and asked for changes: two blockers and nine suggestions. All
were checked against the code and all were real. The developer chose to take every one in the same
pull request, and answered the one question the review left to the shopkeeper:

- **B1, the price (BR-28, new).** A cart line kept the catalog row it was scanned from, and the
  sale was written from it, so a price changed in Catálogo while the cart was open was ignored,
  the cost snapshot was stale, and a deactivated packaging could still be sold. Asked whether the
  price is fixed at the scan or at checkout, the developer answered **at checkout**. The cart now
  follows the catalog (`Cart.refreshedFrom`); a line no longer sold is marked "Ya no se vende" and
  blocks checkout until removed; and the datasource reads the catalog again inside the sale's
  transaction, writes price, surcharge, deposits and cost from that read, and refuses the sale if a
  price changed or a packaging went away in between. The old rollback test used a packaging that
  does not exist; that is now refused before any write, so the test makes the payment's insert
  fail instead.
- **B2 and suggestion 5, the typed quantity (BR-119 widened).** `ScanDetector` and `SaleQuery`
  accept 1 to 999,999 and refuse anything else instead of falling back to one unit; the text stays
  in the field. `RecordSaleUseCase` refuses a line over 999,999 and a total over `Money.maxCentimos`,
  so the `+` key and any other path are covered too.
- **Suggestion 1.** A sale saved while a scan arrived wiped that scan. On success the cart now
  loses only what was sold (`Cart.without`).
- **Suggestion 2.** The open-session lookup, the cutoff and the cash movement write moved to
  `core/datasources/cash_session_local_data_source.dart`, used by cash and sales, with typed
  companions instead of raw SQL. Same answer as `OutboxWriter` (D11) and `InventoryLocalDataSource`.
- **Suggestion 3.** `sales_outbox_serializer_test.dart` records a real sale and checks that each
  payload carries every column of its row.
- **Suggestion 4.** Recorded as a new D4 row; the checkout arithmetic moved to
  `forms/checkout_amounts.dart`, with its own test.
- **Suggestion 6.** A BR-20 or BR-76 refusal makes the screen read the selling status again, so
  after the cutoff the screen says so and checkout turns off.
- **Suggestion 7.** A deposit is read only from an active, undeleted returnable. The review said
  this was reachable only if INV-08 allowed it, and that was not checked; the filter costs one
  condition and makes the question moot. No rule says otherwise; recorded here as a decision taken
  with the developer's approval of the whole list.
- **Suggestion 8.** A barcode waiting for quick add is dropped after the first catalog update that
  does not resolve it, so it cannot fall into a later, unrelated cart.
- **Suggestion 9.** The doc comment in `packaging_search.dart` says what the code does: products in
  the catalog's order, the default packaging first, then by factor.

### 2026-12-10 — The sales list is a fourth tab; the assistant voids only their own sales

After walking the app, the developer asked where to see the sales already made: today nowhere,
except the cash sales among Caja's movements. Nothing is lost; the list is F7's "day's list", not
built yet. Two answers, before it is written:

1. **Where:** a fourth tab, "Ventas", in the shell — not a section inside Caja. It is looked at
   often. ADR-0013's amendment lists the tabs; the fourth joins them when it is built.
2. **The assistant voids only their own sales,** within the current session. The administrator
   voids any sale of the current session. This narrows ADR-0036 (amended) and BR-110 (updated);
   F7 in `03-operational-flows.md` says it too. Whether the assistant *sees* the others' sales in
   the list was not asked; it is settled when the list is written.

### 2026-12-10 — The persistent dark shell and the second sale redesign

Before walking the first redesign, the developer redrew the canvas (page "Propuesta", boards P1 to
P5, D1 to D4 and T) and asked for a last pass: a dark bar that stays over every screen, and the sale
screen as the new boards show it. Every existing sale behaviour stays. What was built:

- **The shell (ADR-0013 amendment, ADR-0037 §10).** A 56 px n900 bar with "LICORERÍA", the tabs
  Venta · Catálogo · Caja (the active one n0 bold over a 4 px corn underline), the cash state and
  the user, and the 6 px tocapu stripe under it — the only decoration. It is a
  `StatefulShellRoute.indexedStack`, so each tab keeps its state: a cart survives a trip to the
  catalog and back. The sale and cash screens lost their own bars; the catalog's sub-screens keep a
  white bar with a back arrow. The catalog stays home (`/`).
- **New tokens and roles, measured first.** `figureXL`, `scrim`, `textOnDark`, the shell sizes,
  and the roles selection outline, keycap (on teja and on dark) and returnable pip. The table is in
  ADR-0037 §10, produced by `tool/measure_contrast.dart`; every new pair passes.

**The five assumptions of the brief, answered by the developer:**

1. "Darlo de alta" opens the existing quick add — yes.
2. Mixed payment gives no change (BR-22) — yes.
3. Cash's quick amounts are the exact total, the next S/ 50 and the next S/ 100.
4. F1 is free for the keyboard help — yes.
5. Keys for the tabs: none for now. Recorded as open question 6.

**Other choices made in the pass:**

- **One pull request,** not the two the brief proposed (the developer's choice).
- **Only what is true today.** No "ticket impreso", no "se imprime el ticket y se abre el cajón":
  printing does not exist yet. Mixed mode's note reads "Al confirmar se guarda la venta con los
  cuatro montos."
- **"Caja de ayer" only when it is yesterday's.** An older session reads "Caja del 7 dic." in the
  bar. `SellingStatus.earlierDaySession` now carries how many business days behind it is
  (`BusinessDay.daysBetween`), and Cobrar's reason says "La caja abierta es de ayer. Ciérrala y
  abre la de hoy." or "… es del 7 dic. …". This replaces the reason written in the entry below.
- **Day names moved to `core/`.** `DayLabel` and the weekday and month lists live in `AppStrings`,
  shared by the sale and cash features. `AppStrings.endSentence` adds a period only when the text
  does not already end in one, so "dic." never gets a second one.
- **The negative stock chip uses a typographic minus** ("Stock −2 · revisa el inventario").
- **The catalog's actions** (Carga masiva, Categorías, Nuevo producto) sit beside its search field,
  since it no longer has a bar of its own. **"Vender" is gone**: the Venta tab replaces it.
- **The cash chip** says "Caja abierta · hoy" and no longer shows the expected amount; a missing or
  earlier-day session shows as a corn chip. Clicking it goes to Caja.
- **The user chip** is name and role on the dark bar, without its icon (this replaces the entry
  below, which kept the icon).
- **The keycap's on-dark variant** is specified and measured but not built: nothing uses it yet
  (ADR-0034).
- **The tabs are kept out of the keyboard's Tab order,** so the sale's field keeps the focus.

**Found in the walkthrough and fixed: a product created from the sale never reached its cart.**
Drift shares one stream between queries with the same SQL and variables, whatever tables they
read from. Three datasources (the sale's catalog, the sale's selling status, the cash session)
watched a bare `SELECT 1` as their trigger, so all three got whichever stream subscribed first.
Once the shell kept the cash chip mounted from sign-in, that was the cash one: the sale's catalog
only woke up on cash writes, and quick add's new product reached neither the search nor the cart.
The trigger is now `AppDatabase.watchTables`, which writes the table names into the SQL, so each set
of tables gets its own stream. A test for the helper and one for the sale's catalog both failed
before the fix.

### 2026-12-10 — The sales screen takes the design canvas's proposal (answer 3 revised)

Answer 3 of the entry below ("design straight in code, no design canvas round first") was revised
by the developer the same day. The screen as written was drawn on a design canvas with the Cusco
tokens. A proposal for improvements came back, and the developer asked for it **exactly, layout
and colours**. What it changed:

- **Layout.** Banners across the top. The field is San Blas, 2 px, always, with a "Cantidad: 6"
  chip for a `6*` prefix. One row of keys sits under the field (F1 opens the rest; the keyboard
  help no longer takes half the right column). Name results float over the cart, with a bar that
  counts them and says what Enter adds. The cart has uppercase column headers and no − + × per
  row: the keys of the selected line (+ −, F3, F2, F4, Supr) show in a bar under it only, and each
  one is clickable. Chips carry the chilled surcharge and the stock warning ("Quedan 1 · se vende
  igual"). Returnables are pips: filled means brought, a ring means charged. On the right are the
  total on dark (48 px), the breakdown card, and a 48 px Cobrar that always says why when it is
  off. The last sale shows with its change in large figures while the cart is empty.
- **Checkout (boards D2 to D4).** Five method buttons with their F key. Cash has round-amount
  buttons (the next S/ 50 and S/ 100) and the change on dark. Mixed has a status panel (missing in
  warning, over in danger, with a progress bar) and "Poner lo que falta en …" for the focused
  amount. Confirming stays off until the amounts add up, and the reason is written beside it.
- **Exchange (board D1).** A stepper per returnable type, the pips under it as she types, a
  legend, and "Trae todos" / "No trae ninguno".
- **New tokens.** `AppColors.textOnDark` and `AppColors.scrim` (the barrier of every dialog, in
  the theme), `AppTextStyles.figureXL`, and the sales sizes in `AppSpacing` (dialog widths, the
  change panel, the pip, the selection outline and bar, the keycap and chip heights, the header
  heights, the stepper field).

**One behaviour change, to be reviewed: BR-93's unknown code no longer opens quick add on the
first scan.** The proposal draws a notice under the field instead ("No encontramos el código X.
Puede ser un producto nuevo.", with "Darlo de alta [Enter]"). The code stays in the field,
selected: Enter again, or the button, opens quick add; the next scan replaces it; Esc drops it. A
mistyped or misread code therefore no longer throws her into a form. BR-93 says "offers to create
the product", which this fits better; its second sentence and F1's unknown-product variant in
`03-operational-flows.md` were updated to match.

**Where the code departs from the proposal, and why:**

- "· ticket impreso" in the last sale and "se imprime el ticket y se abre el cajón" in
  checkout's note are left out. Printing does not exist yet; they come back with the printing
  layer.
- The user chip in the bar keeps its icon. It is the shared `UserMenu` of `core/`, and the
  proposal is about the sales screen.
- Cobrar's reason for a session from an earlier day reads "Cierra la caja anterior para cobrar. El
  carrito no se pierde." The banner above already names the day.
- `SellingStatus` became a sealed union, so the earlier-day case carries its business day. The
  banner reads "La caja abierta es del miércoles 9 dic." Weekdays and months are lists in
  `SalesStrings` ("set." for September, as Peru shortens it).
- Pips stop being drawn past 24; the count beside them carries the number.

### 2026-12-10 — The sales screen: five questions answered before writing it (D10, D14 closed)

Asked before the first line of `features/sales/`, because each one changes what the slice stores
or shows. The developer's answers:

1. **Scope: the full cart in one pull request.** F1 to F3 — search and scan, quantities, the
   chilled toggle, the returnable control with partial exchange, and checkout with cash, Yape,
   Plin, card or a mixed payment. No ticket, printing, drawer, void, tab or Boleta.
2. **BR-23: warn and allow.** Selling past the stock is never blocked; the line shows a warning
   and stock goes negative. Closes undecided question 1 in `02-business-rules.md`. It had been
   confirmed once already, on 2026-08-16 (item 4 of "Decisions made this session"), but the rules
   file still listed it as undecided.
3. **Design straight in code**, with the Cusco tokens (ADR-0037) at 1366×768 (ADR-0038), driven
   from the keyboard alone. No design canvas round first; the owner walks it in the app instead.
4. **The Boleta goes in a pull request of its own, later.** Sales are stored with
   `issued_document = 'none'` until then.
5. **BR-32: returnable stock counts the empties on hand.** An exchange brings the empties in;
   buying with no empties moves no returnable stock, because the deposits stand for the glass that
   left full. `02-business-rules.md` and F3a to F3c in `03-operational-flows.md` said that
   returnable stock went out in that case, which counted the same bottle twice. Corrected.

**One choice the developer made without asking, to be reviewed:** the empties received during a
sale are a `stock_movements` row of type **`sale` with a positive quantity**, referenced to the
sale. The schema has no other type for it (`returnable_refund` is F4, a refund with no purchase),
and keeping it on the sale means a void reverses it with the sale's other movements. Recorded in
BR-32.

Other choices made in the code, each small and reversible: the quantity prefix is `6*` (then the
code or the name); an empty "received" in checkout means the exact amount; F5 to F9 pick the
payment method in checkout; the exchange starts at zero (deposits charged) with a "Trae todos"
shortcut; the sale screen shows no cash chip, only a banner when no session is open or it belongs
to an earlier day (BR-20, BR-76). New glossary-derived names: `CartLine`, `SellablePackaging`,
`PackagingDeposit`, `DepositCharge`, `RecordedSale`, `SellingStatus`.

D10 (the index) and D14 (the stock movements' outbox row) closed as their records said. D13 was
narrowed, not closed: see D13.

### 2026-12-10 — The PR #9 review: eight suggestions, all taken

The review council approved PR #9 (D11) with no blocking issue and eight suggestions. All were
checked against the code, all were real, and the developer approved taking every one in the PR:

- **S1, S2:** a catalog test and a cash test pin the clock and check the row's and the outbox
  entry's time. Before them, putting `DateTime.now()` back into the catalog datasource failed no
  test, which is the regression D11 exists to prevent. The catalog test was checked to fail with
  that regression.
- **S3:** the serializer test also compares whole maps built with a different value in every
  field, so a swapped mapping fails.
- **S4:** the users payload test checks the exact set of keys that may travel, instead of a list of
  forbidden ones.
- **S5:** one `FakeClock` in `test/support/fake_clock.dart` replaces three copies, and the
  datasource tests build through one helper each.
- **S6:** ADR-0029 gained rule 5: `OutboxWriter` is the only writer of `sync_outbox`.
  `/review-architecture` checks it.
- **S7:** D13's list now includes `AppDatabase.onCreate`.
- **S8:** the serializer test's column-name conversion accepts digits.

Outside the diff, the review found that stock movements write no outbox row. It is recorded as D14.
It also found that no test resolves the DI container. That is already D4's `core/di/injection.dart`
row, so nothing new was opened for it.

### 2026-12-10 — One outbox writer, beside the base class (D11 closed)

D11, from the PR #6 review, said to move the three copies of `_writeOutbox` and the clock into
`BaseLocalDataSource`. ADR-0009 says that class "must be kept bounded to error mapping and
transactions", so the two disagreed. Asked on 2026-12-10, the developer chose a **separate
service**:

- `OutboxWriter` (`core/database/outbox_writer.dart`, `@lazySingleton`) writes the `sync_outbox`
  row and encodes the payload, with the time from `Clock`. Called inside the datasource's
  transaction, the row commits or rolls back with the change (ADR-0029). A test makes a transaction
  fail after the row is written, and checks that the row is gone.
- The cash, catalog and users datasources inject `OutboxWriter` and `Clock`. Their private copies
  are gone, and so is every `DateTime.now()` in them. Users keeps a small `_writeOutbox` of its own,
  because only it may build the user payload, which leaves out the credential columns.
- `CatalogOutboxSerializer` returns maps instead of JSON strings, and the `{"id":…}` payloads are
  maps too, so one place encodes them. Its first test closes the serializer part of D6.8.

**Reason:** ADR-0009 already weighed composition against inheritance and chose inheritance only
for error mapping, because a `catch` in every method had to cost nothing. An outbox write is one
call per syncable write, so a constructor dependency costs little, and the base class stays what
the ADR says it is. No ADR changes. The cost: each datasource gains two constructor parameters,
and tests build them with `OutboxWriter(db, clock)`.

### 2026-12-10 — The PR #8 review: thirteen suggestions, twelve taken in the PR

The review council approved PR #8 with no blocking issue. Two claims marked blocking were checked,
found real but older than the PR, and downgraded. Every suggestion was checked against the code.
The developer approved this split on 2026-12-10:

- **Fixed in the PR:**
  - **S1:** a packaging of S/ 1,000 or more could not be saved untouched. The dialog filled the
    price with the grouped `1,250.00`, which `Money.parse` refuses. `Money.formatBare`, whose only
    use was that dialog, became `Money.formatForInput`, which writes no grouping. A test checks
    that it reads back for every amount up to the cap.
  - **S3:** removing a returnable link handed its product and quantity to the next row, so Save
    stored a value she did not see. The rows are keyed by the link now. The test fails without the
    key.
  - **S4:** the whole-number fields accepted `+3`, `0x10` and any size. They take digits only, up
    to 6 (BR-119), and the validator refuses anything else.
  - **S5, S6:** `SaveProductUseCase` refuses a blank packaging name too, and stores names trimmed.
  - **S7:** when quick add's first error is the category, the keyboard goes to the first category
    button. `validateAndFocusFirstError` falls back to the first focusable control of a field with
    no text input.
  - **S8:** ADR-0039 decision 4 described a narrower behaviour than Flutter's. The wording was
    amended to match.
  - **S9a, S9b:** the product form saves nothing if its form is not built, and a wrong comment
    about disabled fields was corrected.
  - **S10:** `ProductNameRule` holds the name rule once. The validators and the use case read it,
    and `QuickAddBloc` calls the same validators instead of a copy.
  - **S11, S12:** ADR-0039's accepted cost is marked resolved, and a Spanish word in a comment
    became the glossary term.
  - **S13:** tests for no red before Save, an error clearing as she types, the 61st character
    refused, and the S1, S3 and S4 fixes in a new `packaging_dialog_test.dart`.
- **Two rules decided by the developer** (written into BR-119): a name already longer than the
  limit is cut by the field when she edits it (S2), and whole numbers take at most 6 digits (S4).
- **Not taken:** S9c. A double click on "Guardar categoría" shows "name required" on the second
  click. **Reason:** the first click already created the category and cleared the field, so the
  message is true of the empty field and nothing is duplicated.

### 2026-12-10 — The users and catalog forms follow ADR-0039 (D9 closed, D12 half closed)

On `forms/adr-0039-migration`, the seven forms of D9 moved to ADR-0039: quick add and bulk load,
the product form, the packaging dialog, the category create field and its rename, the first
administrator, the PIN dialog, and PIN recovery. Each error now sits under its field, all of them
show on one press of Save, and the keyboard moves to the first one. The validators reuse the use
cases' rules (`UserInputRules`, `CategoryNameRule`) and live in
`presentation/forms/{user,catalog}_field_validators.dart`; the BLoCs keep their checks behind them.

Four inputs used to be **dropped without a word**, and are now reported under their field:

- a blank category name (creating it did nothing, renaming it closed the field and kept the old
  name);
- a mistyped reorder level (the product kept the old one);
- a mistyped chilled surcharge or link quantity in the packaging dialog (kept the old value).

Also: `SaveProductUseCase` refuses a blank product name (code `name`), the check behind the form,
and the packaging dialog's single "name and factor" message became one message per field. The
quick add form's category buttons carry their error through a `FormField`. The form sits outside
the `KeyedSubtree` that resets the entry after a chained save, because a `GlobalKey` form inside it
would be moved, not rebuilt, and would keep the previous product's text.

**Text limits (BR-119, D12's first item):** the developer chose the recommended option: names 60,
reasons and notes 200, barcode 32, with a counter only from 80% of the limit. **Reason:** the limits are
there to stop a held key or a paste, not to restrict what she normally types; the counter stays
hidden until it is useful, so short fields look as they did.

The separators of D9's PR #6 addition moved to `AppStrings.detailSeparator`, and
`CatalogStrings.detailSeparator` was removed.

### 2026-12-10 — The PR #6 review: eight suggestions, six taken in the PR

The review council approved PR #6 with no blocking issue and eight suggestions, all checked against
the code and all real. The developer approved this split on 2026-12-10:

- **Taken in the PR:**
  - S1, BR-76 in the datasource: a movement on a session from an earlier business day is refused
    with `BR-76` inside the transaction. The screen only re-checks when something changes, so a
    screen left open past the cutoff could write into last night's session. The time comes from an
    injected `Clock`, so the rule is tested at 09:00 next day, 04:59 next day, and the close still
    allowed.
  - S2, the BR-77 comments described a "confirm and resend" path that does not exist; they now say
    what happens (the dialog asks first; the refusal guards a figure that dropped meanwhile).
  - S4, the invariant tests assert the SQLite constraint code (unique or check), use a valid float,
    and carry the names `04-invariants.md` requires.
  - S5, the four reads behind one emission run in one transaction.
  - S6, "Overdraw" is in the glossary and the lexicon.
  - S7, `AppStrings.detailSeparator`, used by the cash rows.
  - Minor: a router test that the assistant reaches `/cash` (BR-110), and a test of
    `CashStatusEntry`.
- **Recorded as debt:** S3 (the index) as D10, S8 (the outbox copies) as D11, and the two minor
  gaps (`maxLength`, INV-15 and `deleted_at`) as D12. The catalog and users separators join D9.

**Reason for the split:** what stayed out either needs a schema migration (D10, D12) or touches the
catalog and users features (D11, D9), and each has a closing condition before the sales screen.

### 2026-12-10 — A close that does not balance asks to confirm (BR-72)

Raised in the walkthrough as "the close does not check that the count balances; it lets me save a
different amount". That part is by design and stays: BR-72 stores the variance as typed, and
refusing the close would push her to type the expected figure and hide a real shortfall. What was
weak is that a count that did not balance was stored with **one press**, so a typo (`6` for `60`)
became a permanent shortfall. The developer chose, among three options (leave it, confirm, confirm
and require the note), to **confirm**: the first press shows "Faltan / Sobran", the expected and the
counted amounts, and the button becomes "Cerrar igual"; editing the count withdraws it. The note
stays optional. **Reason:** it catches the typo at the one irreversible step without adding friction
to a close that balances or forcing an explanation she may not have at night. Same pattern as
BR-77's withdrawal warning. Written into BR-72 and F6 step 5.

### 2026-12-10 — Forms show each error under its field, on Save, then live (ADR-0039)

Found in the same walkthrough. In the withdrawal dialog, an amount of 0 and an empty reason showed
the amount's message **under the reason**, and the reason's message only after a second press of
Save. Every form in the app had the same pattern, copied and never decided: one message, the first
failure only, at the end of the form. The developer asked for one standard for the whole project,
evaluated from the shopkeeper's side, and approved it on 2026-12-10:

- each message under its own field, with the red border;
- nothing red before the first Save; Save checks every field at once and moves the keyboard to the
  first one that failed; a field that failed is checked again as she types;
- Save stays enabled (a grey button does not say what is missing);
- errors of no field above the buttons; BR-77's warning stays a confirmation.

**Reason:** the message next to its field, all of them in one press, and the visible moment it is
fixed are the three things the old pattern lacked, and they matter most for a user who is not at
ease with computers. The rejected alternatives (disabled Save with live errors, checking on leaving
a field, a form library) and why are in ADR-0039.

Done in this branch for the three cash dialogs, with the shared `validateAndFocusFirstError` in
`core/design_system/forms/` and the theme's `focusedErrorBorder`. **The developer chose to migrate
the users and catalog forms in a separate pull request** after this one, so the cash review stays
readable: that is D9.

### 2026-12-10 — The opening float must be more than zero (BR-70)

The first version of the cash slice accepted an opening float of S/ 0.00, on the assumption that a
drawer may start empty; nothing in `docs/domain/` said so, and nobody had decided it. The developer
found it in the manual walkthrough and decided on 2026-12-10 that opening asks for more than zero.
**Reason:** a zero float is far more likely a skipped or mistyped count than a real empty drawer,
and every expected figure of the day is built on it. Enforced by
`OpenCashSessionUseCase` and by the open dialog, with a test each. The counted amount at close
still accepts zero, which is a real count. Written into BR-70.

### 2026-12-10 — The printing layer may be written before the printer test

`docs/hardware/escpos-printer.md` said "do not write the printing layer until this is confirmed".
The owner relaxed it on 2026-12-10. **Reason:** nobody can run the self-test before 2026-12-27 (the
store's owner is not able to, and the developer is away until then), and the sellers' listings for
the `MHT-L80G` give its command set as "TSPL/ESC/POS", so ESC/POS is very likely available. The
layer is written for ESC/POS behind its domain contract with the `FakePrinter` (ADR-0028), so a wrong
guess costs the byte renderer only.

What did not change: open question 1 stays open until the self-test page is read on the unit, and
no PR may claim printing works on the store's printer before that. The old sentence is kept struck
through in the hardware doc, with this date.

### 2026-12-10 — The cash session: four start-of-day and close questions answered (BR-75 to BR-78)

Before writing the cash slice, four cases were missing from `docs/domain/` (CLAUDE.md: stop and
ask). The owner chose the recommended option each time:

- **BR-75 — after signing in with no open session,** the app offers to open one, asking for the
  float. She may answer "Ahora no" and keep using the catalog; it asks once per sign-in, not again
  on every screen. *The reason given with the option:* she often signs in before counting the drawer, and a question she cannot
  dismiss would push her to type a made-up float.
- **BR-76 — a session left open from an earlier business day** must be closed, with its count,
  before selling. It is never closed on its own. *The reason given with the option:* an automatic close would invent the count,
  and the variance is the one figure that must be hers.
- **BR-77 — a withdrawal larger than the expected cash** warns with both amounts and asks her to
  confirm; once confirmed it is recorded as typed. *The reason given with the option:* the system's figure can be wrong (a sale
  not rung up), so blocking would stop a real payment; the difference shows in the count.
- **BR-78 — the count at close is one total,** not a count by denomination. *The reason given with the option:* that is how she
  counts today, and the variance needs only the total.

The rules are in `02-business-rules.md` and F6 in `03-operational-flows.md`. The glossary gained
"earlier-day session" (*caja de un día anterior*); the lexicon its row.

### 2026-12-09 — PR #5 review answered: one blocker fixed, three questions decided, thirteen suggestions taken

**Decided:** the owner asked for every finding of the council audit on PR #5 to be resolved in the
PR. The work finished on 2026-12-10.

**Blocker:**

- **B1.** Catalog commands reached the repository with no role check, so BR-113 rested on the UI
  alone. The review named four; there were six: product activate/deactivate, packaging
  activate/deactivate, create category, rename category, reorder categories, and bulk load's undo.
  Each now goes through a use case that checks `editCatalog` first (`SetProductActiveUseCase`,
  `SetPackagingActiveUseCase`, `CreateCategoryUseCase`, `RenameCategoryUseCase`,
  `ReorderCategoriesUseCase`). The category name check moved out of the BLoC into
  `CategoryNameRule`.

**Questions, answered by the owner:**

- **Q1 → BR-117.** After five wrong PINs in a row the user waits 30 s, doubling with every further
  wrong PIN up to 15 min. It is a wait, never a lock-out, and it is kept in the database so closing
  the app does not clear it: schema v4 adds `users.failed_pin_attempts` and
  `users.pin_locked_until`. A right PIN, a recovered PIN or a PIN set by the administrator clears
  both. During the wait the PIN is not even hashed. Closes D7.1.
- **Q2 → BR-118.** Changing an administrator's PIN asks for her current PIN; a wrong one counts
  towards BR-117. An assistant's PIN needs none: the administrator sets it.
- **Q3.** The demo users go in only when the database is empty or its store is the demo store, and
  the demo catalog only when the database is empty. A `SEED=demo` build launched by mistake on the
  store's PC adds nothing. Recorded in `03-test-data.md`.

**Suggestions:**

- **S1.** Delete (not Backspace) over a dash in the recovery code field deletes the character
  after it and leaves the cursor where it was.
- **S2.** Recovery only matches active administrators.
- **S3.** Factory reset signs out whoever was signed in: their user no longer exists.
- **S4.** Not fixed: recorded as D8, since no screen can rename a signed-in user yet.
- **S5.** `StartSessionUseCase` is now the only way into `CurrentUser`: sign-in by PIN, the first
  administrator and a recovered PIN all end there, and it refuses an inactive user.
- **S6.** The PIN length lives in one constant, `UserInputRules.pinLength`.
- **S7.** Every business refusal in users is raised in the datasource, inside the transaction, and
  the repository only re-propagates. INV-24 says so now. The users page also hides "Desactivar" on
  the last active administrator.
- **S8.** The schema v3 commit is `3cdd2af`; `0a9d474` was its hash before the rebase.
- **S9.** No PIN or recovery code can reach a log: params, events, the sign-in state and
  `AdminWithRecoveryCode` have a `toString` that leaves them out, with tests.
- **S10, S11.** Mirrored tests for every users unit that had none; see D4.
- **S12.** The v3 step's refusal on non-empty tables is tested for `cash_sessions`,
  `cash_movements` and `purchases`, not only `sales`.
- **S13.** A chained v1 → v4 migration test, shape and data.

**Found on the way:** the v3 step created `users` from the live table class, so after v4 it would
have created the new columns early and the v4 step would have failed on a duplicate column. The
step now uses a frozen copy of the v3 DDL. Any future change to `sales`, `cash_sessions`,
`cash_movements` or `purchases` must freeze that step's `alterTable` calls the same way.

### 2026-12-09 — Phase 2 starts with users and PIN: four design questions answered

Asked before writing the slice, answered by the owner the same day:

1. **The first administrator** is created on a minimal "Crear administrador" screen, shown when
   there are no users: name, the PIN twice, then the recovery code shown once. The Phase 3
   first-run wizard absorbs it later. The demo seed creates one administrator and one assistant
   with known PINs (`03-test-data.md`, "Users").
2. **Signing in** is picking a name from buttons, then typing the 4-digit PIN. PINs need not be
   unique, since the name identifies the user, and a PIN is never shown back.
3. **The "who did it" columns are `NOT NULL`**, added by rebuilding the tables in the v3 step. That
   was safe because the tables they go on were empty in every database that existed (the step
   checks this and refuses otherwise), except `products`, where the column is nullable on purpose.
4. **The assistant sees the catalog read-only.** "Nuevo producto", "Editar", "Carga masiva",
   "Categorías" and "Desactivar" are hidden; a route reached anyway shows "Necesita al
   administrador" (BR-113). Quick add from an unknown barcode during a sale stays open to her
   (BR-114): the use case already allows it and marks the product for review, but the sale
   screen that will offer it does not exist yet.

The slice was then walked by the owner in the running app and approved the same day, with one
finding: **the recovery code field now masks the code as she types** (`RECU` → `RECU-P`), so the
screen matches the paper. Dashes typed by hand are accepted too, and the use case still strips them.

### 2026-12-09 — PR #3 review answered: two blockers fixed, twelve suggestions taken

**Decided:** the owner asked for every finding of the council audit on PR #3 to be fixed in the
PR, suggestions included.

**Blockers:**

- **B1.** ↑ ↓ in the catalog could leave the selected row off screen past about row 40. Each row
  was 1 px taller than the scroll arithmetic assumed, because of the divider between rows. The
  list now enforces the row height with `itemExtent`, and each row draws its own bottom rule.
  `catalog_table_test.dart` selects rows 20 to 79 of 80; it failed on the old table at row 20.
- **B2.** Reactivating a packaging and ticking "Por defecto" in the same dialog lost the default.
  The stream reconcile copied the stored default onto every draft packaging. It now takes the
  server's default only when the server moved it and she has not picked her own. That also stops
  an unrelated catalog write from undoing an unsaved default. The default is a radio in the draft,
  and the dialog will not tick it on an inactive packaging.

**Suggestions:**

- **S2.** The decision about the dialog result moved from the page into `ProductFormBloc`, and
  `packagingActiveToggled` is gone. A packaging that exists only in the draft has its flag
  drafted, not sent to the repository.
- **S1.** `StockBadge` follows `Product.needsRestock`; negative stock still shows on any product.
- **S3.** Undo and save in bulk load re-read the state after awaiting, and undo is refused while a
  save is in flight.
- **S4.** A hidden selection follows the row the pane shows.
- **S5.** A barcode lookup she typed over is dropped.
- **S6.** `sessionCount` is derived from `sessionAdded`.
- **S7.** `ProductChips` and `PackagingChips` are the one place each set of pills is drawn.
  `PackagingRow` became the `PackagingCard` organism because it now composes a molecule.
- **S8.** "Por reponer" is in the glossary and the lexicon, and "below" became "at or below".
- **S9.** Fixed in `73724a7`.
- **S10.** Seventeen new test files; see D4.
- **S11.** `tool/contrast_palette.dart` holds the palette the tool measures, and
  `test/tool/contrast_palette_test.dart` checks it against `AppColors`. The tool's output is
  byte-identical.

**S12, answered by the owner:**

- The store is in Cusco, and "Licorería Cusco" is the canvas's working title, not a trade name.
  None has been chosen.
- The canvas holds seed data only.
- Both answers are recorded beside the link in ADR-0037.

**Why:** B1 only shows in a catalog past about forty products, which the twelve-product demo seed
never reaches, so the walk in the running app could not have found it.

### 2026-12-09 — PR #3 screens walked in the running app

**Decided:** the owner ran the app on Windows with the demo seed, at 1366×768, used the five
ADR-0038 screens, and accepted them. This closes the "walk the five screens in the running app"
step that the Next concrete step section had asked for since the layouts were written.

**Why it matters:** until then the layouts had been seen only as screenshots from an off-repo
widget harness. **Two changes came out of the walk**, both recorded in ADR-0038 §5 as items 10
and 11 and committed in `22f01cf`:

- **Packaging rows have no buttons.** The whole row opens the packaging dialog. Activating and
  deactivating a packaging became a "Presentación activa" switch in that dialog, locked on for the
  base packaging.
- **"Es un envase" got a help line.** It says only empty bottles or crates charged as a deposit
  qualify.

**Limit:** the demo seed has twelve products, too few to show the PR #3 review's finding B1.

### 2026-12-09 — Phase 1 layouts for 1366×768 (ADR-0038, proposed)

The owner judged the ADR-0037 screens too large and full of gaps next to the design canvas, set the
target at the store PC's **1366×768**, and asked for the canvas's layouts in PR #3. The catalog
became a 40 px table with filter chips and a 400 px detail pane (twelve products on screen instead
of three or four); the product form two columns with a packagings table and an "Envases que
incluye" section; quick add a 680 px panel with category buttons; bulk load an entry beside a list
of what the session added; categories one 760 px column with inline create, rename and product
counts. Widths are `AppSpacing` tokens; the catalog page and product form tests render at
1366×768, so an overflow fails them.

What changed underneath, and why:

- **`Product.needsRestock`** carries BR-64 into the domain, for the "Por reponer" chip.
- **`CatalogBloc` watches the categories** (chip names and counts) and holds the chip and the
  selected row. The search field drives the table: ↑ ↓ select, Enter on an empty field opens.
- **`QuickAddReady.sessionAdded`** lists what bulk load added, newest first; undo removes the entry.
- **`CategoryManagementBloc` watches the catalog** to count products per category.
- **`stockHealthy` deleted**: healthy stock no longer shows a pill, so it lost its consumer.

Eleven deviations from the canvas are listed in ADR-0038 §5, each with its reason (nine when
first written; 10 and 11 were added on the same day, below). The two that
lose information are the catalog pane's "Incluye envases…" line and the table's "Lleva envase"
attribute: the catalog stream does not carry returnable links. The links are visible in the
product form.

### 2026-12-09 — The Cusco visual identity (ADR-0037, proposed)

A redesign was drawn as a design canvas and applied as **values only**: ADR-0010's token names, API
and bans are unchanged, so ADR-0010 is amended rather than superseded. Concept: Cusco's materials
(cal, teja, andesita, San Blas blue, corn), with one decorative element, a tocapu stripe under the
app bar. Font: Archivo, bundled with its OFL licence, tabular figures on every money and quantity
style. Every text pair is measured by `tool/measure_contrast.dart` and passes 4.5:1; three non-text
boundaries fail 1.4.11 and are open questions in the PR, not silent picks.

What it changed besides values, and why:

- **`inactive` was failing contrast** (2.57:1 as text on white) and `warning` as text was 4.24:1.
  Both now pass. Neither was noticed before because nothing measured them.
- **Seven places picked a token by its colour, not its meaning**: the product card (chilled,
  returnable, highlight), the packaging row ("Por defecto", chilled), quick add ("Heredado"), the
  stock badge, the product form's "Guardar" (a `TextButton`, so link blue), and two Material
  defaults that follow `colorScheme.primary`: the switch and the text caret, both teja. They passed
  the grep of ADR-0010 rule 5, because each used a token, but the new palette could not give them
  the right colour. The full list is in ADR-0037 §9. The last three were found only by running the
  app, which is the case for keeping the manual walkthrough.
- **The night set is specified, not built.** CLAUDE.md still says "light theme only". Building it
  means moving widgets off `AppColors` statics onto a `ThemeExtension`, a separate ADR and PR.
- **The dark top bar with tabs is not built.** It is Phase 2's shell (ADR-0013 rule 2).

The owner answered the PR's five open questions the same day:

1. **Input borders darkened** from the design's `#D3CABA` (1.62:1) to `#948B7A` (3.37:1 on white,
   3.02:1 on cal), so every control edge passes WCAG 1.4.11. `#9D9483` was rejected because it fails
   on cal.
2. **Selected rows stay `#E3EEF8`**, not the design's `#F3F7FC`.
3. **Radii and the 48 px scanner field wait for Phase 2.**
4. **The dark top bar waits for the Phase 2 shell.**
5. **Unconsumed tokens deleted** in that PR: `n300`, `n700`, `focusOverlay`, `pressedOverlay`,
   `priceLarge` (ADR-0034).

The owner also judged that the screens look large and full of gaps next to the canvas, and that the
canvas's **layouts** are the way forward. ADR-0037 changed values only, so that is a separate piece
of work. The owner set the target at **1366×768** and asked for it in the same PR: ADR-0038, in the entry above.

Two decisions from the same request, recorded with it:

- **BR-27: payments are in soles only.** USD is out of scope: no currency field, no exchange rate.
  Written down so that the missing column reads as a decision.
- **The seed's fictional address is `Av. Ficticia 123, Cusco`**, so the demo store sits in the same
  city as the design. Still fictional (public repository rule).

### 2026-12-09 — Three Phase 2 business questions answered

The shopkeeper's side answered the questions Phase 2 was waiting on:

- **BR-19: the chilled toggle starts in ambient.** It is off by default. This confirms the
  assumption BR-19 already wrote down.
- **Question 6: crate and bottle deposits are shown separately.** The crate usually comes with
  beer, while returnable soft-drink bottles are handled one by one. This is recorded as the new
  BR-35. UI only.
- **Open question 2: the assistant gets a user of their own, with less power than the
  administrator.** This is decided in principle only. Which actions are restricted, how each person
  signs in, and how users relate to the cash session are still open, and they block the
  `cash_sessions` design. See open question 2.

The printer question, open question 1, is still open; photos are on the way.

**Later the same day, the assistant's details were answered as well, recorded as ADR-0036 and
BR-110 to BR-113:**
- The assistant cannot edit products or prices, nor see reports or margins. Voiding,
  withdrawals and closing the session were offered as restrictions and not chosen.
- Each user has a 4-digit PIN.
- There is one shared cash session, and every operation records its user (option a).

Glossary and lexicon:
- New entries: `User`, `UserRole.admin`, `UserRole.assistant` and `pin`.
- The shopkeeper entry no longer says "not modelled".

Data model:
- `users`, and the eight "who did it" columns, are documented as **planned for Phase 2**.
- Nothing is in the schema yet; it goes in through `/drift-migration` before the first cash
  session exists.

CLAUDE.md: the "one user, one PC" premise is updated.

BR-111's "on start and on *Cambiar usuario*" and BR-113's "hidden, not refused after the fact"
are the model's proposals, accepted as defaults; the shopkeeper may revise them. The three
follow-ups this entry first listed as open were answered later the same day; see the next entry.

### 2026-12-09 — Open question 2 closed: the three assistant follow-ups answered (BR-114 to BR-116)

Closed with the shopkeeper's answers, which complete ADR-0036:

- **BR-114, unknown barcode during a sale:** the assistant creates the product with a price, and it
  is marked **pending review** for the administrator. *Why:* a sale must not stop at the counter
  because the product is missing, and the administrator keeps the last word on prices.
- **BR-115, purchases:** administrator-only, unless the administrator types her PIN on the spot.
  *Why:* recording a purchase shows the cost, and cost is what margins are made of.
- **BR-116, forgotten administrator PIN:** recovered with a one-time **recovery code** shown by the
  first-run wizard. *Why:* the wizard is the one moment she is guaranteed to be present, and it
  needs no second device or backend.

Open question 2 is struck through above, with its original text kept. Still to settle before Phase 2
builds the PIN, from the PR #2 review: a failed-attempt limit, the recovery code's length and who may
enter it, and naming a slow hash.

### 2026-12-09 — D6.1 closed: un-flagging a returnable cascades, after she confirms

**The shopkeeper decided D6.1**, the business question the PR #1 review left open: un-flagging a
product as returnable while packagings link it should **warn her that it will remove those links and
ask whether she agrees**. That means cascade, not block.

- **Data.** `CatalogRepository.findPackagingsLinkingTo` lists the packagings that link a returnable,
  grouped under their products. `saveProduct`, when it updates a product to `is_returnable = 0`,
  hard-deletes every live link pointing at it, writing an outbox row for each. This happens in the
  same transaction as the product update. INV-08 in `docs/domain/04-invariants.md` now describes
  both sides of clause 1.
- **Form.** On save, `ProductFormBloc` checks for linking packagings first. If there are any, it
  writes nothing and sets `packagingsToUnlink`. The page then shows a dialog listing
  `product · packaging` with "Cancelar" and "Sí, quitar enlaces".
  - Confirming saves (`unlinkConfirmed`).
  - Backing out, including dismissing the dialog, marks the product returnable again and saves
    nothing (`unlinkDeclined`). It is not named "cancelled" because `Cancel` is a glossary false
    friend.
  - The packagings themselves are kept; only their deposit links go.

**The PR #1 follow-up review's suggestion was taken in the same branch.** The suggestion: the
`ProductFormFailure` state leaves the back button as the only way out, and a retry would help when
the read failure is transient, such as a database locked during a backup. The failure notice now
has a "Reintentar" action (`retryRequested`). It re-runs the same load from the top and fails again
if the links still cannot be read. It never falls back to an empty draft, which would bring back
the data loss that state exists to prevent.

The regression tests fail without the fix:
- Disabling the cascade call fails the datasource test.
- Skipping the confirmation step fails four BLoC tests.

21 new tests in total; 389 pass.

### 2026-12-08 — PR #1 review: two blockers fixed, six suggestions taken, eight deferred

A review of PR #1 confirmed two defects by reading the code, both now fixed with regression tests
that fail without the fix:

- **Editing a packaging deleted its stored returnable links** (INV-08 data loss). The product form
  seeded its draft with no links, and `saveProduct` *replaces* the links of every packaging in the
  map — so re-saving a packaging, even just for its price, deleted them. New
  `CatalogRepository.findReturnableLinks`; the form loads them before seeding, and **refuses to
  open** (new `ProductFormState.failure`) if they cannot be read, rather than open in a state whose
  save would destroy data. This also means the 2026-12-08 walkthrough's "opening a packaging's
  returnable links" passed without noticing they were absent for stored links — the walkthrough
  did not catch it; the review did.
- **Quick add without a barcode stored `''`, not `NULL`**, so the second barcode-less product hit
  INV-04's unique index. Normalised in `QuickAddProductUseCase`.

Six suggestions were taken in the same PR: a product edit now writes only the form's own columns
and bumps `updated_at` (it used to write back the opening snapshot, reverting stock, cost and
activation changed meanwhile); `Money.parse` rejects `NaN`, `Infinity` and anything over
`Money.maxCentimos`; category create/rename reject blank names and trim; the `' · '` literal moved
to `CatalogStrings.detailSeparator`; both workflows declare `permissions: contents: read`. The
remaining eight are D6, each with its reason and its phase.

### 2026-12-08 — Windows becomes the development target (ADR-0035)

**ADR-0035 supersedes ADR-0032** (2026-12-08), closing open question 5 the day it was opened. The
developer confirmed that macOS was the development target only because no Windows machine was at
hand when the project started; the system runs on Windows and the final tests will too. The Mac
remains available for checks. So: Windows is the development and deployment target, macOS must keep
compiling and is checked by a new CI workflow (`macos.yml`) rather than by hand, and ADR-0028's
contracts-with-fakes rule is unchanged. CLAUDE.md, the README, the ADR index and the Windows
workflow's comment were updated to point at ADR-0035; ADR-0032 itself only changed its status line,
as the ADR process requires.

### 2026-12-08 — Phase 1 walked through on Windows

**The manual walkthrough of the five Phase 1 screens is done** (2026-12-08), closing the
verification gap the 2026-08-16 session flagged in Health and in "What is half-finished." It ran on
Windows — the first launch on the deployment target — after the 2026-08-16 push's CI came back
green (run 31960605197). It found three things, W1–W3 in "Walkthrough findings," two of them real
widget-level defects that every BLoC test had passed over; all three closed the same day with
regression tests. A fourth, W4, is a flaky test and stays open.

**Sub-screens are nested routes, not siblings** (2026-12-08, W1). Not a new ADR: ADR-0013 already
chose declarative GoRouter and its rule 1 is unchanged. The Phase 1 router declared five flat routes,
which under `context.go` cannot pop; nesting is how declarative GoRouter expresses "this screen sits
on top of that one." Any future section that needs a back button follows the same shape.

**Quick add shows a "create this code" offer without Enter** (2026-12-08, W2 follow-up). Asked for
by the user after confirming Enter worked: a typed digits-only term of 8+ characters with no match
gets the same "Nuevo producto" action BR-93 gives a scan. The 8-digit floor is EAN-8, the same
threshold BR-92 uses. It is an offer, not a lookup — `QuickAddProductUseCase` still decides
duplicates and revivals (BR-04), exactly as on the Enter path.

### 2026-08-16 — Phase 1, catalog write path

**Creation is quick add, exclusively** (2026-08-16). The "Nuevo producto" button and the BR-93
unknown-barcode flow both open the same minimal form; there is no separate full-creation form. The
full product form (`ProductFormBloc`) only ever edits an existing product. Flagged for review in
this session's report to the user — it narrows a literal reading of the roadmap, which could be read
as implying two creation surfaces.

**INV-08 splits across two mechanisms** (`/drift-migration`, `schemaVersion` 2). Its first clause —
`returnable_product_id` points at a product with `is_returnable = 1` — stays code in the repository,
because it needs a live query against another table. Its second clause — no repeated returnable
within one packaging — moved to a partial unique index
(`idx_packaging_returnable ON packaging_returnables(packaging_id, returnable_product_id) WHERE
deleted_at IS NULL`), matching every other conditional-uniqueness invariant in this schema. It had
been declared as code with a note flagging it for review rather than decided unilaterally at Phase
0; this session is that review. `04-invariants.md` records the mechanism and the date.

**The outbox starts filling in Phase 1, not Phase 6.** ADR-0029 rule 1 already required this — the
outbox row is written in the same transaction as the business operation, from v1 — but
`sync_outbox_table.dart`'s doc comment said "empty until Phase 6," contradicting the ADR. The
comment was corrected, not the ADR: Phase 1's `saveProduct`, `setProductActive`,
`setPackagingActive`, and category writes all write their outbox row, with a dedicated test per
write path forcing a mid-transaction failure and asserting nothing survives — neither the business
row nor its outbox entry. What is genuinely deferred to Phase 6 is `SyncService` draining the
outbox, not the writes into it.

**GoRouter (ADR-0013) and a minimal `AppConfig` (ADR-0014) enter Phase 1; the rest of ADR-0014 and
all of ADR-0021 stay deferred**, closing Phase 0's open question 5 with a decision. GoRouter was
adopted in full — five routes, no `StatefulShellRoute` yet, matching the ADR's own note that the
concrete shell is a Phase 2 decision. `AppConfig` was built in its minimal form: just
`String.fromEnvironment` for the log level, which is the one thing `AppLogger` (ADR-0020) needed.
The rest of ADR-0014 — `.env` files, `flutter_dotenv`, dev/prod database separation — has no
consumer before Phase 3, when a production install first exists to separate from development.
ADR-0021 (`shared_preferences`) has no consumer before Phase 2 (selected printer) and Phase 3
(first-run wizard); building it now would be the literal case ADR-0034 defines as a finding —
declared, unconsumed.

**`.claude/commands/new-feature.md` and `.claude/commands/review-architecture.md` were corrected**,
the same way Phase 0 corrected `/review-architecture` after its first run — this was `/new-feature`'s
first real use. `new-feature.md`'s domain-import allowlist was too narrow: it said `domain/` may
import only `core/error`, `core/utils/result`, `core/usecase` and annotations, which contradicted
`/review-architecture`'s own P1 definition (Flutter, `data/`, `core/design_system`, another feature)
and would have blocked `core/utils/id_generator.dart` and the feature's own `constants/` — both
needed for `SaveProductUseCase`/`QuickAddProductUseCase` to assemble an aggregate and construct
`AppError.validation`/`.business` per ADR-0004 rule 2. Widened with the reasoning written down, not
left as a silent divergence between the two documents. `review-architecture.md` gained two entries:
an explicit P5 exclusion for `AppLogger`'s own write-failure `catchError` (documented, deliberate,
not a business-error silencer), and a new check for unreferenced `static const` members on the token
classes, added after this session's review found four orphaned `CatalogStrings` entries by hand —
each one's *concept* had a real test, which is exactly why coverage did not catch the string itself
going unused.

### 2026-08-15 — Phase 0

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

### 2026-12-11 — D15 was committed to a branch that had already been merged

**What happened.** The PR #11 re-audit left one nit, and the developer asked for it to be noted as
debt. The note was committed as `1318b9f` at 11:35:23. PR #11 had been merged at 11:35:12, at
`50c7529`. The commit was on the branch and not on `main`, and the branch was then deleted. This file
went on citing D15 with no entry behind it, and the developer had been told it was noted.

**How it was caught.** The PR #12 review found the citation with nothing behind it. The commit was
still in the local reflog, and the entry was restored from it, word for word.

**What it suggests.** A branch is deleted only after checking that nothing on it is missing from
`main`: `git diff main <branch>` must be empty. `git branch -d` refuses a branch like that one, and
after a squash merge it refuses every branch, so the refusal alone says nothing.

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

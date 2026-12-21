# Roadmap by phase

Every phase has a verifiable exit criterion. **No phase is left without meeting it.** The classic
mistake in projects like this is building broad and discovering in week 10 that the foundations do
not hold.

Estimates assume part-time work by one person.

---

## Phase 0 — Foundations

**2 weeks**

No business UI. Only the skeleton everything else is built on.

- Flutter Desktop Windows project with the structure from ADR-0001
- Cross-cutting core: `Result<T,E>`, `AppError` taxonomy, `UseCase` contract, DI with
  GetIt+Injectable, design tokens and theme
- **Complete drift schema** per `docs/domain/01-data-model.md`
- Migration infrastructure: `MigrationStrategy`, `drift_schemas/`, automatic prior backup
- `BaseLocalDataSource` mapping drift exceptions to `AppError.persistence`
- Fictional data seeds and a factory reset command
- `analysis_options.yaml` with real rules enabled
- **Windows CI green** (`.github/workflows/windows.yml`): the workflow already exists and runs
  analyze, test and `build windows --release` on `windows-latest`, publishing the binary as an
  artifact. Its codegen step is skipped until `build_runner` becomes a dependency in this phase —
  adding it is what switches the step on, and from then on CI proves the repository is buildable
  from a fresh clone (ADR-0016 rule 3, ADR-0032)
- `catalog` feature, **read-only**, end to end, as the template for the rest

**Where the Phase 0 / Phase 1 cut falls**

`catalog` appears in both phases and it is worth not confusing them. In Phase 0 **only the read
path** is built, because the goal is not a usable catalog but a complete vertical slice that serves
as a template and proves the architecture closes:

| Phase 0 — read only | Phase 1 — write |
|---|---|
| Tables, entities and DAOs for `products`, `packagings`, `categories` | Create, edit, soft-delete |
| Repository with `Stream<List<Product>>` via `watch` (ADR-0022) | Commands returning `Future<Result<…>>` |
| On-screen listing, with in-memory name search | Forms and validation |
| Seeds load the data | The shopkeeper creates it |
| INV-01, 03, 04, 06, 09, 18, 21 | INV-02, 05, 07, 08 |

If a product form appears in Phase 0, the cut has been broken. Writing goes into Phase 1 whole,
with its creation invariants.

**Exit criteria**
- `flutter analyze` and `flutter test` clean
- `flutter run -d macos` launches the app (ADR-0032: this is a defect if it fails, not a limitation)
- The Windows CI workflow is green, including its codegen step, and publishes a release artifact
- A migration test exists that runs v1 from scratch
- **A round-trip test per table**: build the entity, insert it, read it back, and compare by
  structural equality. It catches unmapped columns regardless of whether the parameter is
  `required`, and it is the direct verification that `build.yaml` is doing its job — an empty
  insertable fails it immediately, at build time rather than in front of the shopkeeper
- The `parameters` table is seeded with its eight rows
- The invariants marked **Phase 0** in `docs/domain/04-invariants.md` have their tests and pass
- `/review-architecture` on `catalog` reports no blockers

**Prior blockers:** none. The `@UseRowClass` + Freezed spike was resolved on 2026-08-15 in favour of
ADR-0023 as written; see the spike section of `docs/plan/status.md`.

---

## Phase 1 — Usable catalog

**2 weeks**

This is where all catalog **writing** goes, which Phase 0 deliberately left out.

- Create, edit and soft-delete products, packagings and categories
- Managing returnables and `packaging_returnables`
- Search by name and by barcode
- HID scanner integration with the detection heuristic
- **Quick add** from an unknown scanned barcode (BR-93)
- "Bulk load" mode: chained quick add for walking the shop

**Exit criteria**
- 10 real products can be created with the scanner in under 5 minutes
- An unknown barcode opens quick add and returns to the flow without losing context

---

## Phase 2 — Selling and cash

**4 weeks** — the longest phase, and the one that decides whether the system gets used

- Opening and closing the cash session with a cash count
- Sales screen operable **by keyboard alone** (F1 in the operational flows)
- Cart with chilled toggle and returnable control with partial exchange
- Checkout with mixed payment and change calculation
- Tab with a balance per customer
- Voiding a sale from the current session
- Rendering the receipt to ESC/POS bytes
- Print queue with retries and visible status
- Cash drawer opening

**Exit criteria**
- A complete 5-line sale is recorded in under 30 seconds without touching the mouse
- Unplugging the printer mid-sale does not prevent completing it
- The cash session balances over a simulated day of 40 sales

**Prior blockers:** ESC/POS vs TSPL confirmation.

---

## Phase 3 — Going live

**1 week of development + 1 day on site**

This phase is not code. It is the one that decides whether the project survives.

- First-run wizard (F10)
- Automatic backup to a visible folder + copy to USB
- Installer with Inno Setup
- **Guided shop-scanning session**: walking the premises loading the 50–70 products with barcode,
  name and price
- Stocktake of one product from the catalog (F8): the first count and later corrections
- A second pass of `opening_stock` for the quantities, counted with that stocktake
- A week of piloting in parallel with the notebook

**Exit criteria**
- The real catalog holds **≥50 products**, each with a barcode and a price
- **≥30 real sales** have been recorded in the system, made at the counter
- A backup exists that is less than 24 hours old

> Budget 8–15 hours for catalog loading alone. Done without a plan, the system starts with bad data
> and loses her trust in the first week.

---

## Phase 4 — Purchases and inventory

**2 weeks**

- Merchandise intake by pack with weighted average cost (F5)
- Suppliers
- Shrinkage, adjustment, own use and external withdrawal
- Restocking panel by reorder level
- Warning when price falls below cost (BR-66)

**Exit criteria**
- A purchase of 10 products in packs is recorded in under 10 minutes
- Average cost reflects correctly after two purchases at different prices

---

## Phase 5 — Reports

**2 weeks**

- Reports by day, week and month, grouped by **business day**
- Gross margin from snapshots
- Best sellers and non-moving products
- Sales by payment method and by hour
- Revenue attributable to the chilled surcharge
- ~~NRUS status indicator and threshold alert~~ Not in this version (decided 2026-12-21)
- CSV export

**Exit criteria**
- The **six reports of BR-101** return correct data against the seeded set of 200 sales in
  `docs/domain/03-test-data.md`: sales by day/week/month grouped by business day, gross margin,
  best sellers, non-moving products, sales by payment method and by hour, and chilled-surcharge
  revenue
- ~~The month-to-date total against the threshold turns the status indicator amber with the seeded
  set (~75%)~~ Not in this version, with the NRUS indicator (decided 2026-12-21)

---

## Phase 6 — Cloud (optional)

**2–3 weeks**

Only if it is genuinely needed. Phase 3 already solved backup, which is the real fear.

- Outbox sync to Supabase, triggered on detecting internet
- Report views from the phone, **read only**
- Pending-sync indicator

**Does not include** selling from the phone. That introduces concurrent writes on stock and is a
different project.

---

## Summary

| Phase | Duration | Delivers |
|---|---|---|
| 0 — Foundations | 2 wks | Skeleton and schema |
| 1 — Catalog | 2 wks | Products and scanner |
| 2 — Selling and cash | 4 wks | **Usable system** |
| 3 — Going live | 1 wk + on-site day | **System in production** |
| 4 — Purchases | 2 wks | Real inventory |
| 5 — Reports | 2 wks | Business decisions |
| 6 — Cloud | 2–3 wks | Optional |

**Total to production: 9 weeks.** To the complete system: 13.

The milestone that matters is the end of Phase 3. Everything after it improves a system that is
already running; everything before it is a promise.

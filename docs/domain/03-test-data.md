# Test data

The seeds serve two purposes, and the second matters more than the first.

1. Allow development and demos without the store's PC.
2. **Exercise every edge case in the domain.** A seed with ten ordinary products is worthless: the
   bugs live in the returnable with a partial exchange, in the sale after midnight and in the pack
   with no barcode.

They load with `--dart-define=SEED=demo`. Without that flag the database starts empty.
`--dart-define=SEED=history` loads the same data and then the "Seeded history" below.

---

## Which blocks exist when — decided 2026-08-15

This document describes the seed in full. The seed is **built in two instalments**, and the split is
recorded here so the document never describes data the code does not produce.

| Block | Phase | Why |
|---|---|---|
| `store`, `parameters`, categories, products, packagings, `packaging_returnables`, customers, suppliers, `opening_stock` movements | **0** | Everything `catalog` reads, plus the eight regulatory rows Phase 0's exit criteria require. |
| `users` — one administrator and one assistant, see "Users" below | **2** (added 2026-12-09) | Nothing opens without signing in from Phase 2 on (BR-111), so a demo without users is a demo that cannot be used. |
| What two customers already owed, see "Customers" below | **2** (added 2026-12-12) | The Clientes tab needs a debt to show, and one over its limit. |
| The 200 sales, the 45 cash sessions, the 6 purchases, and the shrinkage / own-use / external-withdrawal movements | **2** | Deferred, for two reasons below. Written on 2026-12-21, behind `SEED=history`: see "Seeded history". |

**Why the history is deferred.** The invariants that protect it — INV-10 (payments sum to the
total), INV-11, INV-12, INV-15 (one open session), INV-17, INV-22, INV-23 — are all Phase 2. A
generator written now would have to uphold them on its own: a second set of rules, untested, running
in parallel with the real ones. When Phase 2 implements the real ones and the two disagree, the
defect surfaces in the data and gets investigated in the code. The second reason is simpler: nothing
in Phase 0 reads a sale. `catalog` lists products.

**How it gets written in Phase 2.** Through the **real write path** — the repositories and their
transactional methods — never through raw drift companions. That way the invariants that exist by
then protect the seeded history, and seeding doubles as an exercise of the path that records a sale.

**What the Phase 0 seed owes in the meantime.** Its output must satisfy **all 26 invariants** of
`04-invariants.md` (23 when this was written; INV-24 and INV-25 came with `users` in schema v3, and
INV-26 with the suppliers in Phase 4),
including the ones with no enforcing code yet, and there is a test that asserts exactly that. Phase 0 seeds *do* write with raw companions, so nothing else would stop a seeded
product from lacking its factor-1 packaging.

---

## Rules for the fictional data

**Every piece of business data is invented and obviously fake.** This is the practical defence
against real data leaking into a public repository.

| Field | Mandatory value |
|---|---|
| `trade_name` | `Licorería Demo` |
| `ruc` | `00000000000` — invalid on purpose |
| `address` | `Av. Ficticia 123, Cusco` |
| `phone` | `999999999` |
| `nrus_category` | `2` |
| `cutoff_hour` | `300` (05:00) |
| `discount_enabled` | `0` |

**The demo store's RUC is refused by "Datos de la tienda"** (BR-122), so correcting anything there on the demo
data asks for another RUC first. That is accepted (decided 2026-12-13): all zeros is seen at a glance to be
nobody's. To try the form, type `10000000006`, the one the tests use.

Customer names: `Cliente Uno`, `Cliente Dos`, `Cliente Tres`. Never real people's names, not even
common ones.

Product brands: real Peruvian market brands are used (Pilsen, Cielo, Kola Real) because the catalog
has to be recognizable when testing. They are not attributed to the store and carry no real
prices — prices are round and toy-like.

Note that the seeded content stays in Spanish: it is shopkeeper-facing data displayed on screen and
on the receipt, not identifiers.

---

## Catalog

Twelve products, chosen to cover every problematic combination in the model.

### Categories

`Cerveza`, `Gaseosa`, `Agua`, `Ron`, `Envases`

### Products and packagings

| # | Product | Category | `is_chillable` | Packagings | Case covered |
|---|---|---|---|---|---|
| 1 | Cerveza Pilsen 650ml retornable | Cerveza | yes | Unidad (f1, EAN, S/4.00, chilled S/1.00) · Jaba x12 (f12, no barcode, S/45.00, chilled S/5.00) | **The central case**: returnable, two returnable types, surcharge that does not scale |
| 2 | Cerveza Pilsen 355ml lata | Cerveza | yes | Unidad (f1, EAN, S/3.50, chilled S/0.50) · Six-pack (f6, EAN, S/20.00, chilled S/2.00) | Same commercial brand as #1 but a **different product**; both packagings have barcodes |
| 3 | Cerveza Cusqueña 620ml retornable | Cerveza | yes | Unidad (f1, EAN, S/5.00, chilled S/1.00) · Jaba x12 (f12, no barcode, S/55.00, chilled S/5.00) | Second returnable, shares a returnable type with #1 |
| 4 | Agua Cielo 625ml | Agua | yes | Unidad (f1, EAN, S/1.50, chilled S/0.50) · Paquete x15 (f15, **no barcode**, S/18.00, **no surcharge**) | Pack with no barcode; a packaging that does not allow chilling even though the product does |
| 5 | Gaseosa Kola Real 3L | Gaseosa | no | Unidad (f1, EAN, S/6.00) | Product that cannot be chilled: the toggle must not appear |
| 6 | Gaseosa Inca Kola 500ml | Gaseosa | yes | Unidad (f1, EAN, S/2.50, chilled S/0.50) · Paquete x12 (f12, no barcode, S/26.00, no surcharge) | Same as #4, different category |
| 7 | Ron Cartavio 750ml | Ron | no | Unidad (f1, EAN, S/28.00) | Expensive product with no chilling; used to test the S/700 threshold by quantity |
| 8 | Gaseosa Guaraná 1.5L | Gaseosa | yes | Unidad (f1, EAN, S/4.50, chilled S/1.00) | Product seeded **below its reorder level** |
| 9 | Cerveza Pilsen 305ml | Cerveza | yes | Unidad (f1, EAN, S/3.00, chilled S/0.50) | Product with **zero stock** |
| 10 | Agua San Luis 2.5L | Agua | no | Unidad (f1, EAN, S/3.50) · Paquete x6 (f6, no barcode, S/19.00) | **Inactive** product: hidden from the POS but keeps history |
| 11 | Botella 650ml retornable | Envases | no | Unidad (f1, no barcode, S/2.00) | **Returnable**: `is_returnable = 1`, its price is the deposit |
| 12 | Jaba plástica x12 | Envases | no | Unidad (f1, no barcode, S/8.00) | **Returnable**: the crate, with a different deposit from the bottle |

### Returnable relations

| Packaging | Returnable | Quantity |
|---|---|---|
| Pilsen 650ml → Unidad | Botella 650ml retornable | 1 |
| Pilsen 650ml → Jaba x12 | Botella 650ml retornable | 12 |
| Pilsen 650ml → Jaba x12 | Jaba plástica x12 | 1 |
| Cusqueña 620ml → Unidad | Botella 650ml retornable | 1 |
| Cusqueña 620ml → Jaba x12 | Botella 650ml retornable | 12 |
| Cusqueña 620ml → Jaba x12 | Jaba plástica x12 | 1 |

That #1 and #3 share a returnable type is deliberate: it verifies that returnable stock is global
and not per product.

---

## Customers

| Name | `tab_enabled` | `credit_limit` | Seeded `tab_balance` |
|---|---|---|---|
| Cliente Uno | yes | S/200.00 | S/45.00 |
| Cliente Dos | yes | S/100.00 | **S/120.00** — over the limit, to test the warning |
| Cliente Tres | no | 0 | 0 |

The balances are seeded since 2026-12-12, each as a prior debt (BR-84) noted "Del cuaderno" and
recorded by the administrator, through the app's own writer of tab movements, so INV-22 holds.
Until then the three customers were seeded with a balance of zero.

---

## Suppliers

`Distribuidora Demo SAC` (RUC `20000000001`, fictional and passing BR-122's check digit) and
`Proveedor Sin RUC` (to test the nullable field). *Until 2026-12-16 the first one's RUC was
`00000000000`, which fails the check digit; a demo database created before keeps it until it is
created again (spec suppliers).*

---

## Users

Added 2026-12-09 with schema v3 (ADR-0036). The PINs and the code are public on purpose: they are
in this document and in the source, and a demo database is never the store's.

| Name | Role | PIN | Recovery code |
|---|---|---|---|
| Dueña Demo | administrator | `1234` | `RECU-PERA-2345` |
| Asistente Demo | assistant | `5678` | — (INV-25: an assistant has none) |

Two of them, one per role, so the demo shows both the full catalog and the read-only one (BR-113),
and the sign-in screen shows its list of names rather than going straight to the PIN.

**Seeded on their own condition.** The users go in whenever the `users` table is empty, even if the
catalog is already there. A development database from before Phase 2 gains them on its next
`SEED=demo` run; without that it would open on "Crear administrador" with its catalog behind it.

**Only into a demo database.** Decided by the shopkeeper on 2026-12-09 (PR #5 review, question 3).
The users go in only when the database is empty, or when its store is the demo store
(`Licorería Demo`). A `SEED=demo` build launched by mistake on the store's PC must never add an
administrator with a public PIN beside her real catalog. For the same reason the catalog goes in
only when the database is empty: a store set up by the wizard with no products yet is hers, and
the seed leaves it alone.

**The hashes are precomputed constants with fixed salts**, so seeding does not spend PBKDF2 time on
every run or test. That is acceptable for these PINs and nowhere else, because they are public.
`demo_seed_test.dart` proves each hash verifies against the PIN and code in the table above.

---

## Seeded history

> **Written on 2026-12-21** (spec business-reports), in `history_seed.dart`, behind
> `--dart-define=SEED=history`. It was deferred until then: see "Which blocks exist when" at the top
> of this document.

**How it loads.** A flag of its own, so that `SEED=demo` keeps untouched stock, no sales and no open
session. It loads the demo data, dated before the history, and then the history, only into the demo
store with no sale and no cash session. It is written through the app's own datasources, in one
transaction, and leaves no receipt waiting to print. Its dates come from a clock and nothing in it is
random: two runs at the same moment differ only in their ids. Some sales come before their product's
first purchase, so that they have no cost, and most after.

**Two things below are not in it:** the returnable refunds, because nothing in the app records one
yet, and the month-to-date total for the NRUS indicator, which is not in this version.

Without history the reports cannot be tested, and the reports are half the value of the system.

**Volume:** 200 sales spread across the 45 business days before the seeding date.

**Mandatory distribution:**

| Case | Minimum count | Why |
|---|---|---|
| Sales after midnight (00:00–01:30) | 15 | **Tests the business day.** They must group into the previous day. |
| Sales with at least one chilled line | 60 | Chilled-surcharge revenue report |
| Sales with a crate and full deposits (F3b) | 10 | `is_returnable_line` lines |
| Sales with a full exchange (F3a) | 10 | No deposit lines |
| Sales with a **partial exchange** (F3c) | 5 | The most fragile case in the domain |
| Sales with mixed payment | 15 | `SUM(payments) = total` |
| Tab sales | 8 | Generate no cash movement |
| Voided sales | 5 | Excluded from revenue, visible in history |
| Sales with a Boleta from the book recorded | 12 | Series and number |
| Sales over S/700 with an ID number captured | 2 | BR-42 threshold |
| Returnable refunds without a sale | 3 | Cash out with no sale |
| `own_use` movements | 4 | Stock out with no income |
| `external_withdrawal` movements | 2 | One with cash income, one without |
| `shrinkage` movements | 3 | With a reason |
| Purchases | 6 | Two of the same product at **different prices**, to verify weighted average cost |

**Cash sessions:** 45 closed, one per business day, with mixed variances — most at zero, three
short and two over. The current day's session is left **open**.

**Month-to-date total:** it must land around **75% of the S/8,000 threshold**, so the NRUS status
indicator shows amber without triggering the red alert. It is the only way to see that component
working without manipulating the system date.

---

## Factory reset

Command available from settings, protected by typed confirmation.

1. Copies the current database to `backups/pre-reset-{timestamp}.sqlite`.
2. Drops all business tables.
3. Keeps `parameters` (regulatory thresholds are not business data).
4. Leaves `store` empty, so restarting launches the first-run wizard.
5. Empties `users` too (from schema v3), so the wizard asks for a new administrator.

It is the step before handover: develop and demo with seeds, reset, and the store starts clean.

---

## Implementation rules

- Seeds live in `lib/core/database/seeds/`, not in `test/`. They run in the app, not only in tests.
- Ids are UUID v7 generated at seeding time, not hardcoded constants. Seeding twice produces
  different data, and that is fine.
- Dates are computed **relative to the execution date**, never absolute. A seed with fixed dates
  ages and stops testing the business day.
- The seed is idempotent in the practical sense: if the database already has data, it does not seed
  and says so.
- **Seeds never run in a release build** without the explicit flag.

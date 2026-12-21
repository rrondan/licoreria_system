# Data model

Source of truth for the schema. If the code and this document disagree, the document wins until
it is explicitly updated. Every change goes through `/drift-migration`.

---

## Conventions that apply to every table

| Rule | Detail |
|---|---|
| PK | `id TEXT PRIMARY KEY` — UUID v7 generated client-side. Never autoincrement. |
| Audit | `created_at`, `updated_at` (`INTEGER`, epoch ms UTC), `deleted_at` (nullable) |
| Deletion | Logical via `deleted_at`. No business query reads rows with a non-null `deleted_at`. |
| Money | `INTEGER` in **céntimos** (hundredths of a sol). `S/ 4.50` is stored as `450`. Never `REAL`. |
| Quantities | `INTEGER`. All inventory is carried in whole units. No fractions. |
| Enums | `TEXT` with `CHECK (col IN (...))`. Never an integer index. |
| Timestamps | `INTEGER` epoch ms UTC. Conversion to local time happens in presentation. |

**PK exception:** `sync_outbox` and `print_queue` are local and ephemeral. They may use
autoincrement because they never travel as entities. `store` and `parameters` are excepted too, for
the opposite reason: their key is natural and stable — the constant `'store'` for the single-row
table, and the parameter key referenced from code — and neither row is ever addressed by a generated
identifier.

**Audit exception:** a table that is **local and ephemeral** — it does not sync, and its rows are
*consumed* rather than edited — carries only `created_at`. Every other table carries the full trio.
Today that exception covers `sync_outbox` and `print_queue`, and only those two: a queued receipt is
printed and done with, and an outbox entry is sent and done with. Neither is ever soft-deleted, and
neither has a second state worth stamping an `updated_at` on — `status` and `attempts` already carry
that. `store` and `parameters` are long-lived configuration and carry the trio like everything else.

The criterion is written as a criterion, not as a list, so a table added later knows what it owes
without asking. *(Closes debt D2 of `docs/plan/status.md`, 2026-08-15.)*

### Business day

No report query groups by calendar date. The business day of a timestamp is:

```
businessDay(timestamp) = localDate(timestamp − cutoffHour)
```

With `cutoffHour = 05:00`, a sale on Tuesday at 00:30 belongs to Monday's business day. This
applies to daily, weekly and monthly reports, to the cash session close and to the NRUS threshold
calculation. See ADR-0030.

---

## 1. Store and configuration

### `store` — single row

| Column | Type | Notes |
|---|---|---|
| `id` | TEXT PK | constant `'store'`, single row |
| `trade_name` | TEXT | receipt header |
| `ruc` | TEXT | 11 digits |
| `address` | TEXT | |
| `phone` | TEXT NULL | |
| `nrus_category` | TEXT | `CHECK IN ('1','2')` |
| `cutoff_hour` | INTEGER DEFAULT 300 | minutes since midnight. `300` = 05:00 |
| `discount_enabled` | INTEGER (bool) DEFAULT 0 | enables discount at checkout |
| `receipt_footer` | TEXT NULL | free text at the end of the receipt |

These values are captured by the first-run wizard and corrected in "Datos de la tienda" (BR-121).
**They are never versioned**, and a write to this table leaves no row in `sync_outbox`: whether the
store's data travels is a decision of Phase 6 (2026-12-12).

### `parameters` — configurable regulatory values

Closes BR-53: the NRUS thresholds and flat fees **change by regulation** and cannot be hardcoded.
They do not belong in `store` either, because they are not store data but tax-regime data: on
factory reset, `store` is emptied and this table **is preserved** (`03-test-data.md`, factory
reset).

| Column | Type | Notes |
|---|---|---|
| `key` | TEXT PK | stable identifier, referenced from code |
| `value` | INTEGER | **céntimos**, like all money in the system |
| `description` | TEXT | for the settings screen |

PK exception: the key is the natural, stable identifier. This table does not sync and its rows are
not business entities.

Eight rows seeded in v1:

| `key` | `value` | Equals | Rule |
|---|---|---|---|
| `monthly_threshold_cat1` | `500000` | S/5,000 | BR-50 |
| `monthly_threshold_cat2` | `800000` | S/8,000 | BR-50, BR-51 |
| `annual_income_threshold` | `9600000` | S/96,000 | BR-50 |
| `annual_purchase_threshold` | `9600000` | S/96,000 | BR-50 |
| `flat_fee_cat1` | `2000` | S/20 | BR-50 |
| `flat_fee_cat2` | `5000` | S/50 | BR-50 |
| `id_number_threshold` | `70000` | S/700 | BR-42 |
| `document_threshold` | `500` | S/5 | BR-43 |

**No threshold is ever written as a literal in code.** If a `70000` shows up in a condition, that
is a defect: it is read from here. See INV-14.

---

## 2. Catalog

### `categories`

| Column | Type | Notes |
|---|---|---|
| `id` | TEXT PK | |
| `name` | TEXT | `UNIQUE` among non-deleted rows |
| `sort_order` | INTEGER | ordering for the POS grid |

Expected examples: Cerveza, Ron, Whisky, Gaseosa, Agua, Rehidratante, Energizante, Snacks,
Envases. *(Category names are shopkeeper-facing content, entered in Spanish at runtime — they are
data, not identifiers.)*

### `products`

The inventory unit. **Stock is always carried in base units**, never in packs.

| Column | Type | Notes |
|---|---|---|
| `id` | TEXT PK | |
| `name` | TEXT | e.g. `Cerveza Pilsen 650ml retornable` |
| `category_id` | TEXT FK → `categories.id` | |
| `current_stock` | INTEGER | **derived cache** from `stock_movements`. See §7. |
| `reorder_level` | INTEGER DEFAULT 0 | triggers the restocking alert |
| `average_cost` | INTEGER | céntimos, per base unit. Weighted average. See §7. |
| `is_returnable` | INTEGER (bool) DEFAULT 0 | `1` if the product *is* a returnable |
| `is_chillable` | INTEGER (bool) DEFAULT 0 | enables the chilled/ambient toggle in the POS |
| `is_active` | INTEGER (bool) DEFAULT 1 | inactive = hidden from the POS but keeps history |
| `pending_review` | INTEGER (bool) DEFAULT 0 | v3. Created by the assistant mid-sale, awaiting the administrator (BR-114) |
| `created_by_user_id` | TEXT NULL FK → `users.id` | v3. NULL for products that predate users |

**Invariants**
- A product with `is_returnable = 1` has **exactly one** packaging with `factor = 1` and type
  `sale`: it is the one whose `price` defines its deposit (BR-30, INV-07). Returnables are
  excluded from the POS grid by `is_returnable`, not by lacking a sellable packaging.
- A product with `is_returnable = 1` cannot have `is_chillable = 1` (INV-06).

**Note:** the same brand in returnable and in a can are **two different products**, with their own
EAN, price and stock. They are not modelled as variants.

**Expected scale:** 50 to 70 products. The whole catalog fits in memory; name search is a local
filter, with no FTS or special indexes.

### `packagings`

How a product is bought and sold. A product has 1..N packagings.
**Price and chilled surcharge live here, not on the product.**

| Column | Type | Notes |
|---|---|---|
| `id` | TEXT PK | |
| `product_id` | TEXT FK → `products.id` | |
| `name` | TEXT | shopkeeper-entered content, in Spanish: `Unidad`, `Six-pack`, `Paquete x15`, `Jaba x12` |
| `factor` | INTEGER | base units contained. `CHECK (factor >= 1)` |
| `barcode` | TEXT **NULL** | `UNIQUE` among non-deleted rows when not null |
| `price` | INTEGER NULL | céntimos, total price of the packaging at ambient temperature |
| `chilled_surcharge` | INTEGER NULL | céntimos, **absolute for this packaging**, not per unit |
| `type` | TEXT | `CHECK IN ('purchase','sale','both')` |
| `is_default` | INTEGER (bool) | the one used when scanning without choosing |
| `is_active` | INTEGER (bool) DEFAULT 1 | |

**`chilled_surcharge` does not scale with `factor`.** A chilled bottle may add S/1.00 and a chilled
crate S/5.00, not S/12.00. Chilling is charged per operation, not per unit.

**`barcode` is nullable on purpose.** Most shrink-wrapped packs the store receives carry no barcode
of their own: only the individual bottle has an EAN-13.

**Invariants**
- Exactly one packaging with `is_default = 1` per active product (INV-01).
- A packaging with `factor = 1` must always exist (INV-02).
- If `type` is `sale` or `both`, `price` cannot be null (INV-09).
- `chilled_surcharge` can only be non-null if the product has `is_chillable = 1` (INV-05).
- No two active packagings of the same product with the same `factor` (INV-03).

**Indexes:** `barcode` (partial unique), `product_id`.

### `packaging_returnables`

Which returnables a packaging implies. It is a bridge table because a crate of beer involves
**two** distinct returnables: 12 bottles and 1 crate.

| Column | Type | Notes |
|---|---|---|
| `id` | TEXT PK | |
| `packaging_id` | TEXT FK → `packagings.id` | |
| `returnable_product_id` | TEXT FK → `products.id` | must have `is_returnable = 1` |
| `quantity` | INTEGER | how many units of that returnable it implies |

Example for `Pilsen 650ml retornable → Jaba x12` (product and packaging names are runtime data and
stay in Spanish; the *concepts* are `Crate` and `Returnable`):

| Returnable | Quantity |
|---|---|
| Botella 650ml retornable | 12 |
| Jaba plástica x12 | 1 |

Each returnable's deposit is the `price` of its packaging with `factor = 1`.

**Invariants**
- The product in `returnable_product_id` has `is_returnable = 1` (INV-08, code).
- The referenced packaging is of type `sale` or `both`.
- The same `returnable_product_id` is not repeated within one packaging (INV-08,
  partial unique index — added at `schemaVersion` 2).

**Indexes:** `(packaging_id, returnable_product_id)` (partial unique, `schemaVersion` 2).

---

## 3. Suppliers and purchases

### `suppliers`

| Column | Type |
|---|---|
| `id` | TEXT PK |
| `name` | TEXT |
| `ruc` | TEXT NULL |
| `phone` | TEXT NULL |
| `notes` | TEXT NULL |

**Governed by BR-127** (2026-12-16): the administrator registers and edits them; no two not deleted
share a name, compared ignoring case, accents and the spaces around it, or a RUC (INV-26); a RUC
typed passes BR-122; and a purchase may name one in `purchases.supplier_id`, NULL with "Sin
proveedor". None is deleted yet. Until then it was the one table with no rule of its own (debt D3 in
`docs/plan/status.md`).

### `purchases`

| Column | Type | Notes |
|---|---|---|
| `id` | TEXT PK | |
| `supplier_id` | TEXT NULL FK | |
| `occurred_at` | INTEGER | |
| `document_type` | TEXT NULL | `CHECK IN ('invoice','boleta','delivery_note','none')` |
| `document_number` | TEXT NULL | |
| `total` | INTEGER | céntimos, sum of the lines |
| `notes` | TEXT NULL | |
| `user_id` | TEXT FK → `users.id` | v3. Who recorded it (BR-115) |
| `authorized_by_user_id` | TEXT NULL FK → `users.id` | v3. The administrator who typed her PIN for an assistant |

### `purchase_lines`

| Column | Type | Notes |
|---|---|---|
| `id` | TEXT PK | |
| `purchase_id` | TEXT FK | |
| `product_id` | TEXT FK | |
| `packaging_id` | TEXT FK | the packaging it arrived in |
| `packaging_quantity` | INTEGER | e.g. `5` packs |
| `applied_factor` | INTEGER | **snapshot** of the factor at purchase time |
| `base_quantity` | INTEGER | `packaging_quantity × applied_factor` |
| `base_unit_cost` | INTEGER | céntimos per base unit |
| `subtotal` | INTEGER | céntimos |

---

## 4. Sales

### `sales`

| Column | Type | Notes |
|---|---|---|
| `id` | TEXT PK | |
| `receipt_number` | INTEGER | global sequence, `UNIQUE` |
| `cash_session_id` | TEXT FK → `cash_sessions.id` | every sale belongs to an open session |
| `occurred_at` | INTEGER | |
| `subtotal` | INTEGER | céntimos, includes chilled surcharges and deposits |
| `discount` | INTEGER DEFAULT 0 | céntimos. Only used if `store.discount_enabled` |
| `total` | INTEGER | céntimos |
| `customer_id` | TEXT NULL FK | mandatory if there is a `tab` payment |
| `issued_document` | TEXT | `CHECK IN ('none','boleta')` — same string as `purchases.document_type` |
| `document_series` | TEXT NULL | series of the physical Boleta book |
| `document_number` | TEXT NULL | sequence number of the physical book |
| `customer_id_number` | TEXT NULL | see BR-42, S/700 threshold |
| `boleta_recorded_at` | INTEGER NULL | v7. When the series was recorded, kept when only the number or the DNI is corrected; decides the book the next one is suggested from (BR-41) |
| `status` | TEXT | `CHECK IN ('completed','voided')` |
| `void_reason` | TEXT NULL | |
| `voided_at` | INTEGER NULL | |
| `user_id` | TEXT FK → `users.id` | v3. Who made the sale (BR-112) |
| `voided_by_user_id` | TEXT NULL FK → `users.id` | v3. Who voided it |

**Indexes:** `cash_session_id` (`schemaVersion` 6, PR #11 review). The sales list reads the open
session's sales on every write to the tables it watches.

**Sales are neither deleted nor edited.** They are voided, and voiding generates reversing stock
and cash movements.

**`discount` exists but is switched off.** The store does not haggle today. The column avoids a
migration if it ever does; the UI is not built until then.

### `sale_lines`

Columns marked *snapshot* are copied at sale time and are **never** recomputed by join. If the
price of the Pilsen goes up tomorrow, March's report does not change.

| Column | Type | Notes |
|---|---|---|
| `id` | TEXT PK | |
| `sale_id` | TEXT FK | |
| `product_id` | TEXT FK | traceability, and what the reports group a product's lines by, so a rename does not split it (BR-100). Never a join to `products` for a figure. *Until 2026-12-21: "traceability only, never reports"* |
| `packaging_id` | TEXT FK | same |
| `product_name` | TEXT | **snapshot** |
| `packaging_name` | TEXT | **snapshot** |
| `factor` | INTEGER | **snapshot** |
| `packaging_quantity` | INTEGER | |
| `base_quantity` | INTEGER | `packaging_quantity × factor` |
| `unit_price` | INTEGER | **snapshot**, céntimos, ambient price |
| `is_chilled` | INTEGER (bool) DEFAULT 0 | |
| `applied_chilled_surcharge` | INTEGER DEFAULT 0 | **snapshot**, céntimos per packaging |
| `subtotal` | INTEGER | céntimos, see formula |
| `base_unit_cost` | INTEGER | **snapshot** of `average_cost` — historical margin |
| `is_returnable_line` | INTEGER (bool) DEFAULT 0 | `1` if this is a returnable deposit |

**Line formula:**

```
subtotal = (unit_price + (is_chilled ? applied_chilled_surcharge : 0)) × packaging_quantity
```

The surcharge is stored apart and not folded into `unit_price` so the store can report how much
revenue comes **from selling chilled alone**.

**Indexes:** `sale_id` (`schemaVersion` 6, PR #11 review). A sale's lines are read by sale, for the
sales list and the void.

### `sale_payments`

| Column | Type | Notes |
|---|---|---|
| `id` | TEXT PK | |
| `sale_id` | TEXT FK | |
| `method` | TEXT | `CHECK IN ('cash','yape','plin','card','tab')` |
| `amount` | INTEGER | céntimos |

**Invariant:** `SUM(sale_payments.amount) = sales.total` for every completed sale (INV-10).

**Indexes:** `sale_id` (`schemaVersion` 6, PR #11 review), for the same reads.

---

## 5. Cash

### `cash_sessions`

| Column | Type | Notes |
|---|---|---|
| `id` | TEXT PK | |
| `opened_at` | INTEGER | |
| `opening_float` | INTEGER | céntimos |
| `closed_at` | INTEGER NULL | |
| `expected_amount` | INTEGER NULL | computed at close |
| `counted_amount` | INTEGER NULL | what the shopkeeper counted |
| `variance` | INTEGER NULL | `counted − expected`, may be negative |
| `status` | TEXT | `CHECK IN ('open','closed')` |
| `notes` | TEXT NULL | |
| `consolidated_boleta_series` | TEXT NULL | Boleta book series used for the day's single document |
| `consolidated_boleta_number` | TEXT NULL | sequence number from the book |
| `consolidated_boleta_amount` | INTEGER NULL | céntimos, the amount the system computed |
| `consolidated_boleta_threshold` | INTEGER NULL | v7. Céntimos, the `document_threshold` in force at the close; a reprint splits "up to / over" with it. NULL on a session closed before v7 with no consolidated Boleta, which reads the live parameter |
| `opened_by_user_id` | TEXT FK → `users.id` | v3. Who opened it (BR-112) |
| `closed_by_user_id` | TEXT NULL FK → `users.id` | v3. Who closed it and counted |

**The three consolidated-Boleta columns close BR-43.** Undocumented sales are consolidated into a
single Boleta from the book when the business day closes. The system computes the amount and shows
it at close (F6); the shopkeeper fills in the physical Boleta and records series and number here.
Without these columns the amount was computed and lost, with no way to know whether the Boleta was
ever issued.

They are nullable because a day with no undocumented sales produces no Boleta. The amount is stored
at every close with undocumented sales of up to S/ 5 (BR-43), so an amount with no number means the
Boleta was not recorded.

**Invariant:** at most one session with `status = 'open'` in the whole table (INV-15).

### `cash_movements`

**Cash** movements only. Yape, Plin and card are recorded in `sale_payments` and reported
separately, but do not affect the physical count of the drawer.

| Column | Type | Notes |
|---|---|---|
| `id` | TEXT PK | |
| `cash_session_id` | TEXT FK | |
| `type` | TEXT | see below |
| `amount` | INTEGER | céntimos, signed |
| `sale_id` | TEXT NULL FK | |
| `reason` | TEXT NULL | mandatory for `withdrawal`, `cash_deposit`, `void`, `external_withdrawal` |
| `occurred_at` | INTEGER | |
| `user_id` | TEXT FK → `users.id` | v3. Who recorded the movement (BR-112) |
| `tab_movement_id` | TEXT NULL FK → `tab_movements.id` | v8. The tab payment behind a `tab_payment`, and behind the `void` that takes it back, so Caja can name the customer |

`type` ∈ `('sale','void','withdrawal','cash_deposit','tab_payment','returnable_refund','external_withdrawal')`

`expected_amount = opening_float + SUM(cash_movements.amount)`.

**Indexes:** `cash_session_id` (`schemaVersion` 5, D10). The movement list and the expected-amount
`SUM` filter by session, and the sales screen writes one `sale` movement per cash sale.

### `users` — ADR-0036, schema v3

Added in schema v3 (Phase 2, 2026-12-09) by `/drift-migration`, together with the "who did it"
columns below, before the first real cash session existed.

| Column | Type | Notes |
|---|---|---|
| `id` | TEXT PK | |
| `name` | TEXT | as shown on screen and on the close report |
| `role` | TEXT | `CHECK IN ('admin','assistant')` — BR-110 |
| `pin_hash` | TEXT | salted hash of the 4-digit PIN, never the PIN (BR-111). Self-describing: `pbkdf2-sha256$<iterations>$<base64>` |
| `pin_salt` | TEXT | random per user, base64 |
| `recovery_hash` | TEXT NULL | the administrator's one-time recovery code (BR-116), hashed like the PIN |
| `recovery_salt` | TEXT NULL | |
| `is_active` | INTEGER (bool) DEFAULT 1 | an assistant who leaves is deactivated, not deleted: their sales keep pointing at them |
| `failed_pin_attempts` | INTEGER DEFAULT 0 | v4. Wrong PINs in a row since the last right one; back to 0 on a right PIN, a recovered PIN or a PIN set by the administrator (BR-117) |
| `pin_locked_until` | INTEGER NULL | v4. Epoch ms before which no PIN is checked for this user (BR-117). NULL when not waiting |
| `created_at`, `updated_at`, `deleted_at` | INTEGER | the usual trio |

`CHECK (role = 'admin' OR (recovery_hash IS NULL AND recovery_salt IS NULL))` — an assistant has
no recovery code. `CHECK ((recovery_hash IS NULL) = (recovery_salt IS NULL))` — the pair is set
or cleared together.

**PINs are not unique.** Sign-in picks the user first and then asks for the PIN (decided
2026-12-09), so two people may share a PIN, and the system never tells anyone that a PIN is
taken — that would reveal someone else's.

**At least one active `admin` always exists** — INV-24. It cannot be expressed as a constraint, so
it is enforced in code by the users datasource, inside the transaction that would break it, with
its own test. (Until 2026-12-09 this said "the users repository"; PR #5 review S7.)

**Waiting after wrong PINs (v4, 2026-12-09, BR-117).** `failed_pin_attempts` and
`pin_locked_until` are on the row, not in memory, so restarting the app does not reset the wait.
They are local state: like the hashes, they are left out of the outbox payload and never travel
to Supabase.

**Who did it (BR-112).** Each of these is a `TEXT FK → users.id` column, added in the same
migration:

| Table | Column | Meaning |
|---|---|---|
| `sales` | `user_id` | who made the sale |
| `sales` | `voided_by_user_id` NULL | who voided it |
| `cash_sessions` | `opened_by_user_id` | who opened the session |
| `cash_sessions` | `closed_by_user_id` NULL | who closed it and counted |
| `cash_movements` | `user_id` | who recorded the movement |
| `purchases` | `user_id` | who recorded the purchase (BR-115) |
| `purchases` | `authorized_by_user_id` NULL | the administrator who typed her PIN for an assistant |
| `products` | `created_by_user_id` NULL | NULL for products that predate users |

The four non-null columns are `NOT NULL` with no default. SQLite cannot add such a column with
`ALTER TABLE`, so the v3 step **rebuilds** `sales`, `cash_sessions`, `cash_movements` and
`purchases` (decided 2026-12-09). That is safe only because those four tables were empty in every
database when v3 shipped — Phase 2 is the phase that starts writing them — and the step **refuses
to run**, rolling back, if any of them holds a row, rather than inventing who did it.

Also in the same migration:
- `products.pending_review INTEGER (bool) DEFAULT 0` — set when the assistant creates a product
  mid-sale; cleared when the administrator saves it in the product form (BR-114).

The PIN hash and salt, and the recovery hash and salt, **must not travel** to Supabase in Phase 6.
That phase's sync design excludes these four columns, which is a reason to keep them on `users` and
not anywhere else.

---

## 6. Customers and tab

### `customers`

| Column | Type | Notes |
|---|---|---|
| `id` | TEXT PK | |
| `name` | TEXT | |
| `id_number` | TEXT NULL | national ID |
| `phone` | TEXT NULL | |
| `tab_enabled` | INTEGER (bool) DEFAULT 0 | |
| `credit_limit` | INTEGER DEFAULT 0 | céntimos. `0` = no explicit limit |
| `tab_balance` | INTEGER DEFAULT 0 | **derived cache** from `tab_movements` |
| `notes` | TEXT NULL | |

### `tab_movements`

| Column | Type | Notes |
|---|---|---|
| `id` | TEXT PK | |
| `customer_id` | TEXT FK | |
| `type` | TEXT | `CHECK IN ('charge','payment')` |
| `amount` | INTEGER | céntimos, always positive; the sign comes from `type` |
| `sale_id` | TEXT NULL FK | present on a `charge` originated by a sale |
| `occurred_at` | INTEGER | |
| `notes` | TEXT NULL | mandatory on a `charge` with no sale (BR-84) |
| `method` | TEXT NULL | v8. How a `payment` was made: `CHECK IN ('cash','yape','plin','card')`. NULL on a `charge` |
| `cash_session_id` | TEXT NULL FK | v8. The session a `payment` was taken in. NULL on a `charge`, whose sale has its own |
| `user_id` | TEXT FK → `users.id` | v8. Who recorded it (BR-112) |
| `voided_at` | INTEGER NULL | v8 |
| `void_reason` | TEXT NULL | v8 |
| `voided_by_user_id` | TEXT NULL FK → `users.id` | v8 |

A voided movement stays in the history and leaves the balance (BR-24, BR-83), as a voided sale does:
`tab_balance = SUM(charges) - SUM(payments)` over the rows with `voided_at IS NULL`. It can be
negative: money in the customer's favour.

**Row `CHECK`s (v8):**
- `(type = 'payment') = (method IS NOT NULL)` and `(type = 'payment') = (cash_session_id IS NOT NULL)`
- `type = 'payment' OR sale_id IS NOT NULL OR notes IS NOT NULL`
- `voided_at`, `void_reason` and `voided_by_user_id` are all set or all NULL

**Indexes (v8):** `customer_id`, for a customer's history, and `cash_session_id`, for the close.

The v8 step **rebuilds** `tab_movements`, because SQLite cannot add a `NOT NULL` column with no
default. No version before it writes the table, so it is empty; as v3 did, the step refuses to run
if it holds a row, rather than inventing who recorded it.

---

## 7. Inventory

### `stock_movements`

**This table is the source of truth for inventory.** `products.current_stock` is a derived cache,
updated within the same transaction that inserts the movement.

| Column | Type | Notes |
|---|---|---|
| `id` | TEXT PK | |
| `product_id` | TEXT FK | |
| `type` | TEXT | see below |
| `base_quantity` | INTEGER | **signed**: positive in, negative out |
| `packaging_id` | TEXT NULL FK | |
| `packaging_quantity` | INTEGER NULL | |
| `base_unit_cost` | INTEGER NULL | céntimos. Present on a `purchase` line's movement — NULL on the empties a purchase hands to the supplier, see below —, and on `shrinkage`, `own_use` and `external_withdrawal` as a **snapshot** of `average_cost` when the goods left (BR-62); there, `0` is a cost not known yet (BR-61) |
| `reference_type` | TEXT NULL | `CHECK (reference_type IS NULL OR reference_type IN ('sale','purchase','void'))` — see INV-21 |
| `reference_id` | TEXT NULL | id of the sale or purchase that originated it |
| `reason` | TEXT NULL | mandatory for `shrinkage`, `adjustment`, `own_use`, `external_withdrawal` |
| `occurred_at` | INTEGER | |

`type` ∈ `('opening_stock','purchase','sale','void','shrinkage','adjustment','own_use','external_withdrawal','returnable_refund')`

`void` is spelled the same here, in `cash_movements.type` and in `reference_type`. They are the
same event seen from three tables that are queried together; two different strings for the same
thing is a bug waiting to happen in a `JOIN`.

- `own_use`: goods consumed by the shopkeeper or her family. Stock out, no money in.
- `external_withdrawal`: handed to a third party away from the counter. May optionally generate a
  `cash_movements` row of type `external_withdrawal` with a positive amount if there was payment.
- `purchase`: **positive** for what a purchase line brings in, and **negative** for the empties
  handed to the supplier on that purchase (BR-32): one row per returnable with a count above 0,
  referenced to the purchase, written after the lines, with `base_unit_cost`, `packaging_id` and
  `packaging_quantity` NULL. No average cost is recomputed for it, neither the contents' nor the
  returnable's. So a sum of the `purchase` movements is not what was bought; the purchases total is
  `purchases.total`. *Decided 2026-12-17 by the project owner (spec empties-to-supplier); until then a
  `purchase` movement was only positive. No migration: the column was always signed.*

Returnables move through this same table: they are products.

**Derivation rules**
- `current_stock = SUM(base_quantity)` over the product's non-deleted movements.
- A `recalculateStock()` command must exist that rebuilds the cache from the movements.
- `average_cost` is recomputed **only** by a purchase, once per product per purchase (BR-61):
  `new = round((previous_stock × previous_cost + Σ subtotal) / (previous_stock + Σ base_quantity))`
  The sums run over the product's lines in that purchase, using each line's exact `subtotal`
  (packs × cost per pack) and its `base_quantity`. It is rounded **once**, half up, to the céntimo.
  `previous_stock` and `previous_cost` are the product's `current_stock` and `average_cost` read
  **before the purchase's first movement**, inside its transaction: each movement adds to
  `current_stock`, so reading them later would average over the wrong stock.
  If `previous_stock <= 0` **or `previous_cost = 0`** — no cost yet: counted stock, or only free
  packs bought so far — `new = round(Σ subtotal / Σ base_quantity)`.
  A line's `base_unit_cost` is the cost per pack ÷ the factor, rounded half up to the céntimo.
  The cost per pack is not stored; it is `subtotal / packaging_quantity`, which is exact.
  *Changed 2026-12-16, decided by the project owner (spec merchandise-intake). It used to read:
  "`average_cost` is recomputed **only** on movements of type `purchase`:
  `new = (previous_stock × previous_cost + quantity × new_cost) / (previous_stock + quantity)`.
  If `previous_stock <= 0`, the new cost is simply `new_cost`." Averaging each line's rounded unit
  cost carried a rounding error per unit, and an average with counted stock at cost 0 gave a cost
  near 0.*

**Indexes:** `product_id`, `occurred_at`, `(reference_type, reference_id)`.

---

## 8. Local infrastructure

### `print_queue`

| Column | Type | Notes |
|---|---|---|
| `id` | INTEGER PK AUTOINCREMENT | local, does not sync |
| `type` | TEXT | `CHECK IN ('sale_receipt','session_close','reprint')` |
| `sale_id` | TEXT NULL | |
| `payload` | BLOB | already-rendered ESC/POS bytes |
| `status` | TEXT | `CHECK IN ('pending','printed','failed')` |
| `attempts` | INTEGER DEFAULT 0 | |
| `last_error` | TEXT NULL | |
| `created_at` | INTEGER | |

### `sync_outbox`

**The table exists from v1** so we never migrate with real data on top. It starts filling from
Phase 1, in the same transaction as the syncable write it describes (ADR-0029 rule 1); what waits
for Phase 6 is `SyncService` draining it, not the writes into it.

| Column | Type | Notes |
|---|---|---|
| `id` | INTEGER PK AUTOINCREMENT | |
| `entity` | TEXT | table name |
| `entity_id` | TEXT | UUID of the row |
| `operation` | TEXT | `CHECK IN ('insert','update','delete')` |
| `payload` | TEXT | JSON of the row |
| `status` | TEXT | `CHECK IN ('pending','sent','failed')` |
| `attempts` | INTEGER DEFAULT 0 | |
| `last_error` | TEXT NULL | |
| `created_at` | INTEGER | |
| `synced_at` | INTEGER NULL | |

**The outbox is written inside the same drift transaction as the business operation.**

---

## Decisions worth revisiting

1. **Everything in integers.** No decimals in money or quantities. Assumes she will never sell
   loose or by weight.
2. **`current_stock` as a denormalized cache.** Mitigated by `recalculateStock()`.
3. **Chilling is a surcharge on the packaging**, not a separate packaging. Cost: the system does
   not know how many units are in the cooler, only the total.
4. **Chilled stock is not tracked separately.**
5. **Returnables are modelled as products** with `is_returnable = 1`, linked by a bridge table.
6. **Lent returnables are not tracked per customer.** Only the stock moves.
7. **A single open cash session**, with no users or shifts. **Revisited 2026-12-09
   (ADR-0036):** users now exist (administrator and assistant), but there are still no shifts. The
   session stays single and shared, and each operation records who did it.
8. **No lots and no expiry dates.**
9. **`discount` exists switched off.** If she is never going to haggle, delete it and save the
   column.

---

## Invariant verification

This document declares the invariants; **`04-invariants.md` is the authority on how each one is
verified**. There, every `INV-XX` has its mechanism (row `CHECK`, partial unique index, `FOREIGN
KEY` or code in a transaction), its mandatory named test and the phase it is implemented in.

The distinction matters because **13 of the 26 invariants are not expressible as constraints**:
they involve another table, an aggregation or a minimum cardinality. Those are the ones that get
forgotten, which is why they have their own document. A new invariant is added in both places in
the same change.

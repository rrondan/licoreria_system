# Invariants and their verification

The data model declares invariants in prose. Most of them **are not expressible as a `CHECK`**
because they involve another table, another row, or an aggregation. Without this table, the first
few get implemented and the rest are discovered in production.

Every invariant has an `INV-XX` identifier, a verification mechanism and a named test. **The test
is mandatory and is written in the same phase as the invariant.**

---

## Available mechanisms

| Mechanism | When it applies |
|---|---|
| Row `CHECK` | The condition involves only columns of the same row |
| Partial unique index | Conditional uniqueness, including "exactly one per group" |
| `FOREIGN KEY` | Simple referential integrity |
| Code in a transaction | Everything else: another table, aggregations, minimum cardinality |

SQLite supports partial unique indexes, and they are the most forgotten mechanism. Reach for them
before reaching for code.

---

## Catalog

### INV-01 — Exactly one default packaging per active product

**Mechanism:** partial unique index

```sql
CREATE UNIQUE INDEX idx_packaging_default
  ON packagings(product_id)
  WHERE is_default = 1 AND is_active = 1 AND deleted_at IS NULL;
```

Guarantees "at most one". "At least one" requires code: when the default packaging is
deactivated, promote another.

**Test:** `INV-01: cannot mark two default packagings for the same product` — **Phase 0**
**Test:** `INV-01: deactivating the default packaging promotes another automatically` — **Phase 1**
**Test:** `D46.2, INV-01: setting the default aside should hand it to the active packaging of smallest factor, in the draft` and
`D46.2, INV-01: should save the default it handed on, one active default in all` — the product form's draft
(ADR-0042)

The index is Phase 0 because it is part of the v1 schema. The promotion test is Phase 1 because
deactivating a packaging is a write, and Phase 0 builds only the read path (see the phase-assignment
note at the end of this document).

### INV-02 — Every product has a packaging with factor 1

**Mechanism:** code, at product creation

There is no way to express minimum cardinality in SQL. The repository creates product and base
packaging in the same transaction; no API exists to create a product without one.

**Test:** `INV-02: creating a product generates its factor-1 packaging` — `QuickAddProductUseCase`
is the only creation path (2026-08-16 decision), and it is what this test exercises.

**Test:** `INV-02: cannot delete the factor-1 packaging of an active product` — **not written**.
Phase 1 exposes no delete for products or packagings — they are only deactivated and reactivated, decided
2026-08-16 alongside the rest of the CRUD's UX. A packaging is deactivated by saving the product form
(ADR-0042), where the factor-1 one is locked active. There is no delete call for this test to reject. It is not removed from this document: when a Phase exposes deletion,
this is the test that closes the gap, dated and reasoned rather than silently dropped.

**Phase:** 1 *(was 0 — see the phase-assignment note at the end of this document)*

### INV-03 — No two active packagings with the same factor

**Mechanism:** partial unique index

```sql
CREATE UNIQUE INDEX idx_packaging_factor
  ON packagings(product_id, factor)
  WHERE is_active = 1 AND deleted_at IS NULL;
```

**Test:** `INV-03: rejects a second active packaging with the same factor`
**Phase:** 0

### INV-04 — The barcode is unique among current packagings

**Mechanism:** partial unique index

```sql
CREATE UNIQUE INDEX idx_packaging_barcode
  ON packagings(barcode)
  WHERE barcode IS NOT NULL AND deleted_at IS NULL;
```

Upholds BR-04: scanning a barcode can never return two packagings.

**Test:** `INV-04: rejects a duplicate barcode`
**Test:** `INV-04: allows several packagings with a null barcode`
**Phase:** 0

### INV-05 — `chilled_surcharge` only if the product is chillable

**Mechanism:** code, in the repository

It involves another table; a trigger would be required. It is validated in the repository when
saving the packaging.

**Test:** `INV-05: rejects chilled_surcharge on a product with is_chillable = 0`
**Phase:** 1

### INV-06 — A returnable product is not chillable

**Mechanism:** row `CHECK`

```sql
CHECK (NOT (is_returnable = 1 AND is_chillable = 1))
```

The only one in this section verifiable by constraint.

**Test:** `INV-06: rejects a returnable with is_chillable = 1`
**Phase:** 0

### INV-07 — A returnable has exactly one packaging with factor 1 and type sale

**Mechanism:** code

It is the packaging whose `price` defines the deposit (BR-30). Returnables are filtered out of the
POS grid by `is_returnable`, not by lacking a sellable packaging.

**Test:** `INV-07: creating a returnable generates its deposit packaging`
**Test:** `INV-07: a returnable's deposit is never null`
**Phase:** 1

### INV-08 — `packaging_returnables` only references returnable products

**Mechanism:** split, decided at `schemaVersion` 2 (2026-08-16)

- **That `returnable_product_id` points at a product with `is_returnable = 1`** —
  code, in the repository. It looks at another table; no trigger exists for that in
  this schema. It is held from **both sides**:
  - *Linking:* a link to a product that is not returnable is rejected.
  - *Un-flagging* (added 2026-12-09, D6.1): saving a product with
    `is_returnable = 0` **removes every live link pointing at it**, with an outbox
    row each, in the same transaction as the product update. This cascades rather
    than blocks, by the shopkeeper's decision. The product form lists the
    packagings that would lose the deposit and asks her to confirm before saving;
    if she backs out, the product is marked returnable again and nothing is
    written. The links are hard-deleted, as on the linking side: a link carries
    no history that a sale line references. The packagings themselves are kept.
- **That the same returnable is not repeated within one packaging** — partial
  unique index, added by `/drift-migration` at `schemaVersion` 2:

  ```sql
  CREATE UNIQUE INDEX idx_packaging_returnable
    ON packaging_returnables(packaging_id, returnable_product_id)
    WHERE deleted_at IS NULL;
  ```

  This clause is conditional uniqueness, which this document's own rule puts ahead
  of code whenever it applies (see "Available mechanisms" above). It was declared
  as code at Phase 0, with a note flagging it for review rather than changed
  unilaterally; this is that review, resolved in favour of the index because a
  constraint cannot be skipped by a raw insert, a future caller bypassing the
  repository, or a migration, and a repository-side check can.

**Test:** `INV-08: rejects a returnable link whose product is not a returnable` — **Phase 1**
**Test:** `saveProduct should remove every link to it, with an outbox row each, when it is saved as not returnable` — **Phase 1** (2026-12-09)
**Test:** `saveProduct should keep every link while it stays returnable` — **Phase 1** (2026-12-09)
**Test:** `INV-08: rejects the same returnable twice in one packaging` — **Phase 0**
**Test:** `INV-08: allows the same returnable again once the link is deleted` — **Phase 0**

### INV-09 — Price mandatory if the packaging is sold

**Mechanism:** row `CHECK`

```sql
CHECK (type = 'purchase' OR price IS NOT NULL)
```

**Test:** `INV-09: rejects a sale packaging without a price`
**Phase:** 0

---

## Sales

### INV-10 — Payments sum exactly to the total

**Mechanism:** code, inside the sale transaction

It is an aggregation over another table: impossible as a constraint. It is verified before
committing the transaction (BR-22).

**Test:** `INV-10: rejects a sale whose payments do not match the total`
**Test:** `INV-10: accepts a mixed payment that sums exactly`
**Phase:** 2

### INV-11 — Every sale belongs to an open cash session

**Mechanism:** `FOREIGN KEY` + code

The FK guarantees the session exists; that it is open is verified by the repository (BR-20).

**Test:** `INV-11: rejects recording a sale with no open session`
**Phase:** 2

### INV-12 — The receipt number is unique and never reused

**Mechanism:** `UNIQUE` + code

```sql
receipt_number INTEGER NOT NULL UNIQUE
```

The next number is computed as `MAX + 1` inside the transaction, including voided sales (BR-25).

**Test:** `INV-12: a voided sale does not free its receipt number`
**Phase:** 2

### INV-13 — A voided sale has a reason, a void timestamp and who voided it

**Mechanism:** row `CHECK`

```sql
CHECK (status = 'completed' OR (void_reason IS NOT NULL AND voided_at IS NOT NULL
       AND voided_by_user_id IS NOT NULL))
```

The `CHECK` refuses a `NULL` reason, not a blank one. The void transaction refuses a reason that
is blank once trimmed, whatever its caller checked (PR #11 review, 2026-12-11): test
`INV-13: a blank reason is refused, whatever the caller checked` in
`sales_local_data_source_test.dart`.

**Test:** `INV-13: rejects voiding without a reason`
**Phase:** 2

### INV-14 — The ID number is mandatory above S/700 with a Boleta

**Mechanism:** code (BR-42)

Not a `CHECK` because the threshold lives in `parameters` and can change by regulation. Checked in
the transaction that records the sale, and in the one that records its Boleta later (BR-41).

**Test:** `INV-14: requires the ID number if the total exceeds the threshold and a Boleta is issued`
**Test:** `INV-14: does not require the ID number if no Boleta is issued`
**Phase:** 2

---

## Cash

### INV-15 — At most one open cash session

**Mechanism:** partial unique index

```sql
CREATE UNIQUE INDEX idx_cash_session_open
  ON cash_sessions(status)
  WHERE status = 'open';
```

The trick: the index is on a column whose value is constant within the subset, which forces global
uniqueness of the open rows.

**Test:** `INV-15: rejects opening a session while another is open`
**Phase:** 2

### INV-16 — Withdrawals, cash deposits, voids and external withdrawals require a reason

**Mechanism:** row `CHECK`

```sql
CHECK (type NOT IN ('withdrawal','cash_deposit','void','external_withdrawal') OR reason IS NOT NULL)
```

**Test:** `INV-16: rejects a withdrawal without a reason`
**Phase:** 2

### INV-17 — A closed session has a counted amount, a variance and who closed it

**Mechanism:** row `CHECK`

```sql
CHECK (status = 'open' OR (counted_amount IS NOT NULL AND variance IS NOT NULL
       AND expected_amount IS NOT NULL AND closed_at IS NOT NULL
       AND closed_by_user_id IS NOT NULL))
```

**Test:** `INV-17: rejects closing a session without a counted amount`
**Phase:** 2

---

## Inventory

### INV-18 — `current_stock` equals the sum of movements

**Mechanism:** code, plus `recalculateStock()` as a safety net

It is the most important invariant and the least verifiable. The cache is updated in the same
transaction as the movement (BR-60), and a command exists that rebuilds it from scratch.

**Test:** `INV-18: after 100 random movements, current_stock equals the sum`
**Test:** `INV-18: recalculateStock repairs a manually corrupted cache`
**Phase:** 0

This test must run with volume, not with three movements. Volume is where sign errors show up.

### INV-19 — Shrinkage, adjustment, own use and external withdrawal require a reason

**Mechanism:** row `CHECK`

```sql
CHECK (type NOT IN ('shrinkage','adjustment','own_use','external_withdrawal') OR reason IS NOT NULL)
```

**Test:** `INV-19: rejects shrinkage without a reason`
**Phase:** 4

### INV-20 — Average cost is never negative

**Mechanism:** row `CHECK` + code

```sql
CHECK (average_cost >= 0)
```

The code handles the zero-or-negative-previous-stock case **and the zero-cost case**, where the
weighted formula does not apply (BR-61): with no stock, or with a previous cost of 0 (no cost yet),
the new cost is the purchase's own. *Widened 2026-12-16 from "the negative-previous-stock case",
when a cost of 0 came to mean no cost yet (BR-61).*

**Test:** `INV-20: with negative previous stock, the cost becomes the purchase cost`
(`test/features/purchases/data/datasources/purchases_local_data_source_test.dart`)
**Phase:** 4

### INV-21 — `reference_type` is null or from the list

**Mechanism:** row `CHECK`

```sql
CHECK (reference_type IS NULL OR reference_type IN ('sale','purchase','void'))
```

Written this way on purpose: `x IN (NULL)` is never true in SQL, and a `CHECK` on a nullable column
passes by evaluating to `UNKNOWN`, not because of the `NULL` in the list. The `IS NULL OR` form is
explicit.

**Test:** `INV-21: accepts a null reference_type`
**Phase:** 0

---

## Tab

### INV-22 — `tab_balance` equals charges minus payments

**Mechanism:** code, plus recalculation

Same nature as INV-18. Voided movements are left out of both sums (BR-24, BR-83).

**Test:** `INV-22: after 20 charges and payments, tab_balance reconciles`
**Phase:** 2

### INV-23 — A tab requires a customer

**Mechanism:** code (BR-80)

Not a `CHECK` because it involves `sale_payments` and `sales`.

**Test:** `INV-23: rejects a tab payment without a customer`
**Phase:** 2

---

## Users

### INV-24 — At least one active administrator always exists

**Mechanism:** code in a transaction (ADR-0036)

Not expressible as a constraint: it is a minimum cardinality over the whole `users` table. The users
datasource checks it inside the same transaction as every write that could break it — deactivating
a user, deleting one — and refuses with `AppError.business`. Creating the first user is the other
half: with no users at all the app shows only the first-run setup (F10), which asks for the store's
data and then for the administrator, and can create nothing but an `admin`.

The check moved from the repository to the datasource on 2026-12-09 (PR #5 review S7): every other
business refusal in the project is raised in the datasource, inside the transaction, and the
repository only re-propagates. The users page also hides "Desactivar" on the last active
administrator's row, so this refusal is the second line, not the first.

**Test:** `INV-24: rejects deactivating the last active administrator`
**Phase:** 2

### INV-25 — An assistant has no recovery code

**Mechanism:** row `CHECK`

```sql
CHECK (role = 'admin' OR (recovery_hash IS NULL AND recovery_salt IS NULL))
CHECK ((recovery_hash IS NULL) = (recovery_salt IS NULL))
```

The recovery code (BR-116) resets an administrator's PIN. An assistant holding one would hold a
way past the administrator.

**Test:** `INV-25: rejects an assistant with a recovery code`
**Phase:** 2

---

## Suppliers

### INV-26 — No two suppliers not deleted share a name or a RUC

**Mechanism:** code in a transaction (BR-127)

Not an index, because the name is compared ignoring case, accents and the spaces around it, and that
comparison is made in Dart. The suppliers datasource checks the name and the RUC inside the same
transaction as the save, whatever its caller checked, and leaves out the supplier being edited. It
refuses with `AppError.business`, and nothing is written.

Catalogued on 2026-12-17, decided by the project owner after the audit of PR #38 found the rule in the
data model and not here. The check and its two tests are from 2026-12-16; the tests gained the name.

**Test:** `INV-26, BR-127: a name already used, ignoring case, accents and the spaces around it, is refused naming the stored one, and nothing is written`
**Test:** `INV-26, BR-127: a RUC already used is refused naming whose it is, and nothing is written`
**Phase:** 4

---

## Summary

| Mechanism | Count |
|---|---|
| Row `CHECK` | 9 |
| Partial unique index | 5 |
| Code in a transaction | 13 |

INV-08 is counted under both index and code: it is the one invariant split across
two mechanisms, one clause each, decided at `schemaVersion` 2 (2026-08-16). Every
other invariant keeps exactly one mechanism, so the three counts above sum to 27
against 26 invariants — the difference is that split, not an error.

**Thirteen of twenty-six require code.** That is the set that gets forgotten, and the reason this
document exists.

## Rules

- An invariant with no assigned test **is not implemented**, even if the code happens to respect
  it today.
- When an invariant is added to the data model, it is added here in the same change.
- Tests name their invariant in the description, just as business-rule tests name their `BR-XX`.
- `/review-architecture` checks that every `INV-XX` in this document has a test naming it.

---

## Phase assignment — note of 2026-08-15

The phases in this document were assigned before `roadmap.md` drew the Phase 0 / Phase 1 cut, which
splits `catalog` by **direction of data**: Phase 0 builds the read path, Phase 1 builds every write.
Two assignments predated that cut and contradicted it, and `roadmap.md` already listed one of them
differently. They are corrected here rather than resolved silently in favour of one document.

| Invariant | Was | Now | Why |
|---|---|---|---|
| INV-02, both tests | 0 | 1 | Its mechanism is *code at product creation*. There is no creation API in Phase 0. |
| INV-01, promotion test | 0 | 1 | Deactivating a packaging is a write. The index itself stays in Phase 0. |

Everything else keeps its original phase. INV-18 and INV-21 stay in Phase 0: they belong to
`stock_movements`, not to catalog writing, and `recalculateStock()` is maintenance over movements the
seed already creates — no feature is required to exercise either.

**What covers the gap while INV-01's promotion and INV-02 are deferred.** Phase 0 seeds write with
drift companions directly, without passing through any repository, so nothing yet stops a seeded
product from lacking its factor-1 packaging. Phase 0 therefore carries one extra test, which is not
tied to a single invariant:

**Test:** `seeded demo data satisfies all 23 invariants`

It asserts the whole seeded dataset against every rule in this document, including the ones with no
enforcing code yet. It is the temporary net until Phase 1 brings the write path, and it has a second
use that outlives it: it exercises the real indexes and `CHECK` constraints against realistic data
instead of against hand-built test cases.

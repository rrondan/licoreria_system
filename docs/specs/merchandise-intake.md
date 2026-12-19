# Spec: merchandise intake — a purchase by pack, with weighted average cost

- **Status:** approved by Richard Rondán on 2026-12-16
- **Rules:** BR-01, BR-03, BR-04, BR-06, BR-60, BR-61, BR-66, BR-73, BR-110, BR-111, BR-113, BR-115, BR-117,
  BR-119, BR-120; INV-18, INV-20, INV-21, INV-24; flow F5 (`docs/product/03-operational-flows.md`); ADR-0022,
  ADR-0024, ADR-0029, ADR-0036, ADR-0039
- **Read first:** `CLAUDE.md`, `REVIEW.md`, `docs/domain/04-invariants.md`, F5 in
  `docs/product/03-operational-flows.md`, §3 and §7 of `docs/domain/01-data-model.md`

## Problem

The supplier arrives with ten packs, and the system has nowhere to put them. Today stock comes in only
through the stocktake (BR-65, `CatalogLocalDataSource.recordStocktake`), which carries no cost, so every
product's `average_cost` is 0. Without a cost there is no margin, and the vision's second problem — "she
does not know what she earns", products sold at nearly cost without her knowing — stays unsolved.

This is step 1 of Phase 4 (`docs/plan/roadmap.md`): recording a purchase by pack, which brings the stock in
as movements and recomputes the weighted average cost. Both exit criteria of the phase fall here.

What it builds on:

- The three tables exist since v1 and need no migration: `purchases`
  (`lib/core/database/tables/purchases_table.dart`, with `user_id` and `authorized_by_user_id` since v3),
  `purchase_lines` (`purchase_lines_table.dart`, with `applied_factor` as the snapshot) and `suppliers`.
  Nothing writes them yet; no database holds a row of them.
- `InventoryLocalDataSource.recordMovement` (`lib/core/datasources/inventory_local_data_source.dart`) writes a
  movement, its cache update and its outbox row, and joins the caller's transaction.
- `Permission.recordPurchases` (`lib/core/auth/permission.dart`) exists and is denied to the assistant.
- The `type = 'purchase'` and `reference_type = 'purchase'` values already pass the `CHECK`s of
  `stock_movements`.

## Requirements

| # | Requirement | Rule | Checked by |
|---|---|---|---|
| R1 | A sixth tab, **Compras**, after Clientes, opens the purchase being written. Both roles see the tab. | BR-115, *P5* | widget test |
| R2 | The administrator writes a purchase with no further step. The assistant sees the authorization panel instead of the purchase, and the administrator types her PIN there. Only a right PIN produces an **authorization** — a value that only the core PIN check can create, holding the administrator's id — and with it the assistant writes **that one** purchase. The authorization has no time limit. It ends when the purchase is discarded, when "Nueva compra" is taken after recording (R26), and on "Cambiar usuario" (R5): the next purchase asks again. | BR-115, BR-110, *P14*, *P15* | widget test, bloc test |
| R3 | The authorization's PIN is checked by the same code as sign-in, moved to `core/auth/` (see Notes): a wrong PIN counts towards the BR-117 wait for that administrator, a waiting one is told how long, and a right PIN puts her count back to zero. | BR-111, BR-117 | test against a real database |
| R4 | The use case records a purchase for the administrator, or for an assistant holding an authorization whose administrator is still active when it records. Anything else is refused with its message and writes nothing. | BR-115 | unit test |
| R5 | **"Cambiar usuario" discards the purchase being written**, and its authorization. *Since 2026-12-19, with a line it asks first, as "Descartar compra" does (R16); until then it did not ask.* The purchase's bloc is created by its page (`getIt` factory, as `SaleBloc` is), and signing out leaves the shell, so it goes with it. Checked by signing out with a purchase half written and signing in as the other user: the purchase is empty. | BR-115, BR-110 | widget test |
| R6 | A barcode scanned, or typed and Entered, in the search field is looked up among the packagings of non-deleted products, active or not, and among the active products' names live as she types, as the sale does. Digits typed before a scan, and `6*`, are not a quantity here: they are part of what she searched. | BR-03, BR-08, BR-92, *P16* | widget test |
| R7 | A barcode found on more than one packaging is reported and adds nothing. | BR-04 | unit test |
| R8 | A barcode on no packaging, or only on a deleted product's, adds nothing; the field keeps the code and says it is not in the catalog. | *P7* | widget test |
| R9 | A barcode or a name that leads to an inactive product adds nothing, with its message. An active product with no active packaging of type `purchase` or `both` adds nothing, with its own message. | *P8* | widget test |
| R10 | Otherwise a line is added for the product. When the barcode belongs to an active packaging of type `purchase` or `both`, that packaging is chosen; otherwise — a name, or a barcode on an inactive or `sale`-only packaging — none is chosen. The line's picker lists the product's active packagings of type `purchase` or `both`, each with its factor, ordered by factor and then by name. With exactly one, it is chosen on its own. | BR-03, BR-01 | widget test |
| R11 | Adding a product and packaging already on the purchase adds no second line: it takes her to that line's packs. Adding a product that already has a line with no packaging chosen, again with none chosen, takes her to that line's packaging. The same product in another packaging is a line of its own. **Choosing on a line's picker a packaging that another line of the same product already has is allowed**: the two lines stay apart, are recorded as two `purchase_lines` rows, and R21 averages them together. | *P12*, *P18* | bloc test |
| R12 | Each line takes how many packs arrived — a whole number from 1 to 999,999 — and the cost **per pack**, read as BR-120 says, up to `Money.maxCentimos`. The cost may be S/ 0.00 if she types it; an empty cost is refused. The use case checks both again. | BR-01, BR-119, BR-120, *P9* | unit test, widget test |
| R13 | Each line shows, as she types: the units that come in (`packs × factor`), the cost per unit (*P3*), the line's subtotal (`packs × cost per pack`, exact), and the product's **current cost per unit** and the one it will have after this purchase, from the figures on screen. **The "after" counts only the product's valid lines** — a packaging chosen, packs from 1 to 999,999 and a valid cost; with none valid it is not shown, only the current cost. | F5 2d, BR-61, *P11*, *P20* | widget test |
| R14 | The purchase shows its total, the sum of the line subtotals, over "Compáralo con el documento del proveedor". A line subtotal, or the total, over `Money.maxCentimos` is refused with its message. | F5 3 | unit test |
| R15 | The purchase takes, optionally, a document type — "Sin documento", "Factura", "Boleta", "Guía de remisión" — and a number of up to 20 characters (`TextLimits.documentNumber`, new), enabled only with a type other than "Sin documento". As BR-119 says for text, the field holds the limit and the use case does not. Stored as `document_type` `none`, `invoice`, `boleta`, `delivery_note`, and `document_number` trimmed, or NULL when empty. | F5 1, BR-119, *P6* | unit test |
| R16 | A line can be removed. The purchase can be discarded, which asks first when it has a line. Leaving the tab keeps it as it was. | — | widget test |
| R17 | "Registrar compra" is enabled with at least one line. It validates every line per field, on save then live (ADR-0039), and records nothing while one is wrong. | ADR-0039 | widget test |
| R18 | On confirm, **in one transaction**: the `purchases` row (`supplier_id` NULL, `occurred_at` now, the document, `total`, `notes` NULL, `user_id` the user signed in, `authorized_by_user_id` the authorization's administrator or NULL); one `purchase_lines` row per line, with `applied_factor` the packaging's factor **read inside the transaction**, `base_quantity = packaging_quantity × applied_factor`, the line's `base_unit_cost` and `subtotal`; and one `stock_movements` row per line through `InventoryLocalDataSource.recordMovement` — `type 'purchase'`, `+base_quantity`, the packaging and its quantity, the `base_unit_cost`, `reference_type 'purchase'`, `reference_id` the purchase, the same `occurred_at`. If any write fails, nothing is kept. | BR-60, BR-01, ADR-0024, INV-18, INV-21 | test against a real database |
| R19 | `purchases.total` equals the sum of its lines' `subtotal`, and each line's `base_quantity` equals `packaging_quantity × applied_factor`. | F5 4 | test against a real database |
| R20 | Between adding a line and confirming, the packaging may have changed. **A different factor** refuses the whole purchase with "cambió"; **a packaging that can no longer be bought** — deactivated, deleted, made `sale` only, or its product deactivated or deleted — refuses it with "ya no se puede comprar". Nothing is written, and the purchase stays on screen to correct. | BR-06, *P13* | test against a real database |
| R21 | Each product's `average_cost` is recomputed once per purchase, inside the same transaction. Its `current_stock` and `average_cost` are read **once, before the first movement of this purchase**, and its lines are grouped: `round((stock × average_cost + Σ subtotals) / (stock + Σ base quantities))`. **When that stock is zero or less, or that average cost is 0** (*P1*), the new cost is `round(Σ subtotals / Σ base quantities)`. Rounding is half up, to the céntimo. Only a purchase changes it. | BR-61, *P1*, *P3* | unit test, test against a real database |
| R22 | The test `INV-20: with negative previous stock, the cost becomes the purchase cost` exists and passes: stock −5 at S/ 3.00, a purchase of 12 at S/ 2.50, gives 7 units at S/ 2.50. | INV-20 | test against a real database |
| R23 | Two purchases of the same product at different prices give the weighted cost: 24 units bought at S/ 2.50, then 24 more at S/ 3.10, from zero stock, give S/ 2.80; and with 10 sold in between — written as a `sale` movement of −10 through `recordMovement`, with no cash session — 14 at S/ 2.50 and 24 at S/ 3.10 give S/ 2.88. | BR-61, phase exit criterion 2 | test against a real database |
| R24 | Inside the same transaction, the outbox gets an `insert` for the `purchases` row and for each `purchase_lines` row, and an `update` for each `products` row whose cost was written, with the payload the catalog writes for a product. The movements' rows come from `recordMovement`. | ADR-0029 | test against a real database |
| R25 | **Price under cost.** A line warns, before confirming, for each active packaging of its product with a price whose `price` is less than the cost per unit it would have after this purchase × the packaging's factor. The ambient price counts; the chilled surcharge does not. The warning never blocks, and with no valid line of the product (R13) there is none. | BR-66, *P4*, *P20* | unit test, widget test |
| R26 | After recording, the screen shows what changed, per product: units before → after and cost per unit before → after, from what was written; and lists again every packaging left priced under its new cost (R25). An authorized assistant sees this summary too: it is still the purchase that was authorized. "Nueva compra" starts an empty purchase for the administrator, and returns the assistant to the authorization panel. | F5, BR-66, BR-115, *P4*, *P11*, *P14* | widget test |
| R27 | Recording needs no open cash session, and moves no cash. Paying the supplier from the drawer is a withdrawal of BR-73, recorded in Caja. | BR-73 | test against a real database |
| R28 | A purchase with a returnable's packaging records the contents only: no stock of an empty moves. **Replaced on 2026-12-17 by `docs/specs/empties-to-supplier.md`**: a purchase now moves the empties handed to the supplier out of the stock of empties (BR-32). Its test passes the crate's rows at 0, and still expects the empties' stock unchanged. | *P2* | test against a real database |
| R29 | The phase's first exit criterion holds: a purchase of 10 products in packs is recorded in under 10 minutes, by keyboard and scanner, timed in the app. | roadmap, Phase 4 | QA case "Ten products in packs, timed" |
| R30 | The assistant never sees a cost outside an authorized purchase and its summary: without an authorization, the tab shows only the authorization panel. | BR-110, BR-113 | widget test |
| R31 | **A free purchase meets *P1*.** From zero stock, 12 units bought at S/ 0.00 leave the cost at 0; 12 more bought next at S/ 3.00 give a cost of S/ 3.00, not S/ 1.50. With a cost of S/ 3.00 and 12 units on hand, 12 more at S/ 0.00 give S/ 1.50. | BR-61, *P1*, *P9* | test against a real database |
| R32 | **The authorization's PIN field** takes digits only, up to 4. "Autorizar" is disabled until there are 4, so a shorter PIN is never checked and never counts towards the BR-117 wait. It has no text of its own. | BR-111, BR-117, *P17* | widget test |
| R33 | When Compras cannot read the products it can buy, or the active administrator, it shows "No se pudo leer el catálogo. Sal de Compras y vuelve a entrar." in place of the purchase or of the authorization panel, and records nothing. | *P21* | bloc test |
| R34 | **Enter moves along the line.** Enter in a line's "Empaques" takes the keyboard to that line's "Costo por empaque"; Enter in "Costo por empaque" takes it back to the search field, for the next scan. | F5, R29, *P25* | widget test |
| R35 | **A wrong PIN keeps the keyboard in the field.** After a wrong PIN on the authorization panel, the field is emptied and still has the keyboard, so the administrator types again without a click. | BR-117, *P26* | widget test |
| R36 | **Every error on a line is read whole** at 1366×768 (ADR-0038): none is cut short or ends in "…". "Escribe cuántos empaques llegaron." is the longest. | ADR-0038, ADR-0039, *P27* | widget test at 1366×768 |
| R37 | **The packaging picker shows when it has the keyboard**, with the same focus border the line's text fields show (the theme's focus colour, 2 px), so she sees where the keyboard is after a product is added again (R11). | ADR-0038, *P28* | widget test |
| R38 | **Choosing a packaging on a line's picker takes the keyboard to that line's "Empaques"**, so the packs are typed with no click: a purchase by keyboard and scanner (R29) never needs the mouse. | F5, R29, *P29* | widget test |
| R39 | **Closing the program with a purchase that has a line asks first**, with the question and the buttons of "Descartar compra" (R16), whatever tab is open. "Volver" leaves the program open and the purchase as it was; "Descartar" closes the program. With no line, on the summary or on the authorization panel, it closes without asking. Closing again while it asks does nothing. While the purchase is being recorded the window does not close; once it ends, the summary or the refusal shows and closing works as above. It covers closing the window; Windows shutting down does not wait for an answer. "Cambiar usuario" asks the same since 2026-12-19 (R5). | *P30* | widget test; by hand in the app, closing the window |

### Text on screen

Every text is Spanish, as she reads it. The tab's name goes with the other tabs' in `AppStrings`; the rest in
`PurchasesStrings`.

| Where | Text |
|---|---|
| Tab (`AppStrings.tabPurchases`) | Compras |
| Title | Nueva compra |
| Authorization panel, assistant | Registrar una compra necesita al administrador. Que escriba su PIN para autorizar esta compra. |
| Authorization panel, field | PIN de {name} |
| Authorization panel, button | Autorizar |
| Authorization, wrong PIN | PIN incorrecto. Vuelve a intentar. |
| Authorization, wait (BR-117) | Demasiados intentos con PIN incorrecto. Espera {wait} y vuelve a intentar. |
| Authorized, under the title | Autorizada por {name} |
| Refused by the use case (R4) | Registrar una compra necesita al administrador. |
| Document | Documento |
| Document choices | Sin documento · Factura · Boleta · Guía de remisión |
| Document number | Número |
| Search field hint | Escanea una unidad o escribe el nombre |
| Unknown barcode | El código {barcode} no está en el catálogo. Dalo de alta en Catálogo y vuelve a escanearlo. |
| Barcode on more than one packaging (BR-04) | El código {barcode} está en más de un producto. Corrígelo en Catálogo. |
| Inactive product | {product} está desactivado. Actívalo en Catálogo para comprarlo. |
| No packaging can be bought | {product} no tiene un empaque de compra. Agrégalo en Catálogo. |
| Empty purchase | Escanea una unidad del primer producto que llegó. |
| Line columns — each one labels its value on every line; "Producto" labels the product's name (*P23*) | Producto · Empaque · Empaques · Costo por empaque · Unidades · Costo por unidad · Subtotal |
| Packaging choice | {packaging} ({factor} u.) |
| Packaging not chosen | Elige el empaque. |
| Packs empty or zero | Escribe cuántos empaques llegaron. |
| Packs over the cap | Hasta 999,999. |
| Cost empty | Escribe el costo del empaque. |
| Cost not an amount, or over the cap | Escribe un monto válido, por ejemplo 12.50 o 1,526.50. |
| Line, current and new cost | Costo por unidad: S/ {before} → S/ {after} |
| Line, current cost only (R13, no valid line) | Costo por unidad: S/ {before} |
| Line, price under cost (R25) | {packaging}: precio S/ {price}, costo S/ {cost}. Se vende bajo el costo. |
| Line subtotal over the cap | El subtotal pasa de S/ 999,999.99. |
| Remove line | Quitar |
| Total | Total |
| Under the total | Compáralo con el documento del proveedor. |
| Total over the cap | El total pasa de S/ 999,999.99. |
| Discard | Descartar compra |
| Discard, question | ¿Descartar esta compra? Se pierden sus {n} líneas. |
| Discard, question, one line | ¿Descartar esta compra? Se pierde su línea. |
| Discard, buttons | Descartar · Volver |
| Confirm | Registrar compra |
| Factor changed (R20) | {product}: el empaque {packaging} cambió mientras escribías. Revisa la línea. |
| Packaging no longer bought (R20) | {product}: el empaque {packaging} ya no se puede comprar. Revisa la línea. |
| Reading failed (R33) | No se pudo leer el catálogo. Sal de Compras y vuelve a entrar. (`PurchasesStrings.loadFailed`) |
| Recording failed | No se pudo guardar la información. Vuelve a intentar; si continúa, avisa al técnico. (`AppStrings.persistenceUnexpected`) |
| Recorded, title | Compra registrada · S/ {total} |
| Recorded, per product | {product}: {before} → {after} unidades · costo por unidad S/ {before} → S/ {after} |
| Recorded, under-cost heading | Se venden bajo el costo: |
| Recorded, button | Nueva compra |

The authorization panel has no text for "no active administrator": INV-24 keeps one at all times.

## Decisions

Decided by the owner on 2026-12-16, every one as recommended. P14 to P16 came from the cold review and were
decided the same day.

| # | Question | Decided | Why |
|---|---|---|---|
| P1 | What cost does counted stock carry? (`status.md` open question 12) | **An average cost of 0 means "no cost yet"**: the purchase sets its own cost, as BR-61 does for stock of zero or less. No migration. **The S/ 0.00 purchase falls in the same case:** a product whose cost is 0 because everything bought so far came free (*P9*) is treated as having no cost, so the next paid purchase takes its own cost and the free units do not lower it. A free purchase over a cost above 0 is averaged as usual and lowers it. Accepted, and pinned by R31. | Counted stock has no cost, and averaging with it gives a cost near 0 (100 counted and 10 bought at S/ 3 give S/ 0.27). The alternatives add work on go-live day (a cost on the first count) or a column. |
| P2 | Does a purchase move the empties handed to the supplier? | **No, not in this step.** A purchase records the contents only. The empties handed to the supplier become a step of their own in Phase 4, or part of step 3, and go to "Rules not yet decided" until then. **Replaced on 2026-12-17 by `docs/specs/empties-to-supplier.md`**, which decides that a purchase moves them, once per returnable type. | No rule covers it, and nothing makes the stock of empties go down today. It is not one of the exit criteria. |
| P3 | How is the cost per unit rounded, and what does the average use? | **`base_unit_cost` is the cost per pack ÷ factor, rounded half up to the céntimo. The line's subtotal is exact (packs × cost per pack). The average is computed from the exact subtotals and rounded once.** §7's formula changes from `quantity × new_cost` to the lines' subtotals. | The total matches the supplier's document to the céntimo, and the average carries no rounding error from each unit. |
| P4 | When does BR-66 warn? | **On the line, before confirming, and again in the summary after recording.** | Before confirming is where a mistyped cost gets caught; afterwards is what F5 says. |
| P5 | Where is the purchase, and how does the assistant get authorized? | **A sixth tab, Compras, for both roles.** The assistant sees a panel where the administrator types her PIN; a wrong PIN counts towards BR-117. The authorization covers one purchase. "Cambiar usuario" discards the purchase being written. | BR-115 lets the assistant record a purchase with the PIN, so the entry cannot be hidden from them (BR-113); discarding on a change of user keeps costs from the next person. |
| P6 | Does the purchase ask for the document type? | **Yes**: Sin documento, Factura, Boleta, Guía de remisión. The number is optional, up to 20 characters, enabled only with a type. The 20 is a new limit in BR-119. | The column exists with its four values, and the tax reports read it with `sales.issued_document`. |
| P7 | An unknown barcode in a purchase | **It is reported and the field keeps the code.** The product is created in Catálogo; there is no quick add inside the purchase. | BR-93 and BR-114 are the sale's; an authorized assistant could otherwise create products outside the sale. |
| P8 | An inactive product | **Refused**, as the stocktake does (BR-65). | Nobody restocks what the store stopped selling. |
| P9 | A cost of S/ 0.00 | **Accepted when she types it**; an empty cost is refused. | Suppliers give free packs (*bonificación*), and that is their true cost. See *P1* for how it meets an average of 0. |
| P10 | Correcting a purchase recorded wrong | **No edit and no void in this step.** It goes to "Rules not yet decided". Meanwhile the stock is corrected with a count; the cost is not. | Undoing a weighted average is not a reversing movement; it needs its own rule. |
| P11 | Where does she see the average cost? | **On the purchase line, before → after, and in the summary after recording.** The catalog does not change. | It is where exit criterion 2 is checked, and it shows costs only inside the purchase (BR-110). |
| P12 | The same product and packaging twice | **It goes to the existing line.** Another packaging of the same product is a line of its own. | It is how the sale treats a second scan (F1 step 4). |
| P13 | A packaging changed while she was writing | **The whole purchase is refused**, nothing is written, and she reviews the line. | As BR-28 does for a sale: the cost she typed was per the old pack. |
| P14 | Does the authorized assistant see the summary, with its costs, after recording? | **Yes**: it is still the purchase that was authorized. "Nueva compra" then returns them to the authorization panel. | The costs of that purchase were already on screen while they wrote it; hiding them a moment later protects nothing. |
| P15 | Does the authorization expire? | **No.** It ends when the purchase is discarded, when "Nueva compra" is taken after recording, and on "Cambiar usuario". | BR-115 speaks of "that one purchase", not of a time; a purchase is written calmly (F5). |
| P16 | Does the purchase's search field take a quantity before a scan (`6*`, digits then a scan)? | **No.** The packs are typed on each line; what is typed before a scan is part of the search. | The quantity of a purchase is in packs, not units, and has its own field; only the scan-or-typing distinction moves to `core/`. |
| P17 | What does the authorization panel do with a PIN shorter than 4 digits? | **"Autorizar" stays disabled until 4 digits are typed.** No text of its own; a shorter PIN is never checked and never counts towards BR-117. | As sign-in does: it checks the PIN only on the fourth digit. |
| P18 | R11 left two cases: a product added again while its line has no packaging chosen, and a packaging chosen on the picker that another line of the same product already has. | **The first goes to the existing line; the second is allowed**, and the two lines stay apart. | The first is P12 again. The second needs no text, R19, R21 and R24 still hold, and it lets her record a free pack (*bonificación*, *P9*) on a line of its own, apart from the paid ones. |
| P19 | Done when 2 asks the sign-in and change-PIN tests to pass unchanged, and four of them name `UsersStrings.wrongPin`, which moves to `AppStrings`. | **They change only the constant's owner**, `AppStrings.wrongPin`; no test is removed and no expectation changes. `UsersStrings` keeps no alias. | An alias only tests use is an unconsumed declaration, a finding under ADR-0034. |
| P20 | What does the "after" cost of R13, and the warning of R25, show while a line of the product is incomplete? | **The "after" counts only the product's valid lines.** With none valid, the line shows only the current cost ("Costo por unidad: S/ {before}") and no price-under-cost warning. | An invalid line cannot be recorded, so leaving it out is what would be written; the preview keeps up as she types. |
| P21 | What does Compras show when it cannot read the products it can buy, or the active administrator? | **A text of its own: "No se pudo leer el catálogo. Sal de Compras y vuelve a entrar."**, in place of the purchase or of the authorization panel. | Every other feature has its own load-failed text, and the sale's reads the same way; the generic text is about saving, not reading. |
| P22 | The PIN check moved to `core/` (Notes) takes its tests and the texts it raises. Do they count as "changed" under Done when 2? | **No.** Tests of moved code move to the mirrored path under `test/core/`, unchanged but for imports and the owner of a moved constant; every text the moved code raises (`wrongPin`, `pinLocked`, `userInactive`, `waitSeconds`, `waitMinutes`) moves to `AppStrings`, with no copy in `UsersStrings`. | `test/` mirrors `lib/` (CLAUDE.md), `core/` cannot import a feature's texts, and a copy kept in `UsersStrings` would be two literals of one text. A verifier read the earlier wording strictly and one round tried to undo the move. |
| P23 | `PurchasesStrings.columnProduct` ("Producto") was defined but not shown: the line showed the product's name with no label. Is it shown, or removed? | **Shown**: it labels the product's name on every line, as the other columns label theirs. | The text table already lists it among the line's columns; a label nobody reads is a constant nobody uses (ADR-0034). |
| P24 | `/review-architecture` reports a blocker that predates this branch: `BaseLocalDataSource.mapSqliteException` is public and used only in its own file and test (since `40e2e4d`, the backup). Is it fixed here? | **No.** It is recorded as debt in `status.md`, and it is the one blocker Done when 2 accepts. | It belongs to the backup's pull request; fixing it here would put a change unrelated to the purchase in this one. |
| P25 | The QA run found that Enter in "Empaques" leaves the keyboard nowhere, while the ten-product case types packs, Enter, cost, Enter. The spec said nothing. Does Enter move to the cost? | **Yes** (R34): Enter in "Empaques" goes to that line's "Costo por empaque", and Enter in the cost goes back to the search field, as it already does. | A purchase of ten products by keyboard and scanner in under ten minutes (R29) needs the keyboard to stay in the line. |
| P26 | The QA run found that a wrong PIN empties the authorization's field and takes the keyboard out of it. Does it keep the keyboard? | **Yes** (R35). | The administrator is at the counter typing her PIN: a second try should not need the mouse. |
| P27 | The QA run found the "Empaques" error drawn cut as "Escribe cuántos empaques l…": the field is narrow and the error has three lines at most. Is the error read whole? | **Yes** (R36): every error on a line is read whole at 1366×768. How (a wider field, more lines, the error under the line) is the build's choice, with its width a token. | An error that cannot be read does not tell her what to fix (ADR-0039). |
| P28 | The second QA run could not show that adding a product again takes the keyboard to its packaging picker (R11); the owner checked by hand that Enter opens the picker, so the keyboard is there, but the picker shows no sign of it. Does it show its focus? | **Yes** (R37): the same focus border the text fields show. | A keyboard that cannot be seen cannot be followed; the text fields already show theirs. |
| P29 | The QA run, and the owner by hand, found that choosing a packaging leaves the keyboard on the picker: the packs need a Tab or a click. Does choosing move it to "Empaques"? | **Yes** (R38). | The packs are the next thing she types; R29 times a purchase by keyboard and scanner. |
| P30 | Closing the program dropped a half-written purchase without a word (D35, found while writing the user manual). Does it ask, keep the purchase, or stay as it is? | **It asks before closing, the same as discarding it** (R39). Decided 2026-12-17. | Lines typed from a supplier's document take time to type again, and a window is easy to close by mistake. |

## Out of scope

- **Choosing the supplier**: step 2, `suppliers`. Until then every purchase stores `supplier_id` NULL; no store
  has a supplier to choose, since nothing creates one.
- **A list of past purchases** and its detail: not in F5. Goes with step 2, or to Phase 5's reports.
- **Editing or voiding a purchase** (*P10*).
- **The empties handed to the supplier** (*P2*).
- **The NRUS annual purchase threshold** (BR-50): Phase 5.
- **A purchase dated in the past**: `occurred_at` is now.
- **Notes on a purchase**: `purchases.notes` stays NULL.
- **Creating a product from the purchase**: it is created in Catálogo (*P7*).
- **Showing the average cost in the catalog**: *P11*.
- **Choosing among several administrators** in the authorization panel. Only the first-run setup creates an
  administrator today (`UsersRepository.createFirstAdmin`; the users screen creates assistants only), so the
  panel asks for the PIN of the one active administrator. If a later change allows a second, the panel gains a
  picker then.

## Done when

1. Every requirement is met, and each one has a test that fails without it, or a QA case in
   `docs/qa/merchandise-intake.md`.
2. The project's checks pass: those of `REVIEW.md` — `flutter analyze`, `tool/check_architecture.dart`,
   `flutter test` — and `/review-architecture` reports no blockers but one that predates this branch:
   `BaseLocalDataSource.mapSqliteException`, public and used only in its own file and test since `40e2e4d`, which
   is recorded as debt in `status.md` and not changed here (*P24*). The sign-in and change-PIN tests pass
   unchanged after the PIN check moves to `core/`: no test removed and no expectation changed. The only edit
   allowed in them is the owner of a moved constant (`UsersStrings.wrongPin` becomes `AppStrings.wrongPin`), and
   `UsersStrings` keeps no alias of it (*P19*). **The code that moves to `core/` takes its tests and its texts
   with it** (*P22*): its tests move to the mirrored path under `test/core/` (`test/` mirrors `lib/`), unchanged
   but for imports and the owner of a moved constant, and every text it raises — `wrongPin`, `pinLocked`,
   `userInactive`, `waitSeconds`, `waitMinutes` — moves to `AppStrings`, with no copy left in `UsersStrings`.
3. These documents say what changed:
   - `docs/domain/02-business-rules.md`: BR-61 gains *P1* (with the free purchase of R31) and *P3*; BR-66 gains
     *P4*; BR-115 gains *P5*, *P14*, *P15*, *P17*, R3 and R5; BR-119 gains the document number's 20; "Rules not yet
     decided" gains two: how a purchase recorded wrong is corrected (*P10*), and the empties handed to the
     supplier (*P2*).
   - `docs/domain/01-data-model.md`: §7's average-cost formula says it uses the lines' subtotals and how it
     rounds (*P3*), and the zero-cost case (*P1*).
   - `docs/domain/04-invariants.md`: INV-20's "the code handles the negative-previous-stock case" adds the
     zero-cost case (*P1*).
   - `docs/product/03-operational-flows.md`: F5 says where it is (the Compras tab), the assistant's
     authorization, that the supplier comes with step 2, the warning before and after, and the summary.
   - `docs/product/02-glossary.md` and `lexicon.md`: "cost per pack", *"costo por empaque"*, and
     "authorization", *"autorización"*, if they are not there.
   - `docs/plan/status.md`: open question 12 moves to Decisions made with the date and the reason (*P1*); the
     partition of Phase 4 gains the empties handed to the supplier (*P2*); a new open question for Phase 5 —
     a sale of a product with no cost yet stores `base_unit_cost` 0 (BR-100), so the margin report would show
     it at 100% margin, and every product starts that way; a debt for `BaseLocalDataSource.mapSqliteException`
     (*P24*); and the phase's progress.
   - `docs/qa/merchandise-intake.md`: the QA cases, including "Ten products in packs, timed" (R29).

## Notes for whoever builds it

- **A new feature, `purchases`.** It cannot import `catalog`, `sales` or `users` (CLAUDE.md, Architecture 4).
  Three things it needs live in those features today. Move them up to `core/` **before** the feature, each in
  its own commit, with the existing tests passing unchanged:
  - **The PIN check.** `UsersLocalDataSource.checkPin` (`lib/features/users/data/datasources/
    users_local_data_source.dart`) with its wait, `PinAttemptRules`
    (`lib/features/users/domain/usecases/pin_attempt_rules.dart`), the hash verification of `CredentialHasher`
    (`lib/features/users/data/security/credential_hasher.dart`), and the two texts `UsersStrings.wrongPin` and
    `UsersStrings.pinLocked`, to `core/auth/` and `AppStrings`. `users` and `purchases` both consume them; two
    copies of the wait would drift. The same core contract gives the purchase the active administrator to ask
    for, and creates the authorization of R2 — so a caller cannot make one without the PIN.
  - **The product's outbox payload.** `CatalogOutboxSerializer.product` takes the catalog's `Product` entity,
    which cannot move. Add a builder in `core/` from the drift row, the one source of the `products` payload's
    shape; `CatalogOutboxSerializer.product` delegates to it, and a test asserts both give the same map. A
    product row of another shape breaks Phase 6's sync.
  - **The scan detector.** `ScanDetector` (`lib/features/sales/presentation/forms/scan_detector.dart`) imports
    `SaleQuery`, which imports the sales domain's `CartLine` for the quantity cap. With *P16* the purchase needs only the scan-or-typing distinction: split that part out to `core/` and leave the quantity
    reading in `sales`. Do not move `CartLine`.
- **`InventoryLocalDataSource.recordMovement` already writes the movement's outbox row and the stock cache**;
  the purchase's datasource calls it inside its own transaction and does not touch `current_stock` itself.
  It does not touch `average_cost`: that update is the purchase's.
- **Read each product's stock and cost once, before its first movement** (R21). `recordMovement` adds to
  `current_stock` per line, so a product with two lines read after the first would be averaged over the wrong
  stock. And read them inside the transaction, as `recordStocktake` does: the sale in another tab may sell the
  same product while she types. The "after" figures on screen are a preview; the summary of R26 shows what was
  written.
- **Every product in the demo seed has stock and `average_cost` 0** (`opening_stock` movements, no cost). That
  is exactly *P1*'s case, so with the demo data the first purchase of any product hits it.
- **The packaging's factor is a snapshot** (`applied_factor`). Read it from the packaging inside the
  transaction, not from the line on screen, and compare (R20).
- **The cost per pack is not stored.** `purchase_lines` keeps `base_unit_cost` (rounded) and `subtotal`
  (exact); the pack cost is `subtotal / packaging_quantity`, which is exact because `subtotal` is
  `packaging_quantity × pack cost`.
- **`stock_movements` has no `user_id`.** Who brought the stock in is on the purchase (`reference_id`).
- **No feature listens to `CurrentUser.changes` today, and R5 does not need to.** Signing out redirects to
  `/sign-in`, outside the shell, so a page-scoped bloc goes with it. Do not register the bloc as a singleton.
- **`AppShell.tabs`** (`lib/core/navigation/app_shell.dart`) lists the tab names in branch order; the router's
  branches (`lib/core/navigation/app_router.dart`) get the sixth. Check that six tabs fit the bar at 1366×768.
- `Money.maxCentimos` is 99,999,999. `TextLimits` has no category for a document number; `documentNumber = 20`
  is new (the 20 of `phone` is a phone's), with its line in BR-119.
- `AmountField` has no error text of its own; the amount text in the table is the one `CashStrings` and
  `SalesStrings` already carry, copied into `PurchasesStrings`.
- The text "El código {barcode} está en más de un producto…" mirrors `SalesStrings.barcodeDuplicated`; the
  purchase gets its own copy, since the feature cannot import `SalesStrings`.

## Changes

- **2026-12-16** — Added R32 and decision P17: the authorization panel's "Autorizar" stays disabled until the
  PIN has 4 digits, and a shorter PIN is never checked nor counted towards BR-117. The build's plan found that
  the spec had no behaviour for a short PIN (`/rr-dev:build-spec`, run `wf_82ee3b6d-12f`). Decided by the owner
  the same day.

- **2026-12-16** — Rewrote R11 and added decision P18: a product added again while its line has no packaging
  chosen goes to that line, and choosing on the picker a packaging another line of the same product already has
  is allowed, the two lines kept apart. The build's plan found R11 silent on both (`/rr-dev:build-spec`, run
  `wf_568bc1a8-d4f`). Decided by the owner the same day.

- **2026-12-16** — Added decisions P19 and P20. Done when 2 now says what "unchanged" allows: only the owner of
  a moved constant changes in the sign-in and change-PIN tests, with no alias left in `UsersStrings` (ADR-0034).
  R13 and R25 now count only the product's valid lines for the "after" cost and the warning, with a new text for
  the current cost alone. The build's plan found both silent (`/rr-dev:build-spec`, run `wf_a4be0367-7de`).
  Decided by the owner the same day.

- **2026-12-16** — Added R33 and decision P21: Compras shows a text of its own,
  `PurchasesStrings.loadFailed`, when it cannot read the products it can buy or the active administrator. The
  builder found no text for it (`/rr-dev:build-spec`, run `wf_d653dabe-937`, round 1). Decided by the owner the
  same day.

- **2026-12-16** — Added decision P22 and widened Done when 2: the code moved to `core/` takes its tests to the
  mirrored path and every text it raises to `AppStrings`, with no copy in `UsersStrings`. The verifiers of the build
  (`/rr-dev:build-spec`, run `wf_9add5feb-c5a`) read the earlier wording as forbidding the moves, and one round
  began undoing them. Decided by the owner the same day.

- **2026-12-16** — Added decisions P23 and P24. The line's "Producto" label is shown on every line, as the text
  table already listed it. Done when 2 accepts one blocker of `/review-architecture` that predates this branch,
  `BaseLocalDataSource.mapSqliteException`, recorded as debt in `status.md` instead (Done when 3 gains it). The
  builder asked about the first, and found the second (`/rr-dev:build-spec`, run `wf_a48bdc71-fb5`). Decided by
  the owner the same day.

- **2026-12-16** — Added R34 to R36 and decisions P25 to P27, from the first QA run of
  `/rr-dev:qa-feature merchandise-intake` (`docs/qa/merchandise-intake.md` at `744bc0c`): Enter in "Empaques" goes
  to the line's cost, a wrong PIN keeps the keyboard in the authorization's field, and every error on a line is
  read whole at 1366×768. The run found the cut error (case C7) and the two keyboard gaps, on which the spec was
  silent. Decided by the owner the same day.

- **2026-12-16** — Added R37 and R38 and decisions P28 and P29, from the second QA run of
  `/rr-dev:qa-feature merchandise-intake` (at `8473f01`) and the owner's check by hand: the packaging picker shows
  its focus, and choosing a packaging takes the keyboard to the line's "Empaques". The run could not show where the
  keyboard was after a product was added again (case C7); by hand, the picker had it but showed nothing. Decided by
  the owner the same day.

- **2026-12-17** — Added R39 and decision P30: closing the program with a half-written purchase asks first, as
  discarding it does. The spec said what "Cambiar usuario" does and nothing of closing the window (D35 in
  `docs/plan/status.md`). Decided by the owner the same day.

- **2026-12-17** — R28 and decision P2 are replaced by `docs/specs/empties-to-supplier.md`, approved by the owner
  the same day: a purchase now writes the empties handed to the supplier, once per returnable type, and each count
  above 0 takes them out of the stock of empties (BR-32). Their text is kept as it was, with a note saying so.

- **2026-12-19** — R5 and the end of R39 changed: "Cambiar usuario" asks before it discards a purchase that has a
  line (BR-115; D47.1 in `docs/plan/status.md`). Decided by the owner the same day.

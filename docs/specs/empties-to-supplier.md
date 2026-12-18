# Spec: the empties handed to the supplier, on the purchase

- **Status:** approved by Richard Rondán on 2026-12-17
- **Rules:** BR-30, BR-31, BR-32, BR-33, BR-01, BR-06, BR-23, BR-60, BR-61, BR-110, BR-115, BR-119; INV-08, INV-18,
  INV-21; flow F5 (`docs/product/03-operational-flows.md`); item 10 of "Rules not yet decided"
  (`docs/domain/02-business-rules.md`); ADR-0022, ADR-0024, ADR-0038, ADR-0039
- **Read first:** `CLAUDE.md`, `REVIEW.md`, `docs/specs/merchandise-intake.md` (the purchase this changes),
  `docs/specs/suppliers.md` (what the purchase screen holds since), F3 and F5 in
  `docs/product/03-operational-flows.md`, §2 `packaging_returnables` and §7 `stock_movements` in
  `docs/domain/01-data-model.md`, `lib/features/purchases/presentation/pages/purchase_page.dart` (the screen this
  changes), `lib/features/sales/presentation/widgets/organisms/exchange_dialog.dart` (the closest screen),
  `_readDeposits` in `lib/features/sales/data/datasources/sales_local_data_source.dart` (how the sale reads the links)

## Problem

The beer distributor brings five crates of Pilsen and takes back five crates of empties: sixty bottles and five
plastic crates. The purchase records the five crates of beer, and nothing else. The empties left the store, and the
stock of "Botella 650ml retornable" and "Jaba plástica x12" still counts them. Every customer exchange adds empties
(BR-32), and nothing ever takes them out, so the stock of empties only grows and stops meaning anything.

This is step 4 of Phase 4 (`docs/plan/status.md`, "Phase 4, in steps"), and it closes item 10 of "Rules not yet
decided": "Does a purchase move the empties handed to the supplier?", placed on the purchase on 2026-12-17.

No design draws this section. The repository has no mockups of the purchase screen: the images in
`docs/manual/images/` are screenshots of what was built. What this spec does not decide follows the purchase page and
the sale's exchange dialog (*P1*).

What it builds on:

- `packaging_returnables` says which returnables a packaging implies and how many: "Jaba x12" implies 12 "Botella
  650ml retornable" and 1 "Jaba plástica x12" (BR-31). The sale already reads it for the exchange (F3,
  `PackagingDeposit`, `CartLine.carriedFor`).
- `stock_movements` accepts a movement of type `purchase` referenced to the purchase since v1, with a signed
  quantity. **No migration.**
- `InventoryLocalDataSource.recordMovement` (`lib/core/datasources/inventory_local_data_source.dart`) writes the
  movement, the cached stock and the outbox row, and joins the caller's transaction.
- `PurchasesLocalDataSource.recordPurchase` writes the purchase, its lines, their movements and the average cost in
  one transaction (ADR-0024), and returns what changed for the summary (`RecordedPurchase`).
- The sale's exchange dialog (`exchange_dialog.dart`): one count per returnable type, "Trae todos" and "No trae
  ninguno", and a count limited to what the line carries.

## Requirements

| # | Requirement | Rule | Checked by |
|---|---|---|---|
| R1 | When at least one line of the purchase **counts** (R2) and uses a packaging with returnables, the purchase shows a section **"Envases entregados al proveedor"** between the lines and the total bar. It lists **one row per returnable type**, summed over every line that counts: "Jaba x12" × 5 of Pilsen and "Jaba x12" × 3 of Cusqueña give one row "Botella 650ml retornable", "Llegaron: 96", and one row "Jaba plástica x12", "Llegaron: 8". Rows follow the order of the returnable's first line, and within a line the order of `packaging_returnables`, by creation, and by the returnable's name for links created at the same instant (*added 2026-12-17 after the QA: one save links both returnables of a jaba at once, and the order then fell to their ids, which changed between seeds*); the order is worked out again whenever a line changes or is removed. With no such line the section is not shown. | BR-31, BR-33, *P2* | unit test (the sums, the order), widget test |
| R2 | A line counts for "Llegaron" with its packaging chosen and its packs typed (1 to 999,999). A line with no packaging, or with packs empty or refused, adds nothing; a row whose lines add nothing is not shown, and **its count is forgotten**: when it shows again it starts over, following "Llegaron" (R3). | BR-01, *P2* | unit test |
| R3 | Each row has a field **"Entregados"**: digits only, from 0 to what "Llegaron" says. It **starts at "Llegaron" and follows it** while she has not typed in it; once she types, it keeps her number, and a field she empties counts as typed, at 0. It takes at most 12 digits, a guard against a held key: "Llegaron" can pass the 999,999 of `TextLimits.wholeNumber` (999,999 packs × 12), so the field takes a guard of its own, added to `TextLimits`. While the purchase records (`recording`), the fields and the two buttons of R5 are disabled, as the supplier picker is. | BR-33, BR-119, *P3* | unit test, widget test |
| R4 | A count over "Llegaron" — typed, or left over when she lowers a line's packs or removes a line — is refused under its field with the text of "Text on screen", and **"Registrar compra" does nothing until it is fixed**, as any other refused field of the purchase: it shows from the first "Registrar compra" on, and from then on as she types (`showErrors`, ADR-0039). An empty count is 0. | BR-33, *P4* | widget test |
| R5 | Two buttons on the section's title row. **"Entregué todos"** puts every row back to following "Llegaron", as if she had never typed (R3). **"No entregué ninguno"** sets every row to 0, and counts as typed. | *P3* | widget test |
| R6 | A count that would leave the returnable's stock below 0 **warns and is allowed**, under its field, with the text of "Text on screen", as she types (it is a warning, not a refusal). The stock is the returnable's stock on hand, read as the purchase reads a product's (`PurchasableProduct.currentStock`, kept live), plus what the lines of this same purchase bring of it, if any. It warns only when the count is **above 0** and above that stock, not equal to it: a count of 0 never warns, even with the stock already below 0, as the stock exit (`stock_exit_dialog.dart`). It warns for an inactive returnable too. | BR-23, *P6*, *P11* | widget test |
| R7 | Recording a purchase writes, **for each row with a count above 0**, one `stock_movements` row: the returnable's product, type `purchase`, `base_quantity` = − the count, `reference_type` `purchase` and `reference_id` the purchase, `base_unit_cost` NULL, `packaging_id` and `packaging_quantity` NULL. In the same transaction as the purchase (ADR-0024), **after the lines and their average costs**, through `InventoryLocalDataSource.recordMovement`, so the cached stock and the outbox follow (INV-18). A row at 0 writes nothing. | BR-32, BR-60, INV-18, INV-21, *P5* | test against a real database |
| R8 | **The empties do not touch any average cost**: neither the contents' (BR-61 sums the lines only) nor the returnable's, even when the returnable is also bought on a line of the same purchase. The purchase's total and its lines are what they are without this section. | BR-61, *P5* | test against a real database |
| R9 | **What the transaction receives.** `recordPurchase`, its use case and its repository take one more parameter: the rows the screen showed, each with the returnable's product id, the "Llegaron" it showed (`carried`) and the count, **including the rows at 0**. A new `@freezed` entity of the purchases domain holds one row (its name: see "Notes"). The use case refuses, as a validation error, a count below 0 or above its `carried`, and the same returnable twice. The transaction works out again, from the lines and the links as they are now, which returnables the lines imply and how many: if that is not exactly the rows it received, with the same `carried` (a link added, removed or changed meanwhile, in another window or by a sync), the purchase is refused with the text of "Text on screen", nothing is written, and the screen keeps the purchase as it was. A purchase whose lines imply no returnable takes an empty list. | BR-06, INV-08 | unit test (the use case), test against a real database |
| R10 | A returnable whose product is **inactive** still moves: the empties left the store whatever the catalog shows. A link to a **deleted** product, or a deleted link, implies nothing, on the screen and in the transaction, as in the sale. | BR-32, INV-08, *P7* | test against a real database |
| R11 | After recording, the summary lists the empties handed over, per returnable, under "Envases entregados": "{name}: {before} → {after} vacíos", read from what was written, as the products are. `RecordedPurchase` gains a `required` list of them (product id, name, stock before and after), in the order of R1; the rows at 0 are not in it. `before` is the stock after the lines of this purchase, so a returnable also bought on a line shows the lines' change in the products' block and the empties' change here, one after the other. With no count above 0 there is no such block. | F5, R26 of `merchandise-intake.md` | widget test, test against a real database |
| R12 | "Descartar compra", "Nueva compra" and "Cambiar usuario" forget the counts with the rest of the purchase. Leaving for another tab and coming back keeps them, as the lines are kept. | BR-115, ADR-0013 | widget test |
| R13 | The assistant authorized for the purchase (BR-115) types the counts too: they are part of the purchase she was authorized for. | BR-115, *P8* | widget test |
| R14 | Keyboard: Enter on a line's cost still goes back to the search field (F5). Tab from the last line's cost reaches that line's "Quitar", then the section's first "Entregados", then the next, then "Descartar compra" and "Registrar compra": "Quitar" and "Descartar compra" stay in the Tab order, as today. Only the two buttons of R5 are out of it, as the exchange dialog's are (`ExcludeFocus`); typing the number does what they do. Enter in an "Entregados" goes to the next one, and from the last to the search field. Focusing a count selects it, so the number she types replaces it, as in the sale's exchange. | ADR-0039, F5, *P10* | widget test |
| R15 | At 1366×768, with eight lines and two returnable rows, the section is read whole and the total bar stays visible. The section is **at most three rows tall**, and past that it scrolls inside itself; the lines take the rest and scroll, as today. | ADR-0038 | widget test (at 1366×768, with two rows and with four) |

### Text on screen

| Where | Text |
|---|---|
| Section title | Envases entregados al proveedor |
| Under the title | Lo que llegó trae estos envases. Escribe cuántos vacíos le entregaste. |
| Button | Entregué todos |
| Button | No entregué ninguno |
| Row, beside the name | Llegaron: {count} |
| Row, field label | Entregados |
| Count over "Llegaron" | No puedes entregar más de {count}. |
| Count over the stock (R6) | Hay {stock} en la tienda. Quedará en {after}. |
| Refused by the transaction (R9) | Los envases de la compra cambiaron en el catálogo. Revisa la compra y vuelve a registrarla. |
| Summary, block title | Envases entregados |
| Summary, one row | {name}: {before} → {after} vacíos |

## Decisions

P2 to P9 were decided by the project owner on 2026-12-17, each as recommended, and so was the name
`HandedReturnable` (see "Notes"). P10 to P12 were decided the same day, each as recommended, when the first build
stopped on them.

| # | Question | Decided | Why |
|---|---|---|---|
| P1 | What about a screen detail this spec does not decide (focus, a loading or error state, a heading, a label, a refresh, going back)? | It follows what a design draws; with no design, the closest screen of the app that has it, the sale's exchange dialog here. With none, the builder chooses. Every screen choice this spec does not decide is listed as an assumption, which the owner checks in the build report. Unless it changes what a user can do, the data or a business rule: that is a question for the owner. | The owner answers what changes what a user can do, the data or a business rule, not every detail |
| P2 | Where does she write the empties: per line, as the sale does, or once for the whole purchase? | **once, per returnable type, summed over the lines**, in a section of the purchase. | She hands the distributor a stack of crates, not crates per brand. The sale counts per line because each customer's line is charged apart; the purchase charges nothing for them. |
| P3 | What does "Entregados" start at? | **what "Llegaron" says**, following the lines until she types; with "No entregué ninguno" to set 0. | The distributor takes the empties when it brings full crates: handing them all is the usual case. Starting at 0 would leave the stock of empties high every time she forgets. |
| P4 | Can she hand more empties than the lines carry? | **no**: from 0 to "Llegaron", as the sale's exchange (BR-33). | Handing extra empties for money is the supplier refunding deposits, which moves cash and is out of scope. |
| P5 | How is an empty that leaves recorded? | A `stock_movements` row of type `purchase` with a **negative** quantity, referenced to the purchase, with no cost, and no average cost recomputed. | The schema has no other type for it, and it mirrors the sale: the empties that come in during a sale are type `sale` with a positive quantity, referenced to the sale (BR-32, 2026-12-10). No migration. |
| P6 | Handing more empties than the stock says there are? | **warns and is allowed**, as a sale is (BR-23). | The empties did leave; a negative stock says that some came in unrecorded. Blocking would stop the purchase. |
| P7 | The empties of an inactive returnable? | **they move all the same.** | The stock counts what is in the store, and they left. |
| P8 | Does the authorized assistant write the counts? | **yes**, as she writes the rest of the purchase (BR-115). | They are part of the purchase the administrator authorized. |
| P9 | The deposits the supplier charges for empties not handed: does the purchase record them? | **no, not in this step.** The purchase records the contents; she types the cost per pack without the deposit, and pays the deposit as she pays the rest. It becomes an item of "Rules not yet decided". | There is no column for it (a migration), and a deposit is not merchandise cost: mixed into the cost per pack it would raise the average cost (BR-61). |
| P10 | R14 sends Tab from the last cost to the counts and then to "Registrar compra", but each line's "Quitar" and "Descartar compra" sit on that path and take the keyboard. Do they leave the Tab order? | **no: they stay in it**; only the two buttons of R5 leave it. | Taking them out would stop a line from being removed, and the purchase from being discarded, by keyboard, which she can do today. |
| P11 | With the returnable's stock already below 0, does a count of 0 warn? | **no: only a count above 0 warns**, as the stock exit does. | A count of 0 takes nothing out; a warning on it would show on every purchase while that stock stays negative. |
| P12 | The manual's `compra-completa.png` is taken again, but the build does not start the app. Who takes it? | **after the build, in the app**, with the demo data at 1366×768, as the other three, before the pull request. The build writes the text. | A rendered test image would not match the other screenshots' fonts and size. |

## Out of scope

- **The supplier refunding deposits for empties handed without a purchase**, or for more than the lines carry (*P4*):
  it moves cash and needs a rule of its own. It becomes an item of "Rules not yet decided".
- **The deposits charged for empties not handed** (*P9*).
- **Buying empties as merchandise** (new crates): a returnable bought on a line comes in as any product, and implies
  nothing.
- A list or a void of the empties handed: a purchase has no void yet (item 9 of "Rules not yet decided").

## Done when

1. Every requirement is met, and each one has a test that fails without it, or a QA case.
2. The project's checks pass: those of `REVIEW.md`.
3. The existing test `a crate carrying returnables brings in its contents only`
   (`test/features/purchases/data/datasources/purchases_local_data_source_test.dart`) passes the crate's rows at 0,
   as R9 asks, and still expects the empties' stock unchanged; a new test records the same crate with counts.
4. These documents say what changed:
   - `docs/domain/02-business-rules.md`: BR-32 gains the purchase's side (the empties handed to the supplier go out of
     the stock of empties, with what *P3*, *P4*, *P6* and *P7* decided), and its paragraph "What returnable stock
     counts" gains the purchase's `−n`. Item 10 of "Rules not yet decided" is struck through and marked decided, with
     the date and the reason, as items 1, 2, 4 and 6 are; never deleted. Items 12 and 13 are added: the deposits
     charged for empties not handed (*P9*), and the supplier refunding deposits (*P4*).
   - `docs/domain/01-data-model.md`, `stock_movements`: a `purchase` movement may be negative, for the empties handed
     over, with no `base_unit_cost` and no average cost recomputed (*P5*).
   - `docs/product/02-glossary.md`: the entry for the empties handed to the supplier (see "Notes").
   - `docs/product/03-operational-flows.md`, F5: a step for the empties, and the summary's block.
   - `docs/specs/merchandise-intake.md`: R28 and *P2* say that this spec replaces them, with a line in "Changes".
   - `docs/manual/01-ingreso-de-mercaderia.md`: how to write the empties handed, in "Registrar una compra", and what
     the summary shows. It already has four screenshots, the most a page takes: `compra-completa.png` is taken again
     with the section, and no image is added. The build writes the text only; the screenshot is taken after it, in
     the app with the demo data at 1366×768, as the other three, before the pull request (*P12*).
   - `docs/qa/merchandise-intake.md` or a new `docs/qa/empties-to-supplier.md`: the cases of this step.
   - `docs/plan/status.md`: step 4 written, with its decisions in "Decisions made"; "Next concrete step" rewritten,
     since it still says step 3 is not merged; and a note for the reports of Phase 5 that a `purchase` movement can
     now be negative, with no cost, so the purchases total never sums movements.
   - The class comments this makes false: `InventoryLocalDataSource` (its callers), `StockMovementsTable`
     (`baseQuantity` of a purchase), `RecordedPurchase` and `recordPurchase`.

## Notes for whoever builds it

- **The purchase does not read `packaging_returnables` today.** `PurchasablePackaging` has no returnables, and the
  purchases feature cannot import the sale's `PackagingDeposit` (features never import each other). The purchases
  datasource reads the links and the returnables' names and stock itself, kept live like the catalog it already
  watches (`watchTables` with `packagingReturnablesTable` added).
- **It does not read them as the sale does.** The sale's `_readDeposits` drops inactive returnables and those with no
  active packaging of factor 1, because it charges a deposit. The purchase charges nothing: it keeps inactive ones
  (R10, *P7*) and needs no packaging of the returnable. Both drop deleted links and deleted products.
- **The name of the new entity is not in the glossary.** "Exchange" (*canje*) is the customer's, and the glossary is
  the naming authority. The proposed entry is **Returnables handed to the supplier** — *"envases entregados al
  proveedor"* → `HandedReturnable` (one row of R9) and `RecordedPurchase.handedReturnables` (R11). The owner
  confirmed it with the spec, on 2026-12-17.
- **A returnable is linked from a packaging of type `sale` or `both`** (§2 of the data model). A purchase line takes a
  packaging of type `purchase` or `both`, so only `both` packagings carry empties here. **"Jaba x12" in the demo data
  is `sale`**, so it cannot be bought until it is set to "Compra y venta"; the QA of merchandise intake does that as its
  first step (`docs/qa/merchandise-intake.md`), and the cases of this step do the same. "Unidad" of both beers is
  `both` and implies one bottle.
- **The average cost runs over the lines only** (`bought` in `recordPurchase`), and each product's stock is read once,
  before the first write. Do not add the empties' movements to it: their quantity is negative and would compute a
  cost for the returnable. Write them after the lines (R7); the summary's `before` of an empty is then the stock the
  lines left (R11).
- **"Llegaron" is a sum of `packs × quantity` over the lines**, and two lines of the same product and packaging cannot
  exist (F5 takes her to the existing line). Two products sharing a returnable is the normal case (Pilsen and
  Cusqueña share the bottle and the crate).
- **INV-21 holds**: `reference_type` `purchase` is in the list.
- The sale's `exchange_dialog.dart` is the pattern for the counts: digits only, select on focus, the buttons out of the
  Tab order. It differs on purpose in three things: a count above "Llegaron" is refused rather than clamped, because
  the lines can shrink under it; there are no steppers; and the buttons sit on the section's title row, not on each
  line.
- **Phase 5 reports**: nothing reads the `purchase` movements today. A report that sums them for the purchases would
  now subtract the empties and find NULL costs; the purchases total is `purchases.total`.
- The demo data has two returnable products, "Botella 650ml retornable" and "Jaba plástica x12", linked from "Jaba
  x12" of Pilsen 650ml and of Cusqueña 620ml (`demo_seed.dart`).

## Changes

- **2026-12-17** — The first build stopped on two questions and an assumption the spec left open. R14 keeps "Quitar"
  and "Descartar compra" in the Tab order (*P10*); R6 warns only for a count above 0 (*P11*); "Done when" says the
  manual's screenshot is taken after the build, in the app (*P12*).

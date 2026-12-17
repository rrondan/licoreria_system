# Spec: stock exits — shrinkage, own use and external withdrawal

- **Status:** approved by Richard Rondán on 2026-12-17
- **Rules:** BR-62, BR-63, BR-01, BR-20, BR-23, BR-60, BR-61, BR-64, BR-65, BR-71, BR-74, BR-76, BR-104, BR-110,
  BR-113, BR-119, BR-120, BR-127; INV-16, INV-18, INV-19, a new INV-26; flow F8
  (`docs/product/03-operational-flows.md`); ADR-0022, ADR-0024, ADR-0029, ADR-0036, ADR-0038, ADR-0039
- **Read first:** `CLAUDE.md`, `REVIEW.md`, F8 in `docs/product/03-operational-flows.md`, `docs/qa/stocktake.md`
  (the closest feature), `stock_movements` in `docs/domain/01-data-model.md`

## Problem

Merchandise leaves the store without a sale: a bottle breaks, a product expires, the family takes a soda, a
neighbour carries a case away. Today the only way to bring the stock down is a count (BR-65), which records an
`adjustment` with the reason "stocktake". The stock ends up right and the cause is lost: nobody can tell a broken
bottle from one that was drunk or one that is missing. When the goods handed out were paid in cash, that cash has no
way into the drawer's figures except a "Ingreso" that does not say what it was for.

This is step 3 of Phase 4 (`docs/plan/status.md`, "Phase 4, in steps"). It also brings `docs/plan/status.md` up to
date after step 2 was merged (PR #38, `32441c4`), and records what that pull request's audit left.

What it builds on:

- `stock_movements.type` accepts `shrinkage`, `own_use` and `external_withdrawal` since v1, each with a reason
  (INV-19). `cash_movements.type` accepts `external_withdrawal`, with a reason too (INV-16). **No migration.**
  Nothing writes any of them today.
- `InventoryLocalDataSource.recordMovement` (`lib/core/datasources/inventory_local_data_source.dart`) writes a
  movement, the cached stock and the outbox row in one transaction, and joins the caller's.
- `CashSessionLocalDataSource` (`lib/core/datasources/cash_session_local_data_source.dart`) writes cash movements,
  and answers which session is open and whether it is from an earlier day.
- The stocktake: "Contar" in the catalog's detail pane (`catalog_detail_pane.dart`), its dialog
  (`stocktake_dialog.dart`), `RecordStocktakeUseCase` and `CatalogLocalDataSource.recordStocktake`.
- Caja already labels an `external_withdrawal` in its list ("Salida externa", `cash_movement_row.dart`).

## Requirements

| # | Requirement | Rule | Checked by |
|---|---|---|---|
| R1 | The catalog's detail pane offers **"Registrar salida"** for an active product, a returnable included, to the administrator only. An inactive product does not show it, as it does not show "Contar". The assistant sees none of the pane's buttons, as today. | BR-62, BR-110, BR-113, *P2*, *P3*, *P10* | widget test |
| R2 | The pane's buttons are in two rows: "Contar" and "Registrar salida" above, "Editar" (filled, wide) and "Desactivar" below. With an inactive product only the lower row shows, with "Editar" and "Reactivar". At 1366×768 the four are read whole, each on one line. | ADR-0038 | widget test (at 1366×768) |
| R3 | "Registrar salida" opens a dialog titled "Registrar salida" that says "{name} · Stock actual: {count} unidades", and asks, in this order, for: the type, "Unidades que salen", "Motivo", and, only for "Salida externa", "Cobrado en efectivo (S/, opcional)". The keyboard starts on the type and Tab follows that order. "Guardar" saves, and so does Enter from any field but the type; "Cancelar" and Escape close and write nothing. | F8, BR-62, BR-63 | widget test |
| R4 | The type is a dropdown, as the packaging's type is (`packaging_dialog.dart`), with three options: **"Merma"**, **"Autoconsumo"** and **"Salida externa"**. None is chosen when the dialog opens. Enter on it opens the list or takes the highlighted option, and never saves. Under it, one line says what the chosen one means (see "Text on screen"); with none chosen there is no line. There is no "Ajuste": the count is the adjustment (BR-65). | BR-63, *P4* | widget test |
| R5 | "Unidades que salen" is a whole number of base units, from 1 to 99,999, typed with digits only. Packs are not offered. | BR-01, *P10* | unit test, widget test |
| R6 | While the units typed are valid, the dialog says "Stock después: {count} unidades". When more leaves than there is, it says instead "Sale más de lo que hay: el stock quedará en {count}.", in `AppColors.warning`, and still saves. The figure shown is from the stock when the dialog opened; what is written is taken inside the transaction. | BR-23, *P6* | widget test |
| R7 | "Motivo" is required and stored trimmed; the field takes up to `TextLimits.reason` (200), a limit of the field alone (BR-119). A blank one is refused in the form, in the use case and inside the transaction, because INV-19's `CHECK` refuses only NULL. | BR-62, BR-119, INV-19 | unit test, test against a real database |
| R8 | "Cobrado en efectivo" left empty means that nothing was paid. Typed, it is read as BR-120 reads any amount and must be more than zero. Changing the type away from "Salida externa" hides the field and empties it: it is neither checked nor recorded, and choosing "Salida externa" again shows it empty. | BR-63, BR-120, *P5* | widget test, unit test |
| R9 | Errors show per field, on save and then live (ADR-0039): no type, units, reason and amount. The first one with an error takes the keyboard. | ADR-0039 | widget test |
| R10 | Saving writes one `stock_movements` row with the chosen type, `base_quantity` = −units, the reason, and `base_unit_cost` = the product's `average_cost` read inside the transaction; `packaging_id`, `packaging_quantity`, `reference_type` and `reference_id` are all NULL. It updates `products.current_stock` by the same amount and writes the movement's outbox row, all in one transaction. | BR-60, INV-18, ADR-0024, ADR-0029, *P9* | test against a real database |
| R11 | `products.average_cost` does not change with any of the three, also when the stock ends at zero or below. | BR-61 | test against a real database |
| R12 | A "Salida externa" with an amount also writes, in the same transaction, one `cash_movements` row of type `external_withdrawal` in the open session: the amount positive, the same reason, the same `occurred_at` as the stock movement, the user signed in, and its outbox row. If either write fails, nothing is written. | BR-63, BR-71, INV-16, ADR-0024, *P5* | test against a real database |
| R13 | An amount needs the open cash session of today's business day. With no session, or with one from an earlier business day, the whole exit is refused and nothing is written: the dialog says so above the buttons and keeps what she typed. That refusal goes when she edits the amount or changes the type. With the amount left empty, all three types save with no session open. | BR-20, BR-76, *P5* | test against a real database, widget test |
| R14 | The use case is for the administrator only, through `Permission.editCatalog`, as the count. The assistant, or nobody signed in, gets `AppStrings.needsAdministrator`. | BR-110, *P2* | unit test |
| R15 | Inside the transaction, a product that is deleted or not in the table is refused with "No se encontró el producto.", and an inactive one with "No se puede registrar una salida de un producto inactivo.". Nothing is written. | BR-65, *P10* | test against a real database |
| R16 | Saved, the dialog closes and the catalog says "Salida registrada. Stock de {name}: {count} unidades.", with the stock the transaction left, which is what the use case answers. With an amount, it adds "Entraron {amount} a la caja.". The notice goes when that stock stops being true, as the count's does. The table, the pane and "Por reponer" follow the new stock with no reload. While it saves, the buttons are disabled and the dialog does not close. | ADR-0022, BR-64 | bloc test, widget test |
| R17 | Another operation of the catalog that ends while an exit is being saved, such as a barcode lookup or an activation that fails, neither closes the dialog as if it had saved nor drops a refusal. The count, which has that gap today, gets the same. | ADR-0039, *P12* | bloc test |
| R18 | Caja's summary shows "Salidas externas" with their total, between "Ingresos" and "Retiros", only when there is one, and no longer counts them under "Otros movimientos". The close dialog, which draws the same summary, does too. The movement's row stays "Salida externa" with its reason and who recorded it. | BR-71, BR-112 | widget test |
| R19 | The printed closing summary has a line "Salidas externas" between "Ingresos" and "Retiros", with its total and under it each one with its reason, as those two print theirs. Unlike them, it prints only when there is one. "Otros movimientos" no longer counts them, and the page still adds up to "ESPERADO". | BR-74 | unit test, test against a real database |
| R20 | The first count of a product stays `opening_stock` when exits were recorded before it, and brings the stock to the units counted. | BR-65 | test against a real database |
| R21 | What a user sees of the rest does not change: "Contar", its dialog and what it records (R17 apart); "Retiro" and "Ingreso" in Caja; the expected cash and the printed close when there is no external withdrawal. Existing movements are not rewritten. | BR-65, BR-73 | the existing tests, changed only where a constructor or `ClosingSummary` gains a field |
| R22 | Supplier uniqueness is INV-26: the two tests that refuse a name and a RUC already used (`suppliers_local_data_source_test.dart`) name it, beside BR-127. Nothing in the suppliers' code changes. | INV-26, BR-127, *P13* | the two tests, renamed |

### Text on screen

| Where | Text |
|---|---|
| Pane's button | Registrar salida |
| Dialog title | Registrar salida |
| Dialog, under the title | {name} · Stock actual: {count} unidades |
| Type, label | Tipo de salida |
| Types | Merma · Autoconsumo · Salida externa |
| Merma, its line | Se rompió, venció o lo robaron. |
| Autoconsumo, its line | Lo consumiste tú o tu familia. No entra dinero. |
| Salida externa, its line | Se lo llevó otra persona, fuera del mostrador. |
| Units, label | Unidades que salen |
| Units, stock after | Stock después: {count} unidades |
| Units, more than there is | Sale más de lo que hay: el stock quedará en {count}. |
| Reason, label | Motivo |
| Reason, hint for Merma, or with no type chosen | Por ejemplo: se rompió al acomodar |
| Reason, hint for Autoconsumo | Por ejemplo: almuerzo familiar |
| Reason, hint for Salida externa | Por ejemplo: para la fiesta del vecino |
| Amount, label | Cobrado en efectivo (S/, opcional) |
| Buttons | Guardar · Cancelar |
| Saved | Salida registrada. Stock de {name}: {count} unidades. |
| Saved, added when there was a payment | Entraron {amount} a la caja. |
| No type | Elige el tipo de salida. |
| Units empty or out of range | Escribe cuántas unidades salen, de 1 a 99,999. |
| Reason empty | Escribe el motivo de la salida. |
| Amount not readable | Escribe un monto válido, por ejemplo 12.50 o 1,526.50. |
| Amount of zero | Escribe cuánto te pagaron, o deja el monto vacío. |
| Refused: no session | No hay una caja abierta para anotar el cobro. Ábrela, o deja el monto vacío. |
| Refused: session of an earlier day | La caja abierta es de un día anterior. Ciérrala primero, o deja el monto vacío. |
| Refused: inactive product | No se puede registrar una salida de un producto inactivo. |
| Refused: product not there | No se encontró el producto. |
| Assistant or nobody, use case | Esta acción necesita al administrador. Pídele que ingrese con su PIN. |
| Caja and the close dialog, summary | Salidas externas |
| Printed closing summary | Salidas externas |

## Decisions

| # | Question | Decided | Why |
|---|---|---|---|
| P1 | What about a screen detail this spec does not decide (focus, a loading or error state, a heading, a label, a refresh, going back)? | It follows what a design draws; with no design, the closest screen of the app that has it. With none, the builder chooses. Every screen choice this spec does not decide is listed as an assumption, which the owner checks in the build report. Unless it changes what a user can do, the data or a business rule: that is a question for the owner. | The owner answers what changes what a user can do, the data or a business rule, not every detail |
| P2 | Who records an exit? | **The administrator only**, as the count. | An exit can hide a shortfall, the reason BR-62 gives. `stock_movements` has no user, so letting the assistant record one would need a migration to say who did it. |
| P3 | Where? | **From the product in the catalog, beside "Contar", one product at a time.** Not a screen of its own. | It is where the stock is seen and counted, and F8 already works that way. |
| P4 | Which types? | **The three of F8: shrinkage, own use and external withdrawal.** No manual adjustment. | The count already is the adjustment (BR-65), and it cannot be off by a sign. |
| P5 | The money of an external withdrawal? | **Cash only, optional, and it needs today's open session.** Without a payment, no session is needed. | Only cash enters the drawer (BR-71), and a cash movement belongs to a session. |
| P6 | More units than there are? | **Warned, and allowed.** | As a sale does (BR-23): negative stock says that goods came in unrecorded. |
| P7 | An exit recorded wrong? | **It is not voided yet.** A count corrects the stock, and a withdrawal in Caja the cash if there was any. The wrong exit stays in the records. | Voiding needs a list of exits to void from; it becomes an open item of "Rules not yet decided". |
| P8 | The empties handed to the supplier? | **A step of its own, right after this one, on the purchase.** | It happens when the purchase arrives, not as a loose exit. |
| P9 | Keep the cost of what left? | **Yes: each exit stores the product's average cost of that moment.** | BR-104 reports what left without a sale, and a report never reads today's cost for something past. Not stored now, what the losses cost could never be known later. |
| P10 | Units or packs, and inactive products? | **Units only, and active products only**, as the count. | One way of typing a quantity beside "Contar"; an inactive product is reactivated first. |
| P11 | What are the three together called? | **"Salida de stock", `StockExit`.** | The glossary had no word for the three together, and "retiro" is cash. |
| P12 | The count can also close as saved when another operation of the catalog ends first. Fix it here? | **Yes, with the exit** (R17). | Both dialogs wait for the same state, so one fix covers the two. |
| P13 | What else goes in with this step? | **INV-26, the two texts and the debt that PR #38's audit left** (see "Done when" 3). Decided on 2026-12-17, when that pull request was left as it was. | A change to that pull request would have needed another audit. |

## Out of scope

- **Voiding or editing an exit** (*P7*): a new item of "Rules not yet decided".
- **A list or a report of exits**: BR-104's report is Phase 5. The catalog has no movement history.
- **The empties handed to the supplier** (*P8*).
- **Counting a paid external withdrawal as income** for the NRUS indicator (BR-51): Phase 5 decides it.
- **An external withdrawal paid by Yape, Plin or card**, or on a tab: there is nowhere to record it (BR-71).
- **The seeded movements** of `docs/domain/03-test-data.md` (three shrinkages, four own uses, two external
  withdrawals): they stay deferred with the rest of that set.

## Done when

1. Every requirement is met, and each one has a test that fails without it, or a QA case.
2. The project's checks pass: those of `REVIEW.md`.
3. These documents say what changed:
   - `docs/domain/02-business-rules.md`: BR-62 and BR-63 gain what was decided (who, units, the warning, the cost
     kept, the cash, no void yet); BR-110's list gains recording an exit, and registering or editing a supplier
     (BR-127), which PR #38's audit found missing; BR-74 gains the printed line. "Rules not yet decided": item 10
     says where the empties go, and a new item 11 asks how an exit recorded wrong is undone.
   - `docs/domain/01-data-model.md`: `stock_movements.base_unit_cost` is also present on the three exits, as a
     snapshot of `average_cost`; the count of invariants not expressible as constraints.
   - `docs/domain/04-invariants.md`: **INV-26 — no two suppliers not deleted share a name or a RUC**, checked in
     code inside the save's transaction (BR-127), because the name is compared ignoring case and accents. Its two
     tests exist and gain its name (R22). The summary's counts and "Twelve of twenty-five" follow, also in `CLAUDE.md`.
     Decided by the owner on 2026-12-17.
   - `docs/product/03-operational-flows.md`, F8: the form, step by step, in place of the two lines it has today.
   - `docs/product/02-glossary.md` and `docs/product/lexicon.md`: the term of *P11*.
   - `docs/hardware/escpos-printer.md`, "Closing summary layout": the new line and its rule; "No movement the app
     writes today needs it" still holds for "Otros movimientos".
   - The class comments that this makes false: `InventoryLocalDataSource` ("Two callers"), `StockMovementsTable`
     (`baseUnitCost`), `CatalogDetailPane` (its buttons), `Permission.editCatalog`.
   - `docs/qa/stocktake.md`, C1: the pane's new button and order. `docs/qa/stock-adjustments.md`: the QA cases of
     this step, written by `/rr-dev:qa-feature`.
   - `docs/plan/status.md`:
     - "Phase 4, in steps": step 2 merged (PR #38, `32441c4`); step 3 written; the empties placed as *P8* says.
     - A new debt, D32, with a row for each suggestion of PR #38's audit still open: the refusal that stays after
       choosing another supplier (S2), `deletedAt` in the supplier's outbox payload with R15 of its spec (S4), the
       supplier dialog that closes as saved when a read fails (S5), test data that cannot exist (S6).
     - "Next concrete step", with the earlier text kept: PR #38's QA ran on 2026-12-17, before the merge.

## Notes for whoever builds it

- **It lives in the `catalog` slice**, next to the count: the button is on the catalog's pane, and a feature cannot
  import another. `CatalogLocalDataSource` gains `CashSessionLocalDataSource`. Give the latter a
  `recordExternalWithdrawal`, as it has `recordSale`, so the catalog never names the cash feature's types.
- **The command**: the use case takes the product, the type, the units, the reason and the amount in céntimos or
  NULL, and answers the product's stock after the exit (R16), not the difference as the count does. The user's id
  comes from `CurrentUser`, in the use case. The stored types are snake_case, so the type needs its own stored
  value, as `CashMovementType` has.
- **The limit of 99,999** is the count's number, `RecordStocktakeUseCase.maxCountedUnits`. Share it or give the exit
  its own constant, but the form and the use case read the same one.
- **`occurred_at` is read once** and passed to both movements (R12): nothing else ties them, and a later report will
  want to. `stock_movements.reference_type` cannot point to a cash movement (INV-21).
- **`stock_movements` has no user.** With the administrator as the only one who records, this follows the count. Do
  not write the user into the reason.
- **An average cost of 0 means "no cost yet"** (BR-61). Store it as it is, as a sale line does.
- **Enter and the dropdown.** `DialogShortcuts` sits between the field and the app's own shortcuts, so it takes Enter
  before a closed dropdown can open: without a binding of its own on the type, as "Cancelar" has in
  `stocktake_dialog.dart`, Enter there would save.
- **The notice's staleness** is `countedStock` in `CatalogReady`: reuse it for R16 with the stock the transaction
  answers, not with the one the dialog computed.
- **R17's gap**: `_onBarcodeSubmitted` and `_onProductActiveToggled` (`catalog_bloc.dart`) build a new state without
  `isSavingCount`, so a save in progress looks finished, and the dialog closes with no error to show.
- **`CashSummary` computes "Otros movimientos" by subtraction**, and `ClosingSummaryLocalDataSource` by `_listed`:
  each needs its own change for R18 and R19. `ClosingSummary` gains a list, as `cashDeposits`.
- **Tests that a new constructor argument or field touches**: `catalog_local_data_source_test.dart`,
  `pending_review_test.dart`, `stocktake_test.dart`, `test/support/printing_fixtures.dart` and the closing summary's
  tests. None is weakened.
- **"Salida externa" and "Retiro" are not the same**: one hands out goods and may bring cash in, the other takes
  cash out. The glossary keeps them apart.

## Changes


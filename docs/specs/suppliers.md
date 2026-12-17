# Spec: suppliers — register them, and choose one on a purchase

- **Status:** approved by Richard Rondán on 2026-12-16
- **Rules:** BR-110, BR-113, BR-115, BR-119, BR-122, a new BR-127; INV-24; flow F5
  (`docs/product/03-operational-flows.md`); ADR-0013, ADR-0022, ADR-0024, ADR-0029, ADR-0033, ADR-0036,
  ADR-0038, ADR-0039; debt D3 in `docs/plan/status.md`
- **Read first:** `CLAUDE.md`, `REVIEW.md`, `docs/specs/merchandise-intake.md` (the purchase this builds on), F5
  in `docs/product/03-operational-flows.md`, §3 of `docs/domain/01-data-model.md`

## Problem

A purchase does not say who sold it. Every purchase stores `supplier_id` NULL, because nothing creates a
supplier: the seeded two exist only in the demo database. When she wants to know whom she bought a product from,
or the phone of the distributor to order again, the system has nothing to show.

This is step 2 of Phase 4 (`docs/plan/status.md`, "Phase 4, in steps"). It also brings `docs/plan/status.md` up to
date after step 1 was merged (PR #37, `f0443fb`).

What it builds on:

- `suppliers` exists since v1 (`lib/core/database/tables/suppliers_table.dart`): `name`, `ruc` NULL, `phone`
  NULL, `notes` NULL, and the audit trio. **No migration.** No store database holds a row of it; the demo seed
  writes two (`lib/core/database/seeds/demo_seed.dart`, `_seedSuppliers`).
- `purchases.supplier_id` (`purchases_table.dart`) is a nullable FK, written NULL today by
  `PurchasesLocalDataSource.recordPurchase`, and already in the purchase's outbox payload
  (`purchases_outbox_serializer.dart`, `supplierId`).
- `suppliers` is the one table with no rule of its own (D3). This spec gives it BR-127.
- The RUC check of BR-122 lives in `lib/features/store/domain/usecases/store_input_rules.dart`
  (`StoreInputRules.ruc`), where no other feature can reach it.
- The closest screens: the categories sub-screen of the catalog (`category_management_page.dart`), a list under
  its tab with a back arrow, and the customer dialog (`customer_dialog.dart`), a name, a phone and a note.

## Requirements

| # | Requirement | Rule | Checked by |
|---|---|---|---|
| R1 | The purchase being written shows a **"Proveedor"** picker, with "Nuevo proveedor" beside it (R7), in a row of their own between the document row and the search field. Its first option is "Sin proveedor"; then every supplier not deleted, in alphabetical order ignoring case and accents, each as "{name}", or "{name} · RUC {ruc}" when it has one. At 1366×768 the rows above the lines take no more room than one more field row. | BR-127, F5 1, ADR-0038 | widget test (at 1366×768) |
| R2 | Every purchase starts with "Sin proveedor": the first one, the one after "Nueva compra", and after a discard. "Cambiar usuario" leaves the shell, and the page creates a new bloc when she comes back (`app_router.dart`, the `/purchases` route), so that purchase starts with "Sin proveedor" too. A supplier chosen is never carried to the next purchase. | BR-127 | bloc test |
| R3 | Choosing a supplier, or "Sin proveedor", changes nothing else on the purchase: the lines, the document and the total stay. A purchase with a supplier and no lines is still empty: it discards without asking, as today. The picker and "Nuevo proveedor" are disabled while the purchase is being recorded. | BR-127, *P3* | bloc test |
| R4 | On confirm, `purchases.supplier_id` is the chosen supplier's id, or NULL with "Sin proveedor", in the same transaction as the rest of the purchase. The supplier is read **inside the transaction**: one deleted meanwhile (`deleted_at` set, for example by a later sync), or an id that is not in the table at all, refuses the whole purchase with "Ese proveedor ya no está. Elige otro o «Sin proveedor».", writes nothing, and the purchase stays on screen. | BR-127, ADR-0024 | test against a real database |
| R5 | The summary after recording shows "Proveedor: {name}" under its title when a supplier was chosen, and no line when none was. The name is the one read inside the transaction, carried by `RecordedPurchase`, not the one the picker showed. | BR-127 | widget test |
| R6 | The picker follows the table live (ADR-0022): a supplier created or renamed while a purchase is open shows in it without leaving Compras. The repository deduplicates the stream (ADR-0033). A chosen supplier that was renamed stays chosen and shows the new name. A chosen supplier that leaves the list (deleted by a later sync) clears the choice to "Sin proveedor". | ADR-0022, ADR-0033 | bloc test |
| R7 | **The administrator** sees "Nuevo proveedor" beside the picker. It opens the supplier dialog (R10). Its save runs the same save use case as the sub-screen, which returns the saved supplier; the purchase then chooses it, and keeps it chosen even before the supplier stream has emitted it. The dialog shows "Proveedor {name} guardado." as in R10. The authorized assistant does not see the button (BR-113), and chooses among the suppliers there are. | BR-127, BR-113, *P2*, *P3* | bloc test, widget test |
| R8 | **"Proveedores"** is a button at the end of the title row ("Nueva compra") of the purchase being written, for the administrator only. It is not on the authorization panel, the summary, or the loading and failed states. It opens the sub-screen `/purchases/suppliers`, a child route of `/purchases` in the Compras branch, with a back arrow that returns to the purchase. The purchase being written is kept exactly as it was: its lines, document, supplier, and an assistant's authorization. | BR-127, ADR-0013, *P2* | widget test |
| R9 | The sub-screen lists the suppliers not deleted, alphabetically as in R1: per row the name, the RUC or "—", the phone or "—", and "Editar". Above: the count of all suppliers not deleted, not of those filtered ("1 proveedor", "{count} proveedores"); a search "Buscar por nombre", over the name only, that filters as she types, ignoring case and accents; and "Nuevo proveedor". With none: "Todavía no hay proveedores. Registra a quien te vende." With a search that matches none: "Ningún proveedor coincide con «{query}».". If the list cannot be read: "No se pudieron leer los proveedores.". | BR-127 | widget test |
| R10 | The supplier dialog, "Nuevo proveedor" or "Editar proveedor", has "Nombre" (required, `TextLimits.name`, 60), "RUC (opcional)" (hint "11 dígitos"; digits only and at most 11, by its own formatters), "Teléfono (opcional)" (`TextLimits.phone`, 20) and "Nota (opcional)" (`TextLimits.reason`, 200; hint "Por ejemplo: trae los martes"). "Guardar" saves, "Cancelar" closes without saving. R11's checks show per field, on save and then live (ADR-0039). A refusal of the use case (a duplicate, no permission, a persistence error) shows above the buttons, as in the customer dialog, keeping what she typed. Saved, it closes and shows "Proveedor {name} guardado.". | BR-127, BR-119, ADR-0039 | widget test |
| R11 | An empty name is refused with "Escribe el nombre del proveedor.". A RUC typed is checked by BR-122: not eleven digits, "El RUC tiene 11 dígitos."; a wrong check digit, "Ese RUC no es válido. Revisa cada número.". An empty RUC is accepted and stored NULL. The use case checks the same as the form. | BR-122, BR-127 | unit test |
| R12 | A name already used by another supplier not deleted, compared ignoring case, accents and the spaces around it, is refused with "Ya hay un proveedor llamado {name}.". A RUC already used by another supplier not deleted is refused with "Ese RUC ya es de {name}.". `{name}` is the other supplier's name as stored. Editing a supplier without changing its name or RUC is not a duplicate of itself. | BR-127, *P5* | test against a real database |
| R13 | Saving is only for the administrator. A new permission, `Permission.manageSuppliers`, is denied to the assistant, and the use case refuses through `CurrentUser.deny` as the customers' save does: the assistant, or nobody signed in, gets `AppStrings.needsAdministrator`. | BR-110, BR-127, ADR-0036 | unit test |
| R14 | The assistant reaching `/purchases/suppliers` anyway (a stale route) sees that it needs the administrator, not the list. | BR-113 | widget test |
| R15 | Saving writes, in one transaction, the `suppliers` row and its outbox row (ADR-0029): entity `suppliers`, operation `insert` for a new one and `update` for an edit, payload `id`, `name`, `ruc`, `phone`, `notes`, `createdAt`, `updatedAt`. Text is trimmed, an empty optional field is stored NULL; `created_at` and `updated_at` on a new one, `updated_at` on an edit. The duplicate checks of R12 run inside the same transaction. | ADR-0024, ADR-0029, BR-127 | test against a real database |
| R16 | BR-122's check and its two texts move to `core/`, where both the store and suppliers use them. The store's form and use case behave exactly as before; their tests move or change only in their imports. | BR-122 | unit test |
| R17 | The demo seed's "Distribuidora Demo SAC" has the RUC `20000000001`, which passes BR-122, so editing it in a new demo database shows no error. "Proveedor Sin RUC" stays without one. A demo database created before keeps `00000000000` until it is created again. | BR-122, *P4* | test against a real database |
| R18 | Existing data: no migration. Purchases already recorded keep `supplier_id` NULL and nothing rewrites them. | BR-127 | test against a real database |
| R19 | The suppliers cannot be read for the purchase: the picker offers only "Sin proveedor", with "No se pudieron leer los proveedores." beside it, and the purchase can still be recorded without a supplier. The rest of the purchase is not replaced by its failed state. | BR-127 | bloc test |

### Text on screen

| Where | Text |
|---|---|
| Purchase, picker label | Proveedor |
| Purchase, picker, first option | Sin proveedor |
| Purchase, picker, a supplier with RUC | {name} · RUC {ruc} |
| Purchase, beside the picker (administrator) | Nuevo proveedor |
| Compras header (administrator) | Proveedores |
| Summary, under the title | Proveedor: {name} |
| Refused: supplier deleted meanwhile | Ese proveedor ya no está. Elige otro o «Sin proveedor». |
| Sub-screen title | Proveedores |
| Count | 1 proveedor / {count} proveedores |
| Search | Buscar por nombre |
| Button | Nuevo proveedor |
| Row, no RUC or no phone | — |
| Row action | Editar |
| Empty | Todavía no hay proveedores. Registra a quien te vende. |
| No matches | Ningún proveedor coincide con «{query}». |
| Load failed | No se pudieron leer los proveedores. |
| Dialog titles | Nuevo proveedor / Editar proveedor |
| Fields | Nombre · RUC (opcional) · Teléfono (opcional) · Nota (opcional) |
| RUC hint | 11 dígitos |
| Note hint | Por ejemplo: trae los martes |
| Buttons | Guardar · Guardando… · Cancelar |
| Saved | Proveedor {name} guardado. |
| Name empty | Escribe el nombre del proveedor. |
| RUC length | El RUC tiene 11 dígitos. |
| RUC check digit | Ese RUC no es válido. Revisa cada número. |
| Duplicate name | Ya hay un proveedor llamado {name}. |
| Duplicate RUC | Ese RUC ya es de {name}. |
| Assistant or nobody, use case or stale route | Esta acción necesita al administrador. Pídele que ingrese con su PIN. |
| Purchase, beside the picker, suppliers not read | No se pudieron leer los proveedores. |

## Decisions

| # | Question | Decided | Why |
|---|---|---|---|
| P1 | What about a screen detail this spec does not decide (focus, a loading or error state, a heading, a label, a refresh, going back)? | It follows what a design draws; with no design, the closest screen of the app that has it. With none, the builder chooses. Every screen choice this spec does not decide is listed as an assumption, which the owner checks in the build report. Unless it changes what a user can do, the data or a business rule: that is a question for the owner. | The owner answers what changes what a user can do, the data or a business rule, not every detail |
| P2 | Where are suppliers kept? | **Inside Compras**: the picker on the purchase, "Nuevo proveedor" beside it, and a "Proveedores" button in the header that opens the sub-screen `/purchases/suppliers` to list and edit them. Not a seventh tab, not the user menu. | Only a purchase uses them, and the shell bar already holds six tabs at 1366×768 (ADR-0038). |
| P3 | Who registers and edits them, and is the supplier required? | **The administrator only creates and edits. The authorized assistant chooses among the suppliers there are. The supplier is optional: every purchase starts with "Sin proveedor".** | BR-113, as the catalog; being optional, a missing supplier never holds up the assistant's authorized purchase. |
| P4 | Does BR-122 check a supplier's RUC? | **Yes, when one is typed; an empty RUC is accepted.** The demo's `00000000000`, which fails the check digit, becomes `20000000001`, fictional and valid. | A RUC is a RUC (BR-122 does not name the store), and the check digit catches a slip while typing. |
| P5 | Two suppliers with the same name or RUC? | **Both refused**, among suppliers not deleted; the name compared ignoring case, accents and the spaces around it. | Two equal names cannot be told apart in the picker, and one RUC is one taxpayer. |
| P6 | Deleting or deactivating a supplier? | **Not in this step.** A misspelled one is corrected with "Editar". | The table has no `is_active`, and no rule says what a deleted supplier's purchases show. |
| P7 | What else goes in with this step? | **ADR-0013's amendment for the Compras tab and its sub-screen, and `status.md` brought up to date** (see "Done when" 3). | This step adds a route under Compras, so ADR-0013 is touched anyway (suggestion 4 of PR #37's audit); step 1's merge and the timed case waiting for the scanner have to be recorded. |

## Out of scope

- **Deleting or deactivating a supplier** (*P6*). A misspelled one is corrected with "Editar".
- **A supplier's purchases**, or any list of past purchases: there is no purchase history screen yet.
- **The supplier on a cash withdrawal** (BR-73): paying a supplier from the drawer stays a withdrawal with a reason.
- **The empties handed to the supplier**: item 10 of "Rules not yet decided", still to place in Phase 4.
- **Correcting a recorded purchase**, its supplier included: item 9 of "Rules not yet decided".
- **The store's seeded RUC `00000000000`**, which does not pass BR-122 either: it is the store's, not this step's.

## Done when

1. Every requirement is met, and each one has a test that fails without it, or a QA case.
2. The project's checks pass: those of `REVIEW.md`.
3. These documents say what changed:
   - `docs/domain/02-business-rules.md`: **BR-127** — who registers a supplier, its fields and limits, no two with
     the same name or RUC, optional on a purchase and never carried to the next, no deleting yet. BR-119 gains the
     supplier's name, phone and note; BR-122 says it checks a supplier's RUC too.
   - `docs/product/03-operational-flows.md`, F5 step 1: the supplier is chosen from "Proveedor", optional, with
     the earlier text kept as the step already does.
   - `docs/domain/01-data-model.md` §3: `suppliers` points to BR-127.
   - `docs/domain/03-test-data.md`: Distribuidora Demo SAC's RUC is `20000000001`.
   - `docs/product/02-glossary.md`: `Permission` lists `manageSuppliers`. Its "Supplier" entry, and the lexicon's
     rows, need no change.
   - `docs/qa/suppliers.md`: the QA cases of this step, written by `/rr-dev:qa-feature`.
   - The class comment of `lib/core/database/tables/suppliers_table.dart`: it no longer says the table has no rule;
     it points to BR-127.
   - `docs/architecture/adr/0013-...md`: a dated amendment for the sixth tab, Compras (`/purchases`), decided
     2026-12-16, and its sub-screen `/purchases/suppliers`. This takes suggestion 4 of PR #37's audit.
   - `docs/plan/status.md`:
     - "Phase 4, in steps": step 1 merged (PR #37, `f0443fb`); step 2 written on `phase-4/suppliers`.
     - Its timed QA case ("Ten products in packs, timed") waits for the barcode scanner, which arrives
       2026-12-27; until then the exit criterion is not met.
     - D3 moves to "Decisions made", closed by BR-127, with its text kept.
     - A new debt: `AdministratorAuthorization.forTesting` is public in `lib/core/auth/administrator_pin.dart`
       (suggestion 1 of PR #37's audit); it moves to `test/support` with the next change to that file.
     - The count of open debt and of decisions, updated.
     - "Next concrete step", with the earlier text kept.

## Notes for whoever builds it

- **The suppliers live in the `purchases` slice.** Only a purchase uses them, and a feature cannot import another:
  a separate `suppliers` feature would need the purchase to read the table on its own, with two writers of one
  outbox payload. One slice, one writer.
- **The RUC check is the store's today.** Move `StoreInputRules.ruc` and its two texts (`StoreStrings.rucLength`,
  `rucInvalid`) to `core/`, the texts to `AppStrings` as the PIN texts moved in step 1, with no copy left in
  `StoreStrings`. `store_field_validators.dart` and the store's tests use them too: `store_input_rules_test.dart`,
  `store_field_validators_test.dart`, `save_store_usecase_test.dart`. The store's behaviour must not change.
- **`supplierId` is a new required parameter** of `RecordPurchaseParams` (all its fields are `required`), of
  `PurchasesRepository.recordPurchase` and of the datasource; `RecordedPurchase` gains the supplier's name, NULL
  with none. Every existing test, fixture and mock that builds them is updated, and none is weakened.
- **The save use case returns the `Supplier`**, as `SaveCustomerUseCase` returns the `Customer`: the dialog's
  `onSubmit` returns only `SubmitRefusal?`, so the purchase gets the new id from the use case's result, not from
  the dialog.
- **The sub-screen is a child of `/purchases`.** The categories sub-screen goes back with `context.go('/')`; check
  that going back to `/purchases` keeps `PurchasePage`'s `BlocProvider` and so the purchase (R8), and test it.
- **A dropdown whose value is not among its items throws.** R6's cleared choice and R7's chosen-before-emitted
  supplier both meet it.
- **`00000000000` fails BR-122**: (11 − 0 mod 11) mod 10 = 1. `20000000001` passes: 2×5 = 10, (11 − 10) mod 10 = 1.
- **`suppliers` has no `@UseRowClass` entity yet.** Adding one follows ADR-0023: every field `required`, the
  nullable ones too.
- **The purchase's `recordPurchase` gains `supplierId`**, passed down the use case, repository and datasource; the
  outbox payload already carries it.
- **ADR-0038:** the purchase header already holds the document row at 1366×768. R1's row must fit without pushing
  the lines below the fold; its widget test runs at that size.
- **Focus (BR-92's spirit, F5):** opening Compras still puts the keyboard in the search field. The picker is
  reached with Tab; choosing a supplier does not move the keyboard to the search.
- **Duplicates**: compare names the way `SearchText` normalises them (`lib/core/utils/search_text.dart`), not with
  SQL `=`.

## Changes

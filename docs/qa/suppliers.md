# QA cases: suppliers

Rules: BR-127, with BR-110, BR-113, BR-115, BR-119 and BR-122 (`docs/domain/02-business-rules.md`), flow F5
"Merchandise intake", step 1 (`docs/product/03-operational-flows.md`), the sub-screen of Compras in ADR-0013's
amendment of 2026-12-16, and the dialog errors of ADR-0039.
Data: the demo catalog, suppliers and users (`docs/domain/03-test-data.md`), with an empty cash history. The two
demo suppliers are "Distribuidora Demo SAC", RUC 20000000001, and "Proveedor Sin RUC", with no RUC; neither has a
phone. "Gaseosa Kola Real 3L" starts with stock 24 and cost S/ 0.00, and its "Unidad" can be bought.

Each run needs a new, empty data folder, started as the project's
[`verify` skill](../../.claude/skills/verify/SKILL.md) says, with `VROOT` = the `app` folder of the run. A demo
database created before 2026-12-16 keeps the old RUC `00000000000` for Distribuidora Demo SAC, and C4 fails on it.

Users: Dueña Demo, PIN 1234 (administrator); Asistente Demo, PIN 5678 (assistant). Both exist only in the demo
data.

Before the first case the window is already sized so the app draws at 1366×768; do not resize it. Sign in as
Dueña Demo and, when it asks for the opening float, press "Ahora no": **no cash session is opened in this run**.
The cases run in order, and each one starts where the one before left the app. A notice or a "guardado" message
may cover buttons for a few seconds: wait for it to go.

To "scan" a code: in the Compras search field type the code and press Enter. To "switch user": user menu →
"Cambiar usuario", "Descartar" if it asks, then sign in as the user the case names, and press "Ahora no" if it asks for the opening
float. To "add one Kola Real": scan 7751271005017, then type 1 in "Empaques" and 6.00 in "Costo por empaque";
"Unidad (1 u.)" is chosen by itself. To "choose" a supplier: open the "Proveedor" picker and press the option.
"Nuevo proveedor" is both a button and the dialog's title: the button is the one to press. The picker opens by
pressing the supplier it shows; while it is open, that text is on screen twice: press the one in the list.

### C1: The administrator sees "Proveedor", "Nuevo proveedor" and "Proveedores"

Rule: BR-127, BR-113, F5 step 1, ADR-0038

1. Open "Compras". Take a screenshot.
2. Open the "Proveedor" picker. Take a screenshot. Press "Sin proveedor".

Expected:
- Step 1: "Nueva compra" with "Proveedores" at the end of the same row. Under "Documento", a row of its own with
  "Proveedor", the picker showing "Sin proveedor", and "Nuevo proveedor" beside it; then the search field with
  "Escanea una unidad o escribe el nombre". The search field has the keyboard: the cursor blinks in it. "Total",
  "Descartar compra" and "Registrar compra" are on screen with no scrolling, and nothing is cut or drawn over
  another.
- Step 2: three options, in this order: "Sin proveedor", "Distribuidora Demo SAC · RUC 20000000001", "Proveedor Sin
  RUC".

### C2: Choosing a supplier changes nothing else, and it is not carried to the next purchase

Rule: BR-127

1. Choose "Proveedor Sin RUC". Take a screenshot. Press "Descartar compra". Take a screenshot.
2. Press "Factura" and type F001-1 in "Número". Add one Kola Real. Choose "Distribuidora Demo SAC · RUC
   20000000001". Take a screenshot.
3. Choose "Sin proveedor", then "Distribuidora Demo SAC · RUC 20000000001" again. Take a screenshot.
4. Press "Registrar compra". Take a screenshot.
5. Press "Nueva compra". Take a screenshot.

Expected:
- Step 1: with a supplier and no lines, "Registrar compra" is disabled: the purchase is still empty. Discarding it
  asks no question, and the picker shows "Sin proveedor" again.
- Step 2 and step 3: the line "Gaseosa Kola Real 3L", "Factura" with F001-1, and the total S/ 6.00 are as they were
  before choosing, each time.
- Step 4: "Compra registrada · S/ 6.00" with "Proveedor: Distribuidora Demo SAC" under it, and "Gaseosa Kola Real
  3L: 24 → 25 unidades".
- Step 5: an empty purchase with "Sin documento" and "Sin proveedor".

### C3: The supplier dialog refuses what BR-127 and BR-122 refuse, then saves and chooses

Rule: BR-127, BR-122, BR-119, ADR-0039

1. Press "Nuevo proveedor". Take a screenshot.
2. Press "Guardar". Take a screenshot.
3. In "Nombre" type `  distribuidora demo sac`, with the two spaces before it. In "RUC (opcional)" type
   abc2010000000. Take a screenshot. Press "Guardar". Take a screenshot.
4. In "RUC (opcional)" type 201000000081 over the ten digits, without emptying the field first. Take a screenshot.
5. Empty it and type 20100000009. Take a screenshot. Press "Guardar". Take a screenshot.
6. Empty "Nombre" and type Álvarez Distribuciones. Empty "RUC (opcional)" and type 20000000001. Press "Guardar".
   Take a screenshot.
7. Empty "RUC (opcional)" and type 20100000009. In "Teléfono (opcional)" type 984 000 111. In "Nota (opcional)"
   type `  trae los martes`, with the two spaces before it. Press "Guardar". Take a screenshot.
8. Open the "Proveedor" picker. Take a screenshot. Press "Álvarez Distribuciones · RUC 20100000009".
9. Press "Nuevo proveedor". Type 61 times the letter N in "Nombre", 21 times the digit 9 in "Teléfono (opcional)"
   and 201 times the letter T in "Nota (opcional)". Take a screenshot. Press "Cancelar". Take a screenshot.

Expected:
- Step 1: the dialog "Nuevo proveedor" with "Nombre", "RUC (opcional)" with the hint "11 dígitos", "Teléfono
  (opcional)", "Nota (opcional)" with the hint "Por ejemplo: trae los martes", "Cancelar" and "Guardar".
- Step 2: "Escribe el nombre del proveedor." under "Nombre", and no other error. The dialog stays.
- Step 3: the name's error went as soon as the name was typed. The RUC field holds only 2010000000, ten digits.
  After "Guardar": "El RUC tiene 11 dígitos." under it.
- Step 4: the field holds 20100000008, never a twelfth digit, and reads "Ese RUC no es válido. Revisa cada número."
  under it with no press of "Guardar".
- Step 5: the RUC's error went as soon as the RUC was right. After "Guardar": "Ya hay un proveedor llamado
  Distribuidora Demo SAC." above the buttons, and every field keeps what was typed.
- Step 6: "Ese RUC ya es de Distribuidora Demo SAC." above the buttons, and every field keeps what was typed.
- Step 7: the dialog closes, "Proveedor Álvarez Distribuciones guardado." shows, and the picker shows "Álvarez
  Distribuciones · RUC 20100000009" chosen.
- Step 8: four options, in this order: "Sin proveedor", "Álvarez Distribuciones · RUC 20100000009", "Distribuidora
  Demo SAC · RUC 20000000001", "Proveedor Sin RUC". The accent does not put Álvarez last.
- Step 9: the name stops at 60 characters, the phone at 20 and the note at 200, with the counters "60/60", "20/20"
  and "200/200". "Cancelar" closes the dialog, nothing is saved, and "Álvarez Distribuciones · RUC 20100000009" is
  still chosen.

### C4: "Proveedores" lists, searches and edits, and going back keeps the purchase

Rule: BR-127, BR-122, ADR-0013, ADR-0022

1. Press "Boleta". Add one Kola Real. Press "Proveedores". Take a screenshot.
2. In "Buscar por nombre" type ALVAREZ. Take a screenshot.
3. Empty it and type 20000000001. Take a screenshot. Empty it.
4. Press "Editar" on the row of Distribuidora Demo SAC. Take a screenshot. Press "Guardar". Take a screenshot.
5. Press "Editar" on the row of Álvarez Distribuciones. Empty "Nombre" and type Álvarez Distribuciones Sur. Press
   "Guardar".
6. Press "Nuevo proveedor". In "Nombre" type Bodega Mayorista Demo and press "Guardar". Take a screenshot.
7. Press "Nuevo proveedor". In "Nombre" type alvarez distribuciones sur, with no accent, and press "Guardar". Take a
   screenshot. Press "Cancelar".
8. Press "Editar" on the row of Proveedor Sin RUC. In "RUC (opcional)" type 20000000001 and press "Guardar". Take a
   screenshot. Press "Cancelar". Take a screenshot.
9. Press the back arrow. Take a screenshot.
10. Open the "Proveedor" picker. Take a screenshot. Press "Álvarez Distribuciones Sur · RUC 20100000009".
11. Press "Registrar compra". Take a screenshot. Press "Nueva compra".

Expected:
- Step 1: the title "Proveedores" with a back arrow, "3 proveedores", "Nuevo proveedor", and "Buscar por nombre"
  with the keyboard in it. Three rows, in this order, each with "Editar": "Álvarez Distribuciones", 20100000009,
  984 000 111; "Distribuidora Demo SAC", 20000000001, "—"; "Proveedor Sin RUC", "—", "—".
- Step 2: only the row of Álvarez Distribuciones, and the count still says "3 proveedores".
- Step 3: "Ningún proveedor coincide con «20000000001».": the search looks at the name only.
- Step 4: "Editar proveedor" with "Distribuidora Demo SAC" and 20000000001 filled in, and no error under the RUC.
  "Guardar" closes it with "Proveedor Distribuidora Demo SAC guardado.": the supplier is not a duplicate of itself.
- Step 5: the row now reads "Álvarez Distribuciones Sur".
- Step 6: "Proveedor Bodega Mayorista Demo guardado.", "4 proveedores", and its row with "—", "—".
- Step 7: "Ya hay un proveedor llamado Álvarez Distribuciones Sur." above the buttons: the accents and the capitals
  do not make another name.
- Step 8: "Ese RUC ya es de Distribuidora Demo SAC." above the buttons: an edit is checked too. After "Cancelar", the
  row of Proveedor Sin RUC still reads "—", "—", and the count still says "4 proveedores".
- Step 9: the purchase as it was left: the line "Gaseosa Kola Real 3L", "Boleta", the total S/ 6.00, and the picker
  showing "Álvarez Distribuciones Sur · RUC 20100000009", the new name, still chosen.
- Step 10: five options, in this order: "Sin proveedor", "Álvarez Distribuciones Sur · RUC 20100000009", "Bodega
  Mayorista Demo", "Distribuidora Demo SAC · RUC 20000000001", "Proveedor Sin RUC".
- Step 11: "Compra registrada · S/ 6.00" with "Proveedor: Álvarez Distribuciones Sur" under it.

### C5: The assistant chooses a supplier and registers none; "Cambiar usuario" starts again

Rule: BR-127, BR-113, BR-115

1. As Dueña Demo, choose "Proveedor Sin RUC" and add one Kola Real.
2. Switch user to Asistente Demo, open "Compras" and authorize with 1234. Take a screenshot.
3. Choose "Bodega Mayorista Demo". Add one Kola Real. Press "Registrar compra". Take a screenshot.
4. Press "Nueva compra" and authorize with 1234. Take a screenshot. Press "Descartar compra".
5. Switch user to Dueña Demo and open "Compras". Take a screenshot.
6. Add one Kola Real and press "Registrar compra". Take a screenshot. Press "Nueva compra".

Expected:
- Step 2: the purchase with "Autorizada por Dueña Demo". The picker shows "Sin proveedor"; there is no "Nuevo
  proveedor" beside it and no "Proveedores" in the title row.
- Step 3: "Compra registrada · S/ 6.00" with "Proveedor: Bodega Mayorista Demo" under it.
- Step 4: the purchase after the panel starts with "Sin proveedor".
- Step 5: the purchase Dueña Demo left in step 1 is gone: it is empty, with "Sin proveedor".
- Step 6: "Compra registrada · S/ 6.00" with no "Proveedor:" line under it.

### C6: The suppliers and the purchases in the database

Rule: BR-127, BR-119, ADR-0029

1. Write the script of C13 in [`stocktake.md`](stocktake.md) to `query.ps1` in the `evidence` folder and run it
   the same way, keeping each output as a file in `evidence`. It only reads the database.
2. Query A: `SELECT name, ruc, phone, notes, created_at = updated_at FROM suppliers ORDER BY created_at, name`
3. Query B:
   `SELECT p.total, s.name, u.name, a.name FROM purchases p LEFT JOIN suppliers s ON s.id = p.supplier_id JOIN users u ON u.id = p.user_id LEFT JOIN users a ON a.id = p.authorized_by_user_id ORDER BY p.occurred_at`
4. Query C: `SELECT operation, payload FROM sync_outbox WHERE entity = 'suppliers' ORDER BY id`

Expected, when run here, after C5:
- Query A, four rows in this order:
  - `Distribuidora Demo SAC | 20000000001 | NULL | NULL | 0`
  - `Proveedor Sin RUC | NULL | NULL | NULL | 1`
  - `Álvarez Distribuciones Sur | 20100000009 | 984 000 111 | trae los martes | 0`
  - `Bodega Mayorista Demo | NULL | NULL | NULL | 1`

  The note is stored with no spaces around it, and an optional field left empty is NULL, not an empty text.
- Query B, four rows in this order:
  - `600 | Distribuidora Demo SAC | Dueña Demo | NULL`
  - `600 | Álvarez Distribuciones Sur | Dueña Demo | NULL`
  - `600 | Bodega Mayorista Demo | Asistente Demo | Dueña Demo`
  - `600 | NULL | Dueña Demo | NULL`
- Query C, four rows in this order: `insert` naming Álvarez Distribuciones, `update` naming Distribuidora Demo SAC,
  `update` naming Álvarez Distribuciones Sur, and `insert` naming Bodega Mayorista Demo. Each payload has `id`,
  `name`, `ruc`, `phone`, `notes`, `createdAt` and `updatedAt`, and no row was written for a save that was refused
  or cancelled in C3 and C4.

## Not covered

- No supplier at all ("Todavía no hay proveedores. Registra a quien te vende."): the demo data has two, and none
  can be deleted. A widget test covers it.
- The suppliers that cannot be read, on the purchase or on "Proveedores" ("No se pudieron leer los
  proveedores."): the app cannot be made to fail from outside. A bloc test and a widget test cover it.
- A supplier deleted meanwhile, or one not in the table, refusing the purchase with "Ese proveedor ya no está.
  Elige otro o «Sin proveedor».", and the picker going back to "Sin proveedor" when the chosen one leaves the list:
  no screen deletes a supplier; only a later sync could. A test against a real database and a bloc test cover them.
- The assistant reaching `/purchases/suppliers` by a stale route, and the use case refusing the assistant or nobody
  with "Esta acción necesita al administrador. Pídele que ingrese con su PIN.": no screen leads there. A widget
  test and a unit test cover them.
- The picker and "Nuevo proveedor" disabled while a purchase is being recorded: it lasts too little to see. A bloc
  test covers it.
- Purchases recorded before this step keep no supplier: a new data folder has none. A test against a real database
  covers it.
- Other display scaling and a larger Windows text size.

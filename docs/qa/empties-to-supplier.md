# QA cases: the empties handed to the supplier

Rules: BR-32, with BR-23, BR-31, BR-33, BR-06, BR-60, BR-61, BR-115 and BR-119
(`docs/domain/02-business-rules.md`), INV-18 and INV-21 (`docs/domain/04-invariants.md`), flow F5 "Merchandise
intake", steps 2, 4 and 5 (`docs/product/03-operational-flows.md`), the screen size of ADR-0038, and the errors of
ADR-0039.
Data: the demo catalog and users (`docs/domain/03-test-data.md`), with an empty cash history. Every product starts
with cost S/ 0.00. The cases start from these stocks: "Cerveza Pilsen 650ml retornable" 96, "Cerveza Cusqueña 620ml
retornable" 48, "Botella 650ml retornable" 240 and "Jaba plástica x12" 20. In the demo data, "Jaba x12" of each beer
implies 12 "Botella 650ml retornable" and 1 "Jaba plástica x12", and "Unidad" of each beer implies 1 "Botella 650ml
retornable".

Each run needs a new, empty data folder, started as the project's
[`verify` skill](../../.claude/skills/verify/SKILL.md) says, with `VROOT` = the `app` folder of the run.

Users: Dueña Demo, PIN 1234 (administrator); Asistente Demo, PIN 5678 (assistant). Both exist only in the demo
data.

Before the first case the window is already sized so the app draws at 1366×768; do not resize it. Sign in as
Dueña Demo and, when it asks for the opening float, press "Ahora no": **no cash session is opened in this run**.
The cases run in order, and each one starts where the one before left the app. A notice or a "Guardado" message
may cover buttons for a few seconds: wait for it to go.

Keys the driver accepts: `key~enter`, `key~numpad enter`, `key~escape`. The text a command answers with leaves
out what cannot be tapped; use a screenshot to show what is on screen.

To "scan" a code: in the Compras search field type the code and press Enter. A scan of a beer's code chooses its
"Unidad (1 u.)" by itself. To "switch user": user menu → "Cambiar usuario", "Descartar" if it asks, then sign in
as the user the case names, and press "Ahora no" if it asks for the opening float. On a purchase line, "Empaque" is the picker,
"Empaques" the packs and "Costo por empaque" the cost. In "Envases entregados al proveedor", a returnable's
"Entregados" is the field on that returnable's row. To "discard": press "Descartar compra", then "Descartar".

## Setup: the jabas a purchase can take

The demo seed's "Jaba x12" is for selling only. As Dueña Demo, in Catálogo, before C1: on "Jaba x12" of Cerveza
Pilsen 650ml retornable and on "Jaba x12" of Cerveza Cusqueña 620ml retornable, "Editar" the product, edit the pack
and set "Tipo" to "Compra y venta", then "Guardar presentación" and "Guardar".

Expected:
- Both saves say they were saved. No stock and no price changed.

### C1: The section shows only with a complete line that carries empties, and forgets a count it hides

Rule: BR-31, BR-32, BR-01

1. Open "Compras". Scan 7751271005017, type 1 in "Empaques" and 6.00 in "Costo por empaque". Take a screenshot.
2. Scan 7750182001019. Take a screenshot.
3. Type 6 in that line's "Empaques". Take a screenshot.
4. Type 2 in "Botella 650ml retornable"'s "Entregados". Empty the Pilsen line's "Empaques". Take a screenshot.
5. Type 5 in the Pilsen line's "Empaques". Take a screenshot.
6. Discard.

Expected:
- Step 1: the line "Gaseosa Kola Real 3L" and the total S/ 6.00. No "Envases entregados al proveedor": the Kola Real
  carries no returnable.
- Step 2: the line "Cerveza Pilsen 650ml retornable" with "Unidad (1 u.)" and "Empaques" empty. Still no section.
- Step 3: between the lines and "Total", "Envases entregados al proveedor", with "Entregué todos" and "No entregué
  ninguno" on its title row and "Lo que llegó trae estos envases. Escribe cuántos vacíos le entregaste." under it.
  One row: "Botella 650ml retornable", "Llegaron: 6", and "Entregados" with 6. "Total", "Descartar compra" and
  "Registrar compra" are on screen.
- Step 4: the section is gone.
- Step 5: the section is back with "Llegaron: 5" and "Entregados" 5: the 2 typed before was forgotten.
- Step 6: an empty purchase.

### C2: One row per returnable, summed over the lines, following them

Rule: BR-31, BR-32

1. Scan 7750182001019, choose "Jaba x12 (12 u.)" in "Empaque", type 3 and 42.00. Take a screenshot.
2. Scan 7750182003013, choose "Jaba x12 (12 u.)" in "Empaque", type 2 and 51.00. Take a screenshot.
3. Change the Pilsen line's "Empaques" to 4. Take a screenshot.

Expected:
- Step 1: two rows, in this order: "Botella 650ml retornable", "Llegaron: 36", "Entregados" 36; and "Jaba plástica
  x12", "Llegaron: 3", "Entregados" 3.
- Step 2: still two rows, in the same order: "Llegaron: 60" with 60, and "Llegaron: 5" with 5. The total is
  S/ 228.00: the empties add nothing to it.
- Step 3: "Llegaron: 72" with 72, and "Llegaron: 6" with 6. The total is S/ 270.00.

### C3: A number typed is kept; the two buttons; an empty count

Rule: BR-32, BR-33

1. Type 50 in "Botella 650ml retornable"'s "Entregados". Take a screenshot.
2. Change the Pilsen line's "Empaques" to 3. Take a screenshot.
3. Press "No entregué ninguno". Take a screenshot.
4. Press "Entregué todos". Take a screenshot.
5. Empty "Jaba plástica x12"'s "Entregados". Take a screenshot.
6. Press "Entregué todos". Take a screenshot.

Expected:
- Step 1: "Entregados" shows 50, with nothing under it.
- Step 2: the bottle's row reads "Llegaron: 60" and keeps 50; the crate's reads "Llegaron: 5" with 5.
- Step 3: both counts are 0, with nothing under them.
- Step 4: 60 and 5.
- Step 5: the crate's field is empty, with nothing under it, and "Llegaron: 5" is unchanged.
- Step 6: 60 and 5.

### C4: A count over "Llegaron" is refused, from the first "Registrar compra" on

Rule: BR-33, BR-119, ADR-0039

1. Type 61 in "Botella 650ml retornable"'s "Entregados". Take a screenshot.
2. Press "Registrar compra". Take a screenshot.
3. Type 60 in the same field. Take a screenshot.
4. Change the Cusqueña line's "Empaques" to 1. Take a screenshot.
5. Type 9999999999999, thirteen nines, in the bottle's "Entregados". Take a screenshot.
6. Type 48 in it. Take a screenshot.

Expected:
- Step 1: 61, with nothing under it yet.
- Step 2: "No puedes entregar más de 60." under the bottle's field. Nothing is recorded: the purchase is still on
  screen, with no "Compra registrada".
- Step 3: the refusal is gone as soon as 60 is typed.
- Step 4: the bottle's row reads "Llegaron: 48", keeps 60, and shows "No puedes entregar más de 48." at once. The
  crate's reads "Llegaron: 4" with 4.
- Step 5: the field holds 999999999999, twelve nines, never a thirteenth, with "No puedes entregar más de 48."
- Step 6: 48, with nothing under it.

### C5: A count over the stock only warns, and a count of 0 never does

Rule: BR-23, BR-32

1. Change the Pilsen line's "Empaques" to 24. Take a screenshot.
2. Press "No entregué ninguno". Take a screenshot.
3. Press "Entregué todos". Take a screenshot.
4. Change the Pilsen line's "Empaques" to 3 and the Cusqueña line's to 2. Take a screenshot.

Expected:
- Step 1: the bottle's row reads "Llegaron: 300" and keeps 48, with nothing under it. The crate's reads "Llegaron:
  25" with 25, and under it, in the warning colour, "Hay 20 en la tienda. Quedará en -5.". "Registrar compra" is
  not disabled.
- Step 2: both counts are 0, with nothing under them.
- Step 3: the bottle's 300 with "Hay 240 en la tienda. Quedará en -60.", and the crate's 25 with "Hay 20 en la
  tienda. Quedará en -5.".
- Step 4: "Llegaron: 60" with 60 and "Llegaron: 5" with 5, nothing under either. The total is S/ 228.00.

### C6: Recording takes the empties out, and the summary says so

Rule: BR-32, BR-60, BR-61, F5

1. Type 48 in "Botella 650ml retornable"'s "Entregados". Press "Registrar compra". Take a screenshot.
2. Press "Nueva compra". Take a screenshot.

Expected:
- Step 1: "Compra registrada · S/ 228.00", with:
  - "Cerveza Pilsen 650ml retornable: 96 → 132 unidades · costo por unidad S/ 0.00 → S/ 3.50"
  - "Cerveza Cusqueña 620ml retornable: 48 → 72 unidades · costo por unidad S/ 0.00 → S/ 4.25"

  No "Se venden bajo el costo:". After the products, "Envases entregados", in this order:
  - "Botella 650ml retornable: 240 → 192 vacíos"
  - "Jaba plástica x12: 20 → 15 vacíos"
- Step 2: an empty purchase, with no "Envases entregados al proveedor".

### C7: An inactive returnable moves all the same, and a warning does not stop the purchase

Rule: BR-32, BR-23

1. Open "Catálogo", type Jaba plástica in its search, select "Jaba plástica x12" and press "Desactivar". Take a
   screenshot.
2. Open "Compras". Scan 7750182001019, choose "Jaba x12 (12 u.)", type 17 and 42.00. Take a screenshot.
3. Type 100 in "Botella 650ml retornable"'s "Entregados". Take a screenshot.
4. Press "Registrar compra". Take a screenshot. Press "Nueva compra".

Expected:
- Step 1: "Jaba plástica x12" is inactive: its pane offers "Reactivar" where "Desactivar" was.
- Step 2: two rows: "Botella 650ml retornable", "Llegaron: 204", 204, with "Hay 192 en la tienda. Quedará en
  -12."; and "Jaba plástica x12", "Llegaron: 17", 17, with "Hay 15 en la tienda. Quedará en -2.". The inactive
  crate is listed.
- Step 3: nothing under the bottle's 100. The crate's warning is still there.
- Step 4: "Compra registrada · S/ 714.00", "Cerveza Pilsen 650ml retornable: 132 → 336 unidades · costo por unidad
  S/ 3.50 → S/ 3.50", and under "Envases entregados": "Botella 650ml retornable: 192 → 92 vacíos" and "Jaba
  plástica x12: 15 → -2 vacíos".

### C8: With the stock below 0, a count of 0 does not warn; another tab keeps the counts, discarding forgets them

Rule: BR-23, BR-32, ADR-0013

1. Scan 7750182001019, choose "Jaba x12 (12 u.)", type 1 and 42.00. Take a screenshot.
2. Type 0 in "Jaba plástica x12"'s "Entregados". Take a screenshot.
3. Open "Catálogo", then "Compras" again. Take a screenshot.
4. Discard. Scan 7750182001019, choose "Jaba x12 (12 u.)" and type 1. Take a screenshot.
5. Discard.

Expected:
- Step 1: the bottle's row reads "Llegaron: 12" with 12 and nothing under it; the crate's "Llegaron: 1" with 1 and
  "Hay -2 en la tienda. Quedará en -3.".
- Step 2: the crate's 0, with nothing under it.
- Step 3: the purchase as it was left: the line, 12 for the bottle and 0 for the crate.
- Step 4: the crate's "Entregados" is 1 again: the 0 went with the purchase discarded.

### C9: Enter goes from one count to the next, and a count is selected when it gets the keyboard

Rule: F5, ADR-0039

1. Scan 7750182001019, choose "Jaba x12 (12 u.)", type 2, Enter, 42.00, Enter. Take a screenshot.
2. Click in "Botella 650ml retornable"'s "Entregados". Take a screenshot.
3. Type 20 and press Enter. Take a screenshot.
4. Type 1 and press Enter. Take a screenshot.
5. Discard.

Expected:
- Step 1: the keyboard is in the search field: the cursor blinks in it.
- Step 2: the bottle's 24 is selected. The crate's 2 shows "Hay -2 en la tienda. Quedará en -4.": its stock is
  below 0 since C7.
- Step 3: the bottle's count is 20, not 2420. The keyboard is in "Jaba plástica x12"'s "Entregados", with its 2
  selected.
- Step 4: the crate's count is 1, with "Hay -2 en la tienda. Quedará en -3.", and the keyboard is back in the
  search field.

### C10: Eight lines and two returnables at 1366×768

Rule: ADR-0038

1. Scan 7750182001019 and choose "Jaba x12 (12 u.)"; scan 7750182003013 and choose "Jaba x12 (12 u.)"; then scan
   7750182002016, 7751271004010, 7751271005017, 7751271006014, 7751271007011 and 7751271008018. On each of the
   eight lines type 1 in "Empaques" and 1.00 in "Costo por empaque". Take a screenshot.
2. Discard.

Expected:
- Step 1: "Envases entregados al proveedor" is read whole, its title row, the text under it and its two rows,
  "Llegaron: 24" and "Llegaron: 2", and the crate's "Hay -2 en la tienda. Quedará en -4." under its count. "Total"
  with S/ 8.00, "Descartar compra" and "Registrar compra" are on screen.
  The lines scroll above the section; nothing is cut or drawn over another.

### C11: The authorized assistant writes the counts; "Cambiar usuario" forgets them

Rule: BR-115, BR-32

1. Scan 7750182001019, choose "Jaba x12 (12 u.)", type 1 and 42.00, and type 0 in "Botella 650ml retornable"'s
   "Entregados".
2. Switch user to Asistente Demo, open "Compras" and authorize with 1234. Take a screenshot.
3. Scan 7750182003013, type 12 and 4.00. Take a screenshot.
4. Type 6 in "Botella 650ml retornable"'s "Entregados". Press "Registrar compra". Take a screenshot.
5. Press "Nueva compra". Take a screenshot.
6. Switch user to Dueña Demo and open "Compras". Take a screenshot.

Expected:
- Step 2: an empty purchase marked "Autorizada por Dueña Demo", with no "Envases entregados al proveedor".
- Step 3: the line "Cerveza Cusqueña 620ml retornable" with "Unidad (1 u.)", and one row: "Botella 650ml
  retornable", "Llegaron: 12", "Entregados" 12, nothing under it. The field and the two buttons can be used.
- Step 4: "Compra registrada · S/ 48.00", "Cerveza Cusqueña 620ml retornable: 72 → 84 unidades · costo por unidad
  S/ 4.25 → S/ 4.21", and under "Envases entregados" only "Botella 650ml retornable: 92 → 86 vacíos".
- Step 5: the authorization panel.
- Step 6: an empty purchase: the one Dueña Demo left in step 1 is gone.

### C12: The movements of the empties in the database

Rule: BR-32, BR-60, BR-61, INV-18, INV-21, ADR-0029

1. Write the script of C13 in [`stocktake.md`](stocktake.md) to `query.ps1` in the `evidence` folder and run it
   the same way, keeping each output as a file in `evidence`. It only reads the database.
2. Query A:
   `SELECT p.name, m.base_quantity, m.base_unit_cost, m.packaging_id, m.packaging_quantity, m.reference_type, m.reference_id IN (SELECT id FROM purchases) FROM stock_movements m JOIN products p ON p.id = m.product_id WHERE m.type = 'purchase' AND m.base_quantity < 0 ORDER BY m.rowid`
3. Query B:
   `SELECT p.total, (SELECT COUNT(*) FROM stock_movements m WHERE m.reference_type = 'purchase' AND m.reference_id = p.id AND m.base_quantity < 0), (SELECT COUNT(*) FROM stock_movements m WHERE m.reference_type = 'purchase' AND m.reference_id = p.id AND m.base_quantity > 0) FROM purchases p ORDER BY p.occurred_at`
4. Query C:
   `SELECT name, is_active, current_stock, average_cost FROM products WHERE is_returnable = 1 OR name IN ('Cerveza Pilsen 650ml retornable', 'Cerveza Cusqueña 620ml retornable') ORDER BY name`
5. Query D:
   `SELECT o.entity, o.operation, COUNT(*) FROM sync_outbox o WHERE o.entity_id IN (SELECT id FROM stock_movements WHERE type = 'purchase' AND base_quantity < 0) GROUP BY o.entity, o.operation`
6. Run query 2 of C13 in `stocktake.md`.

Expected, when run here, after C11:
- Query A, five rows in this order:
  - `Botella 650ml retornable | -48 | NULL | NULL | NULL | purchase | 1`
  - `Jaba plástica x12 | -5 | NULL | NULL | NULL | purchase | 1`
  - `Botella 650ml retornable | -100 | NULL | NULL | NULL | purchase | 1`
  - `Jaba plástica x12 | -17 | NULL | NULL | NULL | purchase | 1`
  - `Botella 650ml retornable | -6 | NULL | NULL | NULL | purchase | 1`
- Query B, three rows in this order: `22800 | 2 | 2`, `71400 | 2 | 1` and `4800 | 1 | 1`. No purchase discarded in
  C1, C8, C9 or C10 wrote anything.
- Query C:
  - `Botella 650ml retornable | 1 | 86 | 0`
  - `Cerveza Cusqueña 620ml retornable | 1 | 84 | 421`
  - `Cerveza Pilsen 650ml retornable | 1 | 336 | 350`
  - `Jaba plástica x12 | 0 | -2 | 0`

  The empties changed no average cost, neither the beers' nor the returnables'.
- Query D: `stock_movements | insert | 5`.
- Query 2 of C13 returns no rows: every stock is the sum of its movements.

## Not covered

- Four returnable rows or more, where the section scrolls inside itself: the demo data has two returnable types.
  A widget test at 1366×768 covers it.
- A link added, removed or changed between the screen and the transaction, which refuses the purchase with "Los
  envases de la compra cambiaron en el catálogo. Revisa la compra y vuelve a registrarla.": the purchase reads the
  links live, so one window cannot make them differ. A test against a real database covers it.
- A link to a deleted product, or a deleted link, implying nothing: no screen deletes either. A test against a real
  database covers it.
- A returnable also bought on a line of the same purchase: the stock its warning compares with, its average cost
  left alone, and the summary's "before" after the lines. The demo's returnables have only their deposit packaging,
  which is for selling (INV-07). Tests against a real database and a widget test cover it.
- The counts and the two buttons disabled while the purchase is recorded: it lasts too little to see. A widget
  test covers it.
- The Tab order from the last line's cost to the counts and on to "Registrar compra", with the two buttons out of
  it: the driver has no Tab key. A widget test covers it.
- The use case refusing a count below 0, a count over its "Llegaron" or the same returnable twice: the screen
  never sends one. A unit test covers it.
- Other display scaling and a larger Windows text size.

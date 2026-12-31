# QA cases: count in packs and loose units

Rules: BR-65, with BR-01, BR-03, BR-60, BR-62 and BR-119 (`docs/domain/02-business-rules.md`), INV-18 and INV-19
(`docs/domain/04-invariants.md`), flow F8 "Stocktake" (`docs/product/03-operational-flows.md`), the dialog errors of
ADR-0039 and the spec `docs/specs/count-in-packs.md`. What a count does for a product with no pack to count is in
[`stocktake.md`](stocktake.md), whose cases do not change.
Data: the demo catalog and users (`docs/domain/03-test-data.md`). The cases start from these stocks: "Cerveza Pilsen
355ml lata" 72, "Cerveza Pilsen 650ml retornable" 96, "Ron Cartavio 750ml" 12, "Agua Cielo 625ml" 60, "Gaseosa Inca Kola
500ml" 48, "Gaseosa Kola Real 3L" 24, "Botella 650ml retornable" 240 and "Jaba plástica x12" 20.

Each run needs a new, empty data folder, started as the project's
[`verify` skill](../../.claude/skills/verify/SKILL.md) says, with `VROOT` = the `app` folder of the run.

User: Dueña Demo, PIN 1234 (administrator). She exists only in the demo data. That the assistant has no "Contar" is in
`stocktake.md`.

Before the first case the window is already sized so the app draws at 1366×768; do not resize it. Sign in as Dueña Demo
and, when it asks for the opening float, press "Ahora no". The cases run in order, and each one starts where the one
before left the app. A notice or a "Guardado" message may cover buttons for a few seconds: wait for it to go.

Keys the driver accepts: `key~enter`, `key~numpad enter`, `key~tab`, `key~escape`. The text a command answers with leaves
out what cannot be tapped; use a screenshot to show what is on screen.

To "open the count" of a product: in the catalog, search it by name, select it and press "Contar". To type in a pack's
field, name it by the pack alone, as in `type~Six-pack~14`: the driver sees the "(6 u.)" of the label as another text.
`type~*~14` types where the keyboard is, and fails while another window is in front. To see where the keyboard is, take a
screenshot: that field has the focused border.

## Setup: packs a product is counted in

Every pack of the demo data is "Solo venta", so none has a field in the count. As Dueña Demo, in Catálogo, before C1,
"Editar" each product below, make its changes and press "Guardar". A new pack is "Agregar presentación", with no barcode,
"Tipo" "Solo compra" and no price unless it says another thing, then "Guardar presentación". Type its name with
`type~*~<name>`, since that field opens with the keyboard: `type~Nombre~...` writes in the product's form behind. Its
factor is `type~Factor (unidades base)~<n>`. **Leave "Cerveza Pilsen 355ml
lata" as it is**: C2 changes it.

1. Cerveza Pilsen 650ml retornable: "Tipo" of "Jaba x12" to "Compra y venta".
2. Ron Cartavio 750ml: add "Caja x20", factor 20.
3. Agua Cielo 625ml: "Tipo" of "Paquete x15" to "Compra y venta". Add "Paquete x6", factor 6; "Caja x30", factor 30;
   "Paquete x10", factor 10; and "Paquete x3", factor 3, "Solo venta", price 4.00. Save the product, "Editar" it again,
   open "Paquete x10", switch "Presentación activa" off and save both again.
4. Gaseosa Inca Kola 500ml: add "Parihuela de botellas de 500 ml con plástico y esquinas Demo", which is 60 characters,
   factor 1000. Leave "Paquete x12" as "Solo venta".
5. Gaseosa Kola Real 3L: add twelve packs, "Paquete x2", "Paquete x3", "Paquete x4", "Paquete x5", "Paquete x6", "Paquete
   x8", "Paquete x10", "Paquete x12", "Paquete x15", "Paquete x20", "Paquete x24" and "Paquete x30", each with the factor
   of its name.

Expected:
- Every save says it was saved, and no stock changed.

### C1: A product whose only pack is "Solo venta" is counted as always

Rule: BR-65, F8

1. Open the count of Cerveza Pilsen 355ml lata. Take a screenshot.
2. Type 30. Take a screenshot. Press Esc.

Expected:
- The dialog has one field, "Unidades contadas", empty and with the keyboard. Nothing mentions the six-pack.
- 30 shows "Diferencia: -42", and no "Total".
- The stock is still 72.

### C2: With "Compra y venta" the pack gets its field, and the total and the difference follow what she types

Rule: BR-65, BR-01, BR-119, F8

1. "Editar" Cerveza Pilsen 355ml lata, set the "Tipo" of "Six-pack" to "Compra y venta", then "Guardar presentación" and
   "Guardar".
2. Open its count. Take a screenshot.
3. Type 14 in "Six-pack". Take a screenshot. Type 3 in "Unidades sueltas". Take a screenshot.
4. Empty "Six-pack". Then empty "Unidades sueltas". Note the dialog after each.
5. In each field, try to type -5, then 2.5, then 1234567.
6. Press "Cancelar".

Expected:
- Step 2: the dialog says "Cerveza Pilsen 355ml lata · Stock actual: 72 unidades". It has two fields, "Six-pack (6 u.)" and
  under it "Unidades sueltas", both empty, with the keyboard on the first. No total and no difference are shown.
- Step 3: 14 alone shows "Total: 84 unidades" and under it "Diferencia: +12". With the 3, "Total: 87 unidades" and
  "Diferencia: +15".
- Step 4: with only the 3, "Total: 3 unidades" and "Diferencia: -69". With both empty, neither line.
- Step 5: no field ever holds a minus sign, a decimal point or more than six digits.
- After step 6 the stock is still 72 and no notice speaks of stock.

### C3: Enter goes from the pack to the loose units, and there it saves

Rule: BR-65, F8

1. Open the count of Cerveza Pilsen 355ml lata. Type 14 with `type~*~14` and press Enter. Take a screenshot.
2. Type 3 with `type~*~3` and press Enter. Take a screenshot at once.

Expected:
- Step 1: the dialog is still open, "Six-pack (6 u.)" holds 14 and the keyboard is on "Unidades sueltas". Nothing was
  saved.
- Step 2: the dialog closes, the notice says "Stock de Cerveza Pilsen 355ml lata: 87 unidades.", and the table and the pane
  show 87.

### C4: Every field empty is refused, and a 0 in any of them is a count

Rule: BR-65; ADR-0039

1. Open the count of Cerveza Pilsen 355ml lata. Put the keyboard on "Unidades sueltas" with Tab and press "Guardar". Take a
   screenshot.
2. Type 2 in "Unidades sueltas". Take a screenshot.
3. Replace it with 0. Take a screenshot. Press "Guardar".

Expected:
- Step 1: the dialog stays open with "Escribe cuánto hay. Si no hay nada, escribe 0." under "Six-pack (6 u.)", read whole,
  and the keyboard is on that field.
- Step 2: the message is gone, though "Six-pack" is still empty.
- Step 3: "Total: 0 unidades" and "Diferencia: -87". The notice says "Stock de Cerveza Pilsen 355ml lata: 0 unidades.".

### C5: 20 boxes of 20 and 7 loose ones are 407

Rule: BR-65, BR-01, BR-60

1. Open the count of Ron Cartavio 750ml. Type 20 in "Caja x20" and 7 in "Unidades sueltas". Take a screenshot.
2. Press "Guardar".

Expected:
- The dialog says "Total: 407 unidades" and "Diferencia: +395".
- The notice says "Stock de Ron Cartavio 750ml: 407 unidades.", and the table and the pane show 407.

### C6: Three packs, from the largest to the smallest, read whole at 1366×768

Rule: BR-65, BR-03, F8; ADR-0038

1. Open the count of Agua Cielo 625ml. Take a screenshot.
2. Type each number with `type~*~<n>`: type 2 and press the numpad's Enter; press it again, with "Paquete x15" empty; type 1
   and press it. Then type 5. Take a screenshot.
3. Press the numpad's Enter.

Expected:
- The fields are, from top to bottom: "Caja x30 (30 u.)", "Paquete x15 (15 u.)", "Paquete x6 (6 u.)" and "Unidades
  sueltas". There is none for "Paquete x3", which is "Solo venta", nor for "Paquete x10", which is inactive.
- In step 2 the fields hold 2, nothing, 1 and 5, with "Total: 71 unidades" and "Diferencia: +11".
- In that screenshot the title, the four fields, the total, the difference, "Cancelar" and "Guardar" are read whole, with
  nothing cut, over another or left to scroll to.
- Step 3: the notice says "Stock de Agua Cielo 625ml: 71 unidades.".

### C7: Tab follows the fields, and Enter does what the button with the keyboard says

Rule: F8; ADR-0039

1. Open the count of Agua Cielo 625ml. Press Tab three times, with a screenshot after each.
2. Type 2 in "Caja x30". Tap the line that says "Stock actual", which takes the keyboard off the fields. Press Enter, then
   the numpad's Enter. Take a screenshot.
3. Type 1 in "Unidades sueltas", press Tab once and take a screenshot. Press Enter.
4. Open the count again. Type 2 in "Caja x30" and 1 in "Unidades sueltas", press Tab twice and take a screenshot. Press
   Enter.

Expected:
- Step 1: the keyboard goes to "Paquete x15", "Paquete x6" and "Unidades sueltas", in that order.
- Step 2: neither key does anything. The dialog stays open with its 2, and no message shows.
- Step 3: the keyboard is on "Cancelar". Enter closes the dialog and the stock is still 71.
- Step 4: the keyboard is on "Guardar". Enter saves: "Stock de Agua Cielo 625ml: 61 unidades.".

### C8: The longest name leaves its factor whole, and a total over 99,999 is refused above the buttons

Rule: BR-65, BR-119; ADR-0039

1. Open the count of Gaseosa Inca Kola 500ml. Take a screenshot.
2. Type 100 with `type~*~100`. Take a screenshot. Press "Guardar". Take a screenshot.
3. Type 1 in "Unidades sueltas". Then type 99 in the pack's field, with its whole name in the command. Take a screenshot.
4. Type 100 in the pack's field again and press "Guardar". Empty that field, then the other one. Take a
   screenshot after each.
5. Type 99 in the pack's field and 999 in "Unidades sueltas". Take a screenshot. Press "Guardar".

Expected:
- Step 1: two fields. The label of the first ends with "(1,000 u.)", read whole; the name before it may end in "…". There
  is none for "Paquete x12".
- Step 2: "Total: 100,000 unidades" with no difference. "Guardar" leaves the dialog open with "El total pasa de 99,999
  unidades. Revisa lo que escribiste." above the buttons, no field in red, and the 100 still typed.
- Step 3: with the 1 the message stays, and the total is 100,001. With 99 it goes, and "Total: 99,001 unidades" has its
  difference, "Diferencia: +98,953".
- Step 4: the message shows on "Guardar" and goes when the pack's field is empty, with "Total: 1 unidades". With both
  fields empty the total goes too.
- Step 5: "Total: 99,999 unidades" and "Diferencia: +99,951". It saves, and the notice says "Stock de Gaseosa Inca Kola
  500ml: 99,999 unidades.".

### C9: With many packs the fields scroll, and the buttons and the messages stay in view

Rule: BR-65; ADR-0038, ADR-0039

1. Open the count of Gaseosa Kola Real 3L. Take a screenshot.
2. Press Tab twelve times. Take a screenshot.
3. Press "Guardar". Take a screenshot.
4. Type 99999 with `type~*~99999` and press "Guardar". Take a screenshot.
5. Press Esc.

Expected:
- Step 1: "Paquete x30 (30 u.)" is first, and "Cancelar" and "Guardar" are read whole though not every field fits.
- Step 2: the content scrolled to "Unidades sueltas", which has the keyboard and is read whole. The buttons did not move.
- Step 3: it scrolled back to "Paquete x30 (30 u.)", which has the keyboard, and "Escribe cuánto hay. Si no hay nada,
  escribe 0." is read whole under it.
- Step 4: "El total pasa de 99,999 unidades. Revisa lo que escribiste." is read whole above the buttons.
- After step 5 the stock is still 24.

### C10: Counting crates counts the beer, not the empties, and the same count again says there is no difference

Rule: BR-65

1. Open the count of Cerveza Pilsen 650ml retornable. Type 9 in "Jaba x12" and 4 in "Unidades sueltas". Take a screenshot.
   Press "Guardar".
2. Do the same again.
3. Search "Botella 650ml retornable", then "Jaba plástica x12", and note their stock.

Expected:
- Step 1: "Total: 112 unidades" and "Diferencia: +16". The notice says "Stock de Cerveza Pilsen 650ml retornable: 112
  unidades.".
- Step 2: "Total: 112 unidades" and "Sin diferencia". The notice says "Sin diferencia: Cerveza Pilsen 650ml retornable sigue
  con 112 unidades.".
- Step 3: 240 and 20, as before.

### C11: "Registrar salida" is still in units

Rule: BR-62

1. Select Ron Cartavio 750ml and press "Registrar salida". Take a screenshot. Press Esc.

Expected:
- There is one field for how much leaves, "Unidades que salen". Nothing mentions "Caja x20".
- The stock is still 407.

### C12: One movement for each count, in units, with no trace of the packs

Rule: BR-60, BR-65, INV-18, INV-19

1. Take `query.ps1` from the last case of [`stocktake.md`](stocktake.md), and run it as that case says, with these two
   queries.
2. Query 1:
   `SELECT p.name, m.type, m.base_quantity, m.reason, m.packaging_id, m.packaging_quantity FROM stock_movements m JOIN products p ON p.id = m.product_id WHERE p.name IN ('Cerveza Pilsen 355ml lata', 'Ron Cartavio 750ml', 'Agua Cielo 625ml', 'Gaseosa Inca Kola 500ml', 'Gaseosa Kola Real 3L', 'Cerveza Pilsen 650ml retornable', 'Botella 650ml retornable') OR p.name LIKE 'Jaba pl%' ORDER BY p.name, m.rowid`
3. Query 2:
   `SELECT p.name, p.current_stock, COALESCE(SUM(m.base_quantity), 0) FROM products p LEFT JOIN stock_movements m ON m.product_id = p.id AND m.deleted_at IS NULL GROUP BY p.id HAVING p.current_stock <> COALESCE(SUM(m.base_quantity), 0)`

Expected:
- Query 1, per product, in this order:
  - Agua Cielo 625ml: `opening_stock` 60; `adjustment` 11; `adjustment` -10.
  - Botella 650ml retornable: only `opening_stock` 240.
  - Cerveza Pilsen 355ml lata: `opening_stock` 72; `adjustment` 15; `adjustment` -87.
  - Cerveza Pilsen 650ml retornable: `opening_stock` 96; `adjustment` 16.
  - Gaseosa Inca Kola 500ml: `opening_stock` 48; `adjustment` 99951.
  - Gaseosa Kola Real 3L: only `opening_stock` 24.
  - Jaba plástica x12: only `opening_stock` 20.
  - Ron Cartavio 750ml: `opening_stock` 12; `adjustment` 395.
- Every `adjustment` has reason `stocktake`, and `packaging_id` and `packaging_quantity` are NULL in every row.
- Query 2 returns no rows.

## Not covered

- A save that fails (the message above the buttons, with every field as typed), and what the dialog does while it saves:
  the app cannot be made to fail or to wait from outside. Widget tests cover both.
- Enter held down, which moves one field and does not save: the driver only presses a key once. A widget test covers it.
- A first count typed in packs, which is an `opening_stock`: the demo products with packs already have one. What is
  recorded depends only on the total, and `stocktake.md` covers a first count.
- Other display scaling and a larger Windows text size.

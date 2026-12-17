# QA cases: stock exits

Rules: BR-62 and BR-63, with BR-01, BR-20, BR-23, BR-61, BR-64, BR-65, BR-71, BR-74, BR-110, BR-112, BR-113 and
BR-120 (`docs/domain/02-business-rules.md`), INV-16, INV-18 and INV-19 (`docs/domain/04-invariants.md`), flow F8
"Shrinkage, own use, external withdrawal" (`docs/product/03-operational-flows.md`), the pane's buttons of ADR-0038,
the dialog errors of ADR-0039, and the printed close (`docs/hardware/escpos-printer.md`).
Data: the demo catalog and users (`docs/domain/03-test-data.md`), with an empty cash history. Every product starts
with cost S/ 0.00. The cases start from: "Cerveza Cusqueña 620ml retornable" (barcode 7750182003013) stock 48,
reorder level 12; "Gaseosa Guaraná 1.5L" (7751271008018) stock 8, reorder level 24; "Gaseosa Kola Real 3L"
(7751271005017) stock 24, reorder level 0; "Cerveza Pilsen 305ml" (7750182009015) stock 0, reorder level 0, no stock
movement; "Botella 650ml retornable" stock 240; "Agua San Luis 2.5L" inactive. "Por reponer" lists two products: the
Guaraná and the Pilsen 305ml.

Each run needs a new, empty data folder, started as the project's
[`verify` skill](../../.claude/skills/verify/SKILL.md) says, with `VROOT` = the `app` folder of the run. The skill
also says where the receipts are written. On Windows, the printer "Archivo (sin impresora)" exists only in that demo
build.

Users: Dueña Demo, PIN 1234 (administrator); Asistente Demo, PIN 5678 (assistant). Both exist only in the demo
data.

Before the first case the window is already sized so the app draws at 1366×768; do not resize it. Sign in as
Dueña Demo and, when it asks for the opening float, press "Ahora no": **the cash session stays closed until C7**.
The cases run in order, and each one starts where the one before left the app. A notice may cover buttons for a few
seconds: wait for it to go.

Keys the driver accepts: `key~enter`, `key~numpad enter`, `key~escape`, `key~arrow down`. The text a command answers
with leaves out what cannot be tapped; use a screenshot to show what is on screen.

To "select" a product: in the catalog type its barcode (or name) in the search field and, for a barcode, press
Enter. To "open the exit": press "Registrar salida" in the pane. To "choose" a type: open "Tipo de salida" and press
the option in the list. "Registrar salida" is both the pane's button and the dialog's title, and the type shown in
the field is also in its open list: press the button, and the option in the list. "The amount" is the field "Cobrado
en efectivo (S/, opcional)": the driver needs its whole label. The driver cuts the spaces a command ends with: to type a
value that ends in spaces, add `~.` after it, as in `type~Motivo~   ~.`.

No rule says how the app writes the minus of a "Retiros" total, whether a printed amount separates its thousands, or
in which order the printed summary lists two reasons of one total. Note what it does; a case does not fail for it.

### C1: The pane offers "Registrar salida" on an active product, beside "Contar"

Rule: BR-62, BR-110, ADR-0038, F8

1. As Dueña Demo, open the catalog and select the Cusqueña. Take a screenshot.
2. Open the exit. Take a screenshot. Press "Cancelar".
3. Empty the search, press "Inactivos" and select "Agua San Luis 2.5L". Take a screenshot. Press "Todas".

Expected:
- Step 1: the pane's buttons are in two rows: above, "Contar" and "Registrar salida"; below, "Editar", filled and
  wide, and "Desactivar". The four are read whole, each on one line.
- Step 2: the dialog is titled "Registrar salida" and says "Cerveza Cusqueña 620ml retornable · Stock actual: 48
  unidades". It asks, in this order, for "Tipo de salida", with none chosen and no line under it, "Unidades que
  salen" and "Motivo", and has "Cancelar" and "Guardar". There is no amount, no stock after, and nothing mentions
  packs.
- Step 3: only the lower row, with "Editar" and "Reactivar".

### C2: The type says what it means, decides the amount, and Enter on it never saves

Rule: BR-63, BR-62, F8

1. Select the Cusqueña and open the exit. With no click, press `key~enter`. Take a screenshot. Press
   `key~escape`. Take a screenshot.
2. Choose "Merma", press in "Motivo" and take a screenshot. Do the same with "Autoconsumo" and with "Salida
   externa".
3. Type 3 in "Unidades que salen", Prueba in "Motivo" and 1.526 in "Cobrado en efectivo (S/, opcional)".
   Choose "Autoconsumo". Take a screenshot. Choose "Salida externa". Take a screenshot.
4. Choose "Merma". With no click, press `key~enter`. Take a screenshot. Press `key~arrow down`, then `key~enter`.
   Take a screenshot.
5. Press `key~escape`.

Expected:
- Step 1: Enter opens the list with three options, in this order: "Merma", "Autoconsumo", "Salida externa". There
  is no "Ajuste". Esc closes the list and not the dialog.
- Step 2: the line under the type and the hint in "Motivo" are:
  - "Merma": "Se rompió, venció o lo robaron.", and "Por ejemplo: se rompió al acomodar".
  - "Autoconsumo": "Lo consumiste tú o tu familia. No entra dinero.", and "Por ejemplo: almuerzo familiar".
  - "Salida externa": "Se lo llevó otra persona, fuera del mostrador.", and "Por ejemplo: para la fiesta del
    vecino". Only with this one does "Cobrado en efectivo (S/, opcional)" show, under "Motivo".
- Step 3: with "Autoconsumo" the amount goes, with no error about it; back on "Salida externa" the field is empty.
  The units and the reason stay.
- Step 4: the first Enter opens the list and the second takes "Autoconsumo". Neither saves, though everything else
  is right.
- Step 5: the dialog closes, the Cusqueña still has stock 48 and no notice speaks of an exit.

### C3: Each wrong field says so under it

Rule: BR-62, BR-63, BR-01, BR-120, ADR-0039

1. Open the exit of the Cusqueña, press in "Motivo" and press "Guardar". Take a screenshot.
2. Choose "Merma". Type 0 in "Unidades que salen" and three spaces in "Motivo". Press "Guardar". Take a screenshot.
3. Replace the units with 100000. Take a screenshot. Replace them with 99999. Take a screenshot. Then try -5, and then
   2.5. Note what the field holds after each.
4. Choose "Salida externa". Type 3 in the units, Prueba in "Motivo" and 0 in "Cobrado en efectivo". Press
   "Guardar". Take a screenshot.
5. Replace the amount with 1.526 and press "Guardar". Take a screenshot.
6. Press "Cancelar".

Expected:
- Step 1: three errors at once: "Elige el tipo de salida." under the type, "Escribe cuántas unidades salen, de 1 a
  99,999." under the units and "Escribe el motivo de la salida." under the reason. The type has the keyboard.
- Step 2: the type's error went when it was chosen. The other two stay, and the units have the keyboard.
- Step 3: with 100000 the same error, and no stock after. 99999 is the most it takes: the error goes and it says "Sale
  más de lo que hay: el stock quedará en -99951.", with or without a thousands separator. The field never holds a
  minus sign or a decimal point: it holds 5, then 25.
- Step 4: "Escribe cuánto te pagaron, o deja el monto vacío." under the amount, which has the keyboard.
- Step 5: "Escribe un monto válido, por ejemplo 12.50 o 1,526.50." under the amount.
- The dialog stays open in steps 1 to 5. After step 6 the Cusqueña still has stock 48.

### C4: Shrinkage lowers the stock with no cash session, saved with Enter

Rule: BR-62, BR-64, F8

1. Open the exit of the Cusqueña and choose "Merma". Type 48 in "Unidades que salen", then 49, then 38. Take a
   screenshot after each.
2. Type `  Se cayó la ruma `, with the spaces around it, in "Motivo" and press `key~enter`. Take a screenshot at
   once.

Expected:
- Step 1: 48 shows "Stock después: 0 unidades"; 49 shows instead "Sale más de lo que hay: el stock quedará en -1.",
  in the warning colour (amber brown); 38 shows "Stock después: 10 unidades".
- Step 2: the dialog closes and the catalog says "Salida registrada. Stock de Cerveza Cusqueña 620ml retornable: 10
  unidades.", and nothing about the cash.
- The table and the pane show 10 with no reload, and the chip goes from "Por reponer · 2" to "Por reponer · 3".

### C5: Own use of more than there is warns and still saves

Rule: BR-23, BR-63

1. Select the Guaraná and open the exit. Choose "Autoconsumo", type 10 in the units and Almuerzo familiar in
   "Motivo". Take a screenshot. Press "Guardar". Take a screenshot.

Expected:
- The dialog says "Stock actual: 8 unidades" and "Sale más de lo que hay: el stock quedará en -2.".
- It saves: "Salida registrada. Stock de Gaseosa Guaraná 1.5L: -2 unidades.", and the table and the pane show -2.
- The chip still says "Por reponer · 3": the Guaraná was already in it.

### C6: A payment with no cash session is refused; without it, the exit is recorded

Rule: BR-20, BR-63, ADR-0039

1. Select the Cusqueña and open the exit. Choose "Salida externa", type 3 in the units, Para el vecino in "Motivo"
   and 12.50 in "Cobrado en efectivo". Press "Guardar". Take a screenshot.
2. Replace the amount with 12.00. Take a screenshot. Press "Guardar" again.
3. Choose "Merma". Take a screenshot. Choose "Salida externa". Take a screenshot.
4. With the amount empty, press "Guardar". Take a screenshot.
5. Open "Caja". Take a screenshot.

Expected:
- Step 1: the dialog stays open and says, above the buttons, "No hay una caja abierta para anotar el cobro. Ábrela,
  o deja el monto vacío.". The type, the units, the reason and the amount are as typed, and the stock behind is
  still 10.
- Step 2: the refusal goes as soon as the amount is edited, and comes back with "Guardar".
- Step 3: the refusal goes with the change of type. Back on "Salida externa", the amount is empty.
- Step 4: "Salida registrada. Stock de Cerveza Cusqueña 620ml retornable: 7 unidades.", with nothing about the
  cash.
- Step 5: "Caja cerrada": an exit opens no session.

### C7: A paid external withdrawal brings its cash into the drawer

Rule: BR-63, BR-71, BR-112, BR-120

1. In "Caja", open the cash session with S/ 50.00. Take a screenshot.
2. In the catalog, select the Cusqueña and open the exit. Choose "Salida externa", type 2 in the units, Para la
   vecina in "Motivo" and 12.50 in the amount. Press "Guardar". Take a screenshot.
3. Open the exit again. Choose "Salida externa", type 1 in the units, Pedido de la esquina in "Motivo" and 1,526.50
   in the amount. With the cursor in the amount, press `key~numpad enter`. Take a screenshot.
4. Open "Caja". Take a screenshot.
5. Record an "Ingreso" of S/ 20.00 with the reason Sencillo del banco, and a "Retiro" of S/ 9.00 with the reason
   Pago de hielo. Take a screenshot.

Expected:
- Step 1: the summary has no "Salidas externas" and no "Otros movimientos".
- Step 2: "Salida registrada. Stock de Cerveza Cusqueña 620ml retornable: 5 unidades. Entraron S/ 12.50 a la
  caja.".
- Step 3: the same, with 4 unidades and S/ 1,526.50.
- Step 4: the summary says "Salidas externas" S/ 1,539.00 between "Ingresos" and "Retiros", there is no "Otros
  movimientos", and "Monto esperado" is S/ 1,589.00. "Movimientos" has two rows "Salida externa": S/ 1,526.50,
  "Pedido de la esquina · Dueña Demo", and under it S/ 12.50, "Para la vecina · Dueña Demo". The exits recorded with
  nothing paid are not there.
- Step 5: "Ingresos" S/ 20.00, "Salidas externas" still S/ 1,539.00, "Retiros" -S/ 9.00, and "Monto esperado"
  S/ 1,600.00.

### C8: An exit does not change the product's cost, also below zero

Rule: BR-61, BR-62

1. In "Compras", scan 7751271005017, type 1 in "Empaques" and 6.00 in "Costo por empaque", and press "Registrar
   compra". Press "Nueva compra".
2. In the catalog, select the Kola Real. Record a "Merma" of 5 units with the reason Vencieron.
3. Record an "Autoconsumo" of 25 units with the reason Cumpleaños. Take a screenshot before "Guardar" and another
   after it.
4. In "Compras", scan 7751271005017. Take a screenshot. Press "Descartar compra", and "Descartar".

Expected:
- Step 1: "Gaseosa Kola Real 3L: 24 → 25 unidades · costo por unidad S/ 0.00 → S/ 6.00".
- Step 2: the notice says 20 unidades.
- Step 3: "Sale más de lo que hay: el stock quedará en -5.", then the notice with -5 unidades. The chip says "Por
  reponer · 4".
- Step 4: the line says "Costo por unidad: S/ 6.00": the cost is the purchase's.

### C9: The first count after an exit is still the opening stock

Rule: BR-65

1. In the catalog, select the Pilsen 305ml. Record a "Merma" of 2 units with the reason Se rompieron al descargar.
2. Press "Contar" and type 10 in "Unidades contadas". Take a screenshot. Press "Guardar". Take a screenshot.

Expected:
- Step 1: the notice says -2 unidades, and the chip still says "Por reponer · 4": the Pilsen was already in it.
- Step 2: the count's dialog is as before: "Contar stock", "Stock actual: -2 unidades" and "Diferencia: +12". The
  notice says "Stock de Cerveza Pilsen 305ml: 10 unidades." and the chip "Por reponer · 3". That it was recorded as
  opening stock is checked in C13.

### C10: A returnable has exits too

Rule: BR-62

1. Select "Botella 650ml retornable". Record a "Merma" of 4 units with the reason Se rompieron al lavar. Take a
   screenshot.

Expected:
- "Salida registrada. Stock de Botella 650ml retornable: 236 unidades.".

### C11: The assistant records none, and sees in Caja what was paid

Rule: BR-110, BR-112, BR-113

1. Switch user to Asistente Demo. Open the catalog and select the Cusqueña. Take a screenshot.
2. Open "Caja". Take a screenshot.

Expected:
- Step 1: the pane shows stock 4 and none of its buttons: no "Registrar salida", "Contar", "Editar" or
  "Desactivar".
- Step 2: "Salidas externas" S/ 1,539.00 and its two rows, each with "Dueña Demo".

### C12: The close and its printed summary name them, only when there was one

Rule: BR-74, BR-71

1. Switch user to Dueña Demo. In the user menu, open "Impresora" and choose "Archivo (sin impresora)" with "Usar
   esta".
2. In "Caja", press "Cerrar caja". Type 1600 in "Monto contado (S/)". Take a screenshot. Press "Cerrar caja" in the
   dialog. Keep the `.txt` of the summary in `evidence`.
3. Open the cash session again with S/ 50.00. Take a screenshot. Close it counting S/ 50.00. Keep the `.txt` of the
   summary in `evidence`.

Expected:
- Step 2: the dialog says "Salidas externas" S/ 1,539.00 between "Ingresos" and "Retiros", has no "Otros
  movimientos", and says "Cuadra". The printed summary has these lines, in this order:

  ```
  Monto inicial                              50.00
  Ventas en efectivo                          0.00
  Anulaciones                                 0.00
  Ingresos                                   20.00
    Sencillo del banco                       20.00
  Salidas externas                         1539.00
    Para la vecina                           12.50
    Pedido de la esquina                   1526.50
  Retiros                                    -9.00
    Pago de hielo                            -9.00
  Devolucion de envases                       0.00
  ESPERADO                              S/ 1600.00
  CONTADO                               S/ 1600.00
  CUADRA                                   S/ 0.00
  ```

  It has no "Otros movimientos".
- Step 3: neither Caja, nor the close dialog, nor the printed summary says "Salidas externas". "Ingresos" and
  "Retiros" print with 0.00, and "ESPERADO" says S/ 50.00.

### C13: The movements in the database

Rule: BR-61, BR-62, BR-63, BR-65, INV-16, INV-18, INV-19, ADR-0029

1. Write the script of C13 in [`stocktake.md`](stocktake.md) to `query.ps1` in the `evidence` folder and run it
   the same way, keeping each output as a file in `evidence`. It only reads the database.
2. Query A:
   `SELECT p.name, m.type, m.base_quantity, m.base_unit_cost, m.reason, m.packaging_id, m.packaging_quantity, m.reference_type, m.reference_id FROM stock_movements m JOIN products p ON p.id = m.product_id WHERE m.type IN ('shrinkage', 'own_use', 'external_withdrawal') ORDER BY m.occurred_at`
3. Query B:
   `SELECT type, base_quantity, reason FROM stock_movements WHERE product_id = (SELECT id FROM products WHERE name = 'Cerveza Pilsen 305ml') ORDER BY occurred_at`
4. Query C:
   `SELECT name, current_stock, average_cost FROM products WHERE name LIKE 'Cerveza Cusque%' OR name LIKE 'Gaseosa Guaran%' OR name IN ('Gaseosa Kola Real 3L', 'Cerveza Pilsen 305ml', 'Botella 650ml retornable') ORDER BY name`
5. Query D:
   `SELECT p.name, p.current_stock, COALESCE(SUM(m.base_quantity), 0) FROM products p LEFT JOIN stock_movements m ON m.product_id = p.id AND m.deleted_at IS NULL GROUP BY p.id HAVING p.current_stock <> COALESCE(SUM(m.base_quantity), 0)`
6. Query E, whose last column counts the stock exits of the same moment and reason:
   `SELECT c.type, c.amount, c.reason, u.name, (SELECT COUNT(*) FROM stock_movements m WHERE m.type = 'external_withdrawal' AND m.occurred_at = c.occurred_at AND m.reason = c.reason) FROM cash_movements c JOIN users u ON u.id = c.user_id ORDER BY c.occurred_at`
7. Query F:
   `SELECT o.entity, o.operation, COUNT(*) FROM sync_outbox o WHERE o.entity_id IN (SELECT id FROM stock_movements WHERE type IN ('shrinkage', 'own_use', 'external_withdrawal') UNION ALL SELECT id FROM cash_movements WHERE type = 'external_withdrawal') GROUP BY o.entity, o.operation ORDER BY o.entity`

Expected, when run here, after C12:
- Query A, nine rows in this order, each ending in four NULL:
  - `Cerveza Cusqueña 620ml retornable | shrinkage | -38 | 0 | Se cayó la ruma`
  - `Gaseosa Guaraná 1.5L | own_use | -10 | 0 | Almuerzo familiar`
  - `Cerveza Cusqueña 620ml retornable | external_withdrawal | -3 | 0 | Para el vecino`
  - `Cerveza Cusqueña 620ml retornable | external_withdrawal | -2 | 0 | Para la vecina`
  - `Cerveza Cusqueña 620ml retornable | external_withdrawal | -1 | 0 | Pedido de la esquina`
  - `Gaseosa Kola Real 3L | shrinkage | -5 | 600 | Vencieron`
  - `Gaseosa Kola Real 3L | own_use | -25 | 600 | Cumpleaños`
  - `Cerveza Pilsen 305ml | shrinkage | -2 | 0 | Se rompieron al descargar`
  - `Botella 650ml retornable | shrinkage | -4 | 0 | Se rompieron al lavar`

  The first reason has no spaces around it, and nothing was written by what was refused or cancelled in C2, C3 and
  C6. A cost of 0 is a cost not known yet.
- Query B: `shrinkage | -2 | Se rompieron al descargar`, then `opening_stock | 12 | NULL`.
- Query C: Botella 236 and 0; Cusqueña 4 and 0; Pilsen 305ml 10 and 0; Guaraná -2 and 0; Kola Real -5 and 600.
- Query D returns no rows.
- Query E, four rows in this order: `external_withdrawal | 1250 | Para la vecina | Dueña Demo | 1`,
  `external_withdrawal | 152650 | Pedido de la esquina | Dueña Demo | 1`,
  `cash_deposit | 2000 | Sencillo del banco | Dueña Demo | 0`, `withdrawal | -900 | Pago de hielo | Dueña Demo | 0`.
- Query F: `cash_movements | insert | 2` and `stock_movements | insert | 9`.

## Not covered

- A payment with the open session of an earlier day ("La caja abierta es de un día anterior. Ciérrala primero, o deja
  el monto vacío."): it needs the clock to pass the cutoff hour. A test against a real database covers it.
- The exit of a product deleted or deactivated meanwhile, the use case refusing the assistant or nobody, and a write
  that fails halfway: no screen leads there. Tests against a real database and use case tests cover them.
- Another operation of the catalog that ends while an exit or a count is being saved, and the buttons disabled
  meanwhile: it lasts too little to see. Bloc tests and a widget test cover them.
- The notice going when its stock stops being true: bloc tests cover it.
- A void or an edit of an exit, and a list of them: they do not exist yet (item 11 of "Rules not yet decided").
- A real printer, other display scaling and a larger Windows text size.

# QA cases: merchandise intake

Rules: BR-61, BR-66, BR-115, BR-117, BR-03, BR-06, BR-60, BR-73, BR-110, BR-113 and BR-119
(`docs/domain/02-business-rules.md`), INV-18 and INV-20 (`docs/domain/04-invariants.md`), flow F5 "Merchandise
intake" (`docs/product/03-operational-flows.md`), the dialog errors of ADR-0039, and Phase 4's first exit
criterion: a purchase of ten products in packs recorded in under ten minutes (`docs/plan/roadmap.md`).
Data: the demo catalog and users (`docs/domain/03-test-data.md`), with an empty cash history. Every product
starts with cost S/ 0.00. The cases start from these stocks: "Cerveza Pilsen 650ml retornable" 96, "Cerveza
Pilsen 355ml lata" 72, "Cerveza Cusqueña 620ml retornable" 48, "Agua Cielo 625ml" 60, "Gaseosa Kola Real 3L" 24,
"Gaseosa Inca Kola 500ml" 48, "Ron Cartavio 750ml" 12, "Gaseosa Guaraná 1.5L" 8, "Cerveza Pilsen 305ml" 0,
"Botella 650ml retornable" 240, "Jaba plástica x12" 20, and "Agua San Luis 2.5L" inactive.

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

To "scan" a code: in the Compras search field type the code and press Enter. To "switch user": user menu →
"Cambiar usuario", "Descartar" if it asks about the purchase, then sign in as the user the case names, and press
"Ahora no" if it asks for the opening float. On a purchase line, "Empaque" is the picker, "Empaques" the packs and "Costo por empaque" the cost.

## Setup: packs a purchase can take

The demo seed's packs are for selling only, and only each product's "Unidad" can also be bought. As Dueña Demo,
in Catálogo, before C1:

1. On each of these five packs, "Editar" the product, edit the pack and set "Tipo" to "Compra y venta", then
   "Guardar presentación" and "Guardar": "Jaba x12" of Cerveza Pilsen 650ml retornable, "Six-pack" of Cerveza
   Pilsen 355ml lata, "Jaba x12" of Cerveza Cusqueña 620ml retornable, "Paquete x15" of Agua Cielo 625ml, and
   "Paquete x12" of Gaseosa Inca Kola 500ml.
2. On each of these four products, "Editar", "Agregar presentación" with no barcode and no price, "Tipo" "Solo
   compra", then "Guardar presentación" and "Guardar":
   - Gaseosa Kola Real 3L: "Paquete x6", factor 6.
   - Ron Cartavio 750ml: "Caja x12", factor 12.
   - Gaseosa Guaraná 1.5L: "Paquete x6", factor 6.
   - Cerveza Pilsen 305ml: "Caja x24", factor 24.
3. "Nuevo producto" opens "Alta rápida", which asks only what a sale needs: "Código escaneado" 9990000000110,
   "Nombre" Ron Demo 1L, "Categoría" Ron, "Precio" 25.00, "Permite frío" off, then "Guardar". Then "Editar" Ron
   Demo 1L, "Agregar presentación" "Caja x6", factor 6, no barcode, no price, "Tipo" "Solo compra", then
   "Guardar presentación" and "Guardar".

Expected:
- Every save says it was saved, and the catalog lists "Ron Demo 1L" with stock 0. No stock and no price of the
  demo products changed.

### C1: Both roles see Compras, the sixth tab; the administrator gets an empty purchase

Rule: BR-115, F5, and the spec: an empty purchase is discarded without asking

1. As Dueña Demo, take a screenshot of the dark bar. Open "Compras". Take a screenshot.
2. Press "Descartar compra". Take a screenshot.

Expected:
- The tabs are, from left to right: "Venta", "Catálogo", "Caja", "Ventas", "Clientes", "Compras". The six are
  read whole, on one line, none cut or over another.
- Compras shows "Nueva compra", "Documento" with "Sin documento" selected beside "Factura", "Boleta" and "Guía de
  remisión", a "Número" field that cannot be typed in, the search field with "Escanea una unidad o escribe el
  nombre", "Escanea una unidad del primer producto que llegó.", "Total" with S/ 0.00, "Compáralo con el documento
  del proveedor.", "Descartar compra", and "Registrar compra" disabled. No authorization panel.
- Step 2: no question is asked, and the purchase is still empty, as in step 1.

### C2: The assistant sees only the panel; a wrong PIN, then the right one

Rule: BR-115, BR-117, BR-110, BR-113

1. Switch user to Asistente Demo and open "Compras". Take a screenshot.
2. In "PIN de Dueña Demo" type 12ab, then 123. Take a screenshot.
3. Type 1235 and press "Autorizar". Take a screenshot.
4. Run query A of C11 (with the script of C11 step 1).
5. Type 1234 and press "Autorizar". Take a screenshot.
6. Run query A again.

Expected:
- Step 1: the tab is there for the assistant too. It shows "Nueva compra" with "Registrar una compra necesita al
  administrador. Que escriba su PIN para autorizar esta compra.", the field "PIN de Dueña Demo" and "Autorizar",
  disabled. There is no document, no search field, no line, no total and no cost anywhere.
- Step 2: the field never holds a letter, and "Autorizar" is still disabled with three digits.
- Step 3: "PIN incorrecto. Vuelve a intentar." under the field; the panel stays. The field is empty and still has
  the keyboard: the cursor blinks in it, and digits typed at once, with no click, go into it.
- Step 4: Dueña Demo has `failed_pin_attempts` 1.
- Step 5: the purchase opens as in C1, with "Autorizada por Dueña Demo" beside "Nueva compra".
- Step 6: Dueña Demo has `failed_pin_attempts` 0.

### C3: "Cambiar usuario" asks, then discards the purchase being written

Rule: BR-115

1. As the authorized Asistente Demo, scan 7751271005017. Type 1 in "Empaques" and 6.50 in "Costo por empaque".
   Take a screenshot.
2. Open the user menu and press "Cambiar usuario". Take a screenshot. Press "Volver". Then switch user to Dueña
   Demo, pressing "Descartar", and open "Compras". Take a screenshot.
3. Switch user to Asistente Demo and open "Compras". Take a screenshot.
4. Switch user to Dueña Demo and open "Compras".

Expected:
- Step 1: a line "Gaseosa Kola Real 3L" with "Unidad (1 u.)" chosen, and "Costo por unidad: S/ 0.00 → S/ 6.50".
- Step 2 *(since 2026-12-19; until then no question was asked)*: "¿Descartar esta compra? Se pierde su línea."
  "Volver" keeps the assistant signed in and the line as it was. After "Descartar", the purchase is empty: "Escanea una unidad del primer producto que
  llegó.", "Sin documento", total S/ 0.00.
- Step 3: the authorization panel again: the authorization went with the purchase.
- Kola Real still has stock 24 in the catalog: nothing was recorded.

### C4: What a purchase cannot take adds no line

Rule: BR-03, BR-115, F5

1. As Dueña Demo, in Compras, scan 9990000000097. Take a screenshot.
2. Scan 7751271010011. Take a screenshot.
3. Empty the search field and type San Luis. Take a screenshot.
4. Empty it and type Botella. Press Enter. Take a screenshot.

Expected:
- Step 1: "El código 9990000000097 no está en el catálogo. Dalo de alta en Catálogo y vuelve a escanearlo." The
  field keeps the code, and no line is added.
- Step 2: "Agua San Luis 2.5L está desactivado. Actívalo en Catálogo para comprarlo." No line.
- Step 3: no product is listed under the field: an inactive one is not offered by name.
- Step 4: "Botella 650ml retornable" is listed while typing; Enter says "Botella 650ml retornable no tiene un
  empaque de compra. Agrégalo en Catálogo." No line.
- "Registrar compra" stays disabled throughout.

### C5: The line shows the cost before → after, from 0, and warns a price under cost

Rule: BR-61, BR-66, F5

1. Empty the search field and scan 7750182002016. Take a screenshot.
2. In "Empaque" choose "Six-pack (6 u.)". Type 4 in "Empaques" and 21.00 in "Costo por empaque". Take a
   screenshot.
3. Change the cost to 22.80. Take a screenshot.
4. Change it back to 21.00, then empty "Empaques". Take a screenshot.
5. Type 4 in "Empaques" again.

Expected:
- Step 1: a line "Cerveza Pilsen 355ml lata" with "Unidad (1 u.)" chosen: the code scanned is on a packaging
  that can be bought. Under it "Costo por unidad: S/ 0.00", with no arrow. Each value on the line has its label:
  "Producto" above the name, then "Empaque", "Empaques", "Costo por empaque", "Unidades", "Costo por unidad" and
  "Subtotal".
- Step 2: "Unidades" 24, "Costo por unidad" S/ 3.50, "Subtotal" S/ 84.00, and "Costo por unidad: S/ 0.00 →
  S/ 3.50": the product's 72 units have no cost yet, so the purchase sets it. One warning: "Six-pack: precio
  S/ 20.00, costo S/ 21.00. Se vende bajo el costo." The Unidad, at S/ 3.50, is not under it. The total is
  S/ 84.00.
- Step 3: cost per unit S/ 3.80 and "S/ 0.00 → S/ 3.80". Two warnings: "Unidad: precio S/ 3.50, costo S/ 3.80.
  Se vende bajo el costo." — the ambient price, though the chilled one would be S/ 4.00 — and "Six-pack: precio
  S/ 20.00, costo S/ 22.80. Se vende bajo el costo."
- Step 4: "Costo por unidad: S/ 0.00" alone, and no warning: the line is not complete.
- Nothing ever blocks typing.

### C6: The document's type and number

Rule: BR-119, F5

1. Press "Factura". Type F001-0001234567890123456 in "Número". Take a screenshot.
2. Replace it with ` F001-000123 `, with a space before and after.

Expected:
- Before step 1 "Número" cannot be typed in; with "Factura" it can.
- Step 1: the field holds the first 20 characters, F001-000123456789012, and shows 20/20.

### C7: A second scan, a second line, a wrong line, and leaving the tab

Rule: BR-03, F5, ADR-0038, ADR-0039, and the spec: a product added again goes to its line, the picker shows its
focus, choosing a pack goes to the packs, Enter moves along the line, and every error on a line is read whole

1. Scan 7750182002016 again. Take a screenshot.
2. Scan 7750182002016 once more. Take a screenshot.
3. Press "Quitar" on the line added in step 1.
4. Empty the search field, type Guaraná and press Enter. Take a screenshot.
5. Empty the search field, type Guaraná and press Enter again. Take a screenshot. With no click, press Enter once
   more and take a screenshot; close what opened with Esc.
6. Press "Registrar compra". Take a screenshot.
7. Press "Quitar" on the Guaraná line, and scan 7751271008018. Open the Guaraná line's "Empaque" picker and take
   a screenshot; choose "Paquete x6 (6 u.)". With no click, type 0. Press "Registrar compra".
   Take a screenshot.
8. In the Guaraná line's "Empaques" type 2 in place of the 0 and press Enter. Type 12.00, the cost, and press
   Enter. Take a screenshot.
9. Open "Venta", then "Compras" again. Take a screenshot.

Expected:
- Step 1: a second line of Cerveza Pilsen 355ml lata, with "Unidad (1 u.)": the six-pack line is another
  packaging.
- Step 2: no third line: the keyboard goes to the "Empaques" of the Unidad line.
- Step 3: that line goes; the six-pack line stays as it was.
- Step 4: a line "Gaseosa Guaraná 1.5L" with no packaging chosen.
- Step 5: no second Guaraná line: the keyboard goes to the "Empaque" of the Guaraná line, which still has no
  packaging chosen. The picker shows it with the blue focus border the text fields show when they have the
  keyboard, and the second Enter opens its list: "Unidad (1 u.)" then "Paquete x6 (6 u.)".
- Step 6: nothing is recorded. Under the Guaraná line's fields: "Elige el empaque.", "Escribe cuántos empaques
  llegaron." and "Escribe el costo del empaque.", each read whole on screen: none is cut or ends in "…". The
  Pilsen line shows no error.
- Step 7: the scan adds a Guaraná line with "Unidad (1 u.)" chosen. Its picker lists "Unidad (1 u.)" then
  "Paquete x6 (6 u.)". Choosing the pack takes the keyboard to the Guaraná line's "Empaques": the 0 typed with
  no click lands there. After "Registrar compra" nothing is recorded, and under the Guaraná line "Escribe cuántos
  empaques llegaron." (0 is not a count) and "Escribe el costo del empaque.", each read whole.
- Step 8: "Escribe cuántos empaques llegaron." goes as soon as the 2 is typed. Enter after the 2 puts the keyboard
  in the Guaraná line's "Costo por empaque", so the 12.00 lands there; Enter after the cost puts it back in the
  search field. The errors are gone, the Guaraná line shows "Costo por unidad: S/ 0.00 → S/ 2.00", and the total
  is S/ 108.00.
- Step 9: the purchase is as it was: "Factura", F001-000123, both lines and their figures.

### C8: Recording needs no cash session and moves no cash; the summary

Rule: BR-60, BR-61, BR-66, BR-73, F5

1. Open "Caja" and take a screenshot. Open "Compras".
2. Press "Registrar compra". Take a screenshot.
3. Open "Caja" and take a screenshot. Open "Compras".
4. Press "Nueva compra". Take a screenshot.

Expected:
- Steps 1 and 3: the dark bar says "Sin caja abierta", and Caja offers to open one, the same before and after.
- Step 2: "Compra registrada · S/ 108.00", then one line per product:
  - "Cerveza Pilsen 355ml lata: 72 → 96 unidades · costo por unidad S/ 0.00 → S/ 3.50"
  - "Gaseosa Guaraná 1.5L: 8 → 20 unidades · costo por unidad S/ 0.00 → S/ 2.00"
  Under "Se venden bajo el costo:", "Cerveza Pilsen 355ml lata" with "Six-pack: precio S/ 20.00, costo S/ 21.00.
  Se vende bajo el costo.". Then "Nueva compra".
- Step 4: an empty purchase, as in C1, with "Sin documento" and an empty "Número".

### C9: A second purchase is averaged with the cost on hand

Rule: BR-61, BR-66

1. Scan 7750182002016, choose "Six-pack (6 u.)", type 4 and 19.20. Take a screenshot.
2. Press "Registrar compra". Take a screenshot. Press "Nueva compra".

Expected:
- Step 1: cost per unit S/ 3.20, subtotal S/ 76.80, and "Costo por unidad: S/ 3.50 → S/ 3.44": (96 × 3.50 +
  76.80) ÷ 120. One warning: "Six-pack: precio S/ 20.00, costo S/ 20.64. Se vende bajo el costo."
- Step 2: "Compra registrada · S/ 76.80" and "Cerveza Pilsen 355ml lata: 96 → 120 unidades · costo por unidad
  S/ 3.50 → S/ 3.44", with the same warning under "Se venden bajo el costo:".

### C10: The authorized assistant records one purchase, with a free pack, and sees its summary

Rule: BR-115, BR-61

1. Switch user to Asistente Demo, open "Compras" and authorize with 1234.
2. Scan 7751271005017, choose "Paquete x6 (6 u.)", type 1 and 6.00. Press "Descartar compra". Take a screenshot.
3. Press "Volver". Then press "Descartar compra" and "Descartar". Take a screenshot.
4. Authorize with 1234 again. Press "Guía de remisión".
5. Scan 7751271005017, choose "Paquete x6 (6 u.)", type 1 and 33.00.
6. Scan 7751271005017 again, choose "Paquete x6 (6 u.)" on the new line, type 1 and 0.00. Take a screenshot.
7. Press "Registrar compra". Take a screenshot.
8. Press "Nueva compra". Take a screenshot.

Expected:
- Step 2: "¿Descartar esta compra? Se pierde su línea." with "Descartar" and "Volver".
- Step 3: "Volver" keeps the line. "Descartar" ends the purchase and its authorization: the panel shows again.
- Step 6: two lines of Kola Real with "Paquete x6 (6 u.)", kept apart. The free one shows cost per unit S/ 0.00
  and subtotal S/ 0.00. Both show "Costo por unidad: S/ 0.00 → S/ 2.75". The total is S/ 33.00.
- Step 7: "Compra registrada · S/ 33.00" and "Gaseosa Kola Real 3L: 24 → 36 unidades · costo por unidad
  S/ 0.00 → S/ 2.75". No "Se venden bajo el costo:".
- Step 8: the authorization panel, not a new purchase.

### C11: The purchase's rows, the cost and the stock in the database

Rule: BR-60, BR-61, BR-115, INV-18

1. Write the script of C13 in [`stocktake.md`](stocktake.md) to `query.ps1` in the `evidence` folder and run it
   the same way, keeping each output as a file in `evidence`. It only reads the database.
2. Query A: `SELECT name, failed_pin_attempts FROM users ORDER BY name`
3. Query B:
   `SELECT p.document_type, p.document_number, p.total, p.supplier_id, p.notes, u.name, a.name FROM purchases p JOIN users u ON u.id = p.user_id LEFT JOIN users a ON a.id = p.authorized_by_user_id ORDER BY p.occurred_at`
4. Query C:
   `SELECT (SELECT COUNT(*) FROM purchase_lines WHERE base_quantity <> packaging_quantity * applied_factor), (SELECT COUNT(*) FROM purchases p WHERE p.total <> (SELECT SUM(subtotal) FROM purchase_lines WHERE purchase_id = p.id)), (SELECT COUNT(*) FROM cash_sessions), (SELECT COUNT(*) FROM cash_movements)`
5. Query D: `SELECT name, current_stock, average_cost FROM products ORDER BY name`

Expected, when run here, after C10:
- Query A: Asistente Demo 0, Dueña Demo 0.
- Query B, three rows in this order:
  - `invoice | F001-000123 | 10800 | NULL | NULL | Dueña Demo | NULL`
  - `none | NULL | 7680 | NULL | NULL | Dueña Demo | NULL`
  - `delivery_note | NULL | 3300 | NULL | NULL | Asistente Demo | Dueña Demo`
- Query C: `0 | 0 | 0 | 0`.
- Query D: Cerveza Pilsen 355ml lata 120 and 344, Gaseosa Guaraná 1.5L 20 and 200, Gaseosa Kola Real 3L 36 and
  275. Every other product has its starting stock and cost 0.

### C12: Ten products in packs, timed

Rule: Phase 4's first exit criterion, BR-61, BR-60, BR-32, F5

A person runs this case at the keyboard, with a scanner if there is one: the time it measures is hers. Driven by
the `verify` skill it proves only that every step can be done, and its time does not count.

1. Switch user to Dueña Demo and open "Compras". Take the screenshot `t0`.
2. For each row below, in order: scan the code; if "Empaque" does not show the pack, choose it; type the packs in
   "Empaques", Enter, the cost in "Costo por empaque", Enter.

   | Code | Product | Pack | Packs | Cost per pack |
   |---|---|---|---|---|
   | 7750182001019 | Cerveza Pilsen 650ml retornable | Jaba x12 | 2 | 42.00 |
   | 7750182002016 | Cerveza Pilsen 355ml lata | Six-pack | 2 | 19.20 |
   | 7750182003013 | Cerveza Cusqueña 620ml retornable | Jaba x12 | 2 | 51.00 |
   | 7751271004010 | Agua Cielo 625ml | Paquete x15 | 2 | 15.00 |
   | 7751271005017 | Gaseosa Kola Real 3L | Paquete x6 | 1 | 30.00 |
   | 7751271006014 | Gaseosa Inca Kola 500ml | Paquete x12 | 2 | 24.00 |
   | 7751271007011 | Ron Cartavio 750ml | Caja x12 | 1 | 264.00 |
   | 7751271008018 | Gaseosa Guaraná 1.5L | Paquete x6 | 2 | 21.00 |
   | 7750182009015 | Cerveza Pilsen 305ml | Caja x24 | 1 | 60.00 |
   | 9990000000110 | Ron Demo 1L | Caja x6 | 1 | 90.00 |

3. Press "Registrar compra" and take the screenshot `t1` at once.
4. Run query D of C11, and query 2 of C13 in `stocktake.md`.

Expected:
- `t1` was taken **less than 10 minutes** after `t0`, by the two files' times. Write both times down.
- After each pack chosen on a picker, the keyboard is in that line's "Empaques", so the packs need no click.
- After each Enter on the packs, the keyboard is in that line's "Costo por empaque"; after each Enter on a cost,
  it is back in the search field for the next scan.
- Before recording the total is S/ 788.40.
- `t1` shows "Compra registrada · S/ 788.40" and ten products, one line each:
  - Cerveza Pilsen 650ml retornable: 96 → 120, S/ 0.00 → S/ 3.50
  - Cerveza Pilsen 355ml lata: 120 → 132, S/ 3.44 → S/ 3.42
  - Cerveza Cusqueña 620ml retornable: 48 → 72, S/ 0.00 → S/ 4.25
  - Agua Cielo 625ml: 60 → 90, S/ 0.00 → S/ 1.00
  - Gaseosa Kola Real 3L: 36 → 42, S/ 2.75 → S/ 3.07
  - Gaseosa Inca Kola 500ml: 48 → 72, S/ 0.00 → S/ 2.00
  - Ron Cartavio 750ml: 12 → 24, S/ 0.00 → S/ 22.00
  - Gaseosa Guaraná 1.5L: 20 → 32, S/ 2.00 → S/ 2.56
  - Cerveza Pilsen 305ml: 0 → 24, S/ 0.00 → S/ 2.50
  - Ron Demo 1L: 0 → 6, S/ 0.00 → S/ 15.00
- Under "Se venden bajo el costo:" only "Cerveza Pilsen 355ml lata" with "Six-pack: precio S/ 20.00, costo
  S/ 20.52. Se vende bajo el costo."
- Before recording, "Envases entregados al proveedor" shows two rows, in this order: "Botella 650ml retornable",
  "Llegaron: 48", and "Jaba plástica x12", "Llegaron: 4", each "Entregados" with the same number, untouched.
- `t1` also shows, after the products, "Envases entregados" with "Botella 650ml retornable: 240 → 192 vacíos" and
  "Jaba plástica x12: 20 → 16 vacíos": the distributor took the empties of the four jabas.
- Query D shows the same stocks and costs, in céntimos: "Botella 650ml retornable" 192 and "Jaba plástica x12" 16,
  with cost 0. Query 2 of C13 returns no rows.
  *Until 2026-12-17 this read "Query D shows the same stocks and costs, in céntimos. "Botella 650ml retornable"
  still has 240 and "Jaba plástica x12" 20: the two jabas brought in their contents only." A purchase now hands the
  empties to the supplier, all of them unless she writes otherwise (BR-32).*

## Not covered

- A barcode on more than one packaging: the catalog does not let one be saved twice. A unit test covers it.
- Digits typed before a scan, and `6*`, which are part of the search here: widget tests cover them.
- Waiting after five wrong PINs, and the text that says how long: the sign-in's QA and a test against a real
  database cover the PIN check the panel shares.
- A packaging changed or no longer bought while the purchase is written, which refuses the whole purchase: one
  window and one user cannot change the catalog in the middle of a purchase. A test against a real database
  covers it.
- A purchase whose packs or cost pass the caps ("Hasta 999,999.", "El subtotal pasa de S/ 999,999.99.", "El total
  pasa de S/ 999,999.99."): the fields stop at their length first. Unit tests cover them.
- Compras failing to read the catalog ("No se pudo leer el catálogo. Sal de Compras y vuelve a entrar."): the app
  cannot be made to fail from outside. A bloc test covers it.
- The use case refusing an assistant with no authorization, or one whose administrator was deactivated: no screen
  leads there. A unit test covers it.
- A real barcode reader, other display scaling and a larger Windows text size.

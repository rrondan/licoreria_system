# QA cases: stocktake

Rules: BR-65, BR-64, BR-01, BR-23, BR-110, BR-113 and BR-114 (`docs/domain/02-business-rules.md`), INV-18 and
INV-19 (`docs/domain/04-invariants.md`), flow F8 "Stocktake" (`docs/product/03-operational-flows.md`), and the
dialog errors of ADR-0039.
Data: the demo catalog and users (`docs/domain/03-test-data.md`). The cases start from: "Gaseosa Guaraná 1.5L"
(barcode 7751271008018) stock 8, reorder level 24; "Cerveza Pilsen 305ml" (7750182009015) stock 0, reorder
level 0, no stock movement; "Botella 650ml retornable" stock 240; "Agua San Luis 2.5L" inactive. "Por
reponer" lists two products: the Guaraná and the Pilsen 305ml.

Each run needs a new, empty data folder, started as the project's
[`verify` skill](../../.claude/skills/verify/SKILL.md) says, with `VROOT` = the `app` folder of the run.

Users: Dueña Demo, PIN 1234 (administrator); Asistente Demo, PIN 5678 (assistant). Both exist only in the demo
data.

Before the first case the window is already sized so the app draws at 1366×768; do not resize it. Sign in as
Dueña Demo and open the cash session with S/ 50.00. The cases run in order, and each one starts where the one
before left the app. A notice or a "Guardado" message may cover buttons for a few seconds: wait for it to go.

Keys the driver accepts: `key~enter`, `key~numpad enter`, `key~escape`. The text a command answers with leaves
out what cannot be tapped; use a screenshot to show what is on screen.

To "select" a product: in the catalog type its barcode (or name) in the search field and, for a barcode, press
Enter. To "count N": press "Contar" in the pane, type N in "Unidades contadas", then confirm as the case says.

### C1: The administrator gets "Contar" on an active product, and the dialog shows its stock in units

Rule: BR-110, BR-01, F8

1. As Dueña Demo, open the catalog and select the Guaraná. Take a screenshot.
2. Press "Contar". Take a screenshot.

Expected:
- The pane's buttons are in two rows, from left to right: above, "Contar" and "Registrar salida"; below,
  "Editar", filled and wide, and "Desactivar". The four are read whole, each on one line, none cut or over
  another.
- The dialog is titled "Contar stock" and says "Gaseosa Guaraná 1.5L · Stock actual: 8 unidades".
- It has the field "Unidades contadas", empty, and the buttons "Cancelar" and "Guardar". No difference is
  shown, and nothing mentions packs.

### C2: The difference follows what she types, and leaving saves nothing

Rule: BR-65, F8

1. In the dialog of C1, type 30. Take a screenshot.
2. Replace it with 3, then with 8, then empty the field. Note the dialog after each.
3. Try to type -5, then 2.5.
4. Type 30 and press "Cancelar".
5. Press "Contar" again, type 30 and press Esc.

Expected:
- 30 shows "Diferencia: +22"; 3 shows "Diferencia: -5"; 8 shows "Sin diferencia"; the empty field shows no
  difference.
- The field never holds a minus sign or a decimal point.
- After steps 4 and 5 the dialog is closed, the Guaraná still has stock 8 and no notice speaks of stock.

### C3: An empty count and one over the limit are refused under the field

Rule: BR-65; ADR-0039

1. Press "Contar" on the Guaraná and press "Guardar" with the field empty. Take a screenshot.
2. Type 100000 and press "Guardar". Take a screenshot.
3. Press Esc.

Expected:
- Step 1: the dialog stays open with "Escribe cuántas unidades hay, de 0 a 99,999." under the field.
- Step 2: the same message, no difference shown, and the dialog stays open. If the field does not accept six
  digits, record what it holds.
- The stock is still 8.

### C4: Counting more saves and takes the product out of "Por reponer"

Rule: BR-65, BR-64

1. Count 30 on the Guaraná and press "Guardar". Take a screenshot at once.

Expected:
- The dialog closes and the catalog says "Stock de Gaseosa Guaraná 1.5L: 30 unidades.".
- The table and the pane show 30, with no reload.
- The chip says "Por reponer · 1".

### C5: Counting less, saved with Enter, brings it back

Rule: BR-65, BR-64

1. Count 10 on the Guaraná and press Enter. Take a screenshot.

Expected:
- The dialog closes, the notice says "Stock de Gaseosa Guaraná 1.5L: 10 unidades.", and table and pane show 10.
- The chip says "Por reponer · 2".

### C6: Under the "Por reponer" filter, the reorder level itself is still in and one more is out

Rule: BR-64

1. Empty the search, press "Por reponer · 2" and select the Guaraná.
2. Count 24 and press "Guardar". Take a screenshot.
3. Count 25 and press the numpad's Enter (`key~numpad enter`). Take a screenshot.
4. Press "Todas".

Expected:
- After step 2 the Guaraná is still listed with 24, still selected, and the chip says "· 2".
- After step 3 the Guaraná is not in the list, the chip says "· 1", and the pane shows "Cerveza Pilsen 305ml",
  the product selected in the list.

### C7: A first count with no difference records nothing; the next one is saved

Rule: BR-65

1. Empty the search and select the Pilsen 305ml. Count 0 and press "Guardar". Take a screenshot.
2. Count 12 and press "Guardar".

Expected:
- Step 1: the dialog shows "Sin diferencia", closes on "Guardar", and the notice says "Sin diferencia: Cerveza
  Pilsen 305ml sigue con 0 unidades.".
- Step 2: the notice says "Stock de Cerveza Pilsen 305ml: 12 unidades.", the stock shows 12 and the chip says
  "Por reponer · 0".

### C8: The same count again says there is no difference

Rule: BR-65

1. Count 12 on the Pilsen 305ml and press "Guardar".

Expected:
- The notice says "Sin diferencia: Cerveza Pilsen 305ml sigue con 12 unidades.", and the stock stays 12.

### C9: A returnable can be counted

Rule: BR-65

1. Select "Botella 650ml retornable", count 235 and press "Guardar".

Expected:
- Before saving, the dialog says "Stock actual: 240 unidades" and "Diferencia: -5".
- The notice says "Stock de Botella 650ml retornable: 235 unidades.".

### C10: The assistant has no "Contar", and sells a new product below zero

Rule: BR-110, BR-113, BR-23, BR-114

1. Switch user to Asistente Demo. Open the catalog and select the Guaraná. Take a screenshot.
2. On the sales screen type the barcode 9990000000059, press Enter twice and save the quick add with name
   "Nuevo Contado", category Ron, price S/ 6.00, no "Permite frío". Leave the line with quantity 5 and charge
   the sale in cash with the exact amount.
3. Open the catalog and select "Nuevo Contado".

Expected:
- The pane has no "Contar" button on either product, and no "Editar".
- The sale is recorded with S/ 30.00.
- "Nuevo Contado" has stock -5 and says "Por revisar", and the chips say "Por reponer · 1" and "Por revisar · 1".

### C11: Counting from a negative stock, and the pending mark stays

Rule: BR-65, BR-23, BR-114

1. Switch user to Dueña Demo, open the catalog and select "Nuevo Contado". Press "Contar", type 20 and take a
   screenshot. Press "Guardar".

Expected:
- The dialog says "Stock actual: -5 unidades" and "Diferencia: +25".
- The notice says "Stock de Nuevo Contado: 20 unidades." and the stock shows 20.
- "Nuevo Contado" still says "Por revisar", the chip still says "Por revisar · 1", and "Por reponer" says "· 0".

### C12: An inactive product has no "Contar"

Rule: F8

1. Press "Inactivos" and select "Agua San Luis 2.5L". Take a screenshot.

Expected:
- The pane has no "Contar" button.

### C13: The movements are the right type, and they add up to the stock

Rule: BR-65, INV-18, INV-19

1. Write the script below to `query.ps1` in the `evidence` folder. The database is
   `app/data/LicoreriaSystem/licoreria.sqlite` in the run folder; the script only reads it. Run it with
   `powershell -NoProfile -ExecutionPolicy Bypass -File query.ps1 -Db <absolute path> -Sql "<query>"`, and
   keep each output as a file in `evidence`.

```powershell
param([string]$Db, [string]$Sql)
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
using System.Text;
public static class Lite {
  const string D = "winsqlite3.dll";
  [DllImport(D)] public static extern int sqlite3_open_v2(byte[] f, out IntPtr db, int flags, IntPtr vfs);
  [DllImport(D)] public static extern int sqlite3_prepare_v2(IntPtr db, byte[] sql, int n, out IntPtr st, IntPtr tail);
  [DllImport(D)] public static extern int sqlite3_step(IntPtr st);
  [DllImport(D)] public static extern int sqlite3_column_count(IntPtr st);
  [DllImport(D)] public static extern IntPtr sqlite3_column_text16(IntPtr st, int i);
  [DllImport(D)] public static extern int sqlite3_finalize(IntPtr st);
  [DllImport(D)] public static extern int sqlite3_close(IntPtr db);
}
'@
function Get-Bytes($s) { [Text.Encoding]::UTF8.GetBytes($s + [char]0) }
$h = [IntPtr]::Zero; $st = [IntPtr]::Zero
if ([Lite]::sqlite3_open_v2((Get-Bytes $Db), [ref]$h, 1, [IntPtr]::Zero) -ne 0) { throw "cannot open $Db" }
if ([Lite]::sqlite3_prepare_v2($h, (Get-Bytes $Sql), -1, [ref]$st, [IntPtr]::Zero) -ne 0) { throw "bad query" }
while (($rc = [Lite]::sqlite3_step($st)) -eq 100) {
  $row = for ($i = 0; $i -lt [Lite]::sqlite3_column_count($st); $i++) {
    $p = [Lite]::sqlite3_column_text16($st, $i)
    if ($p -eq [IntPtr]::Zero) { 'NULL' } else { [Runtime.InteropServices.Marshal]::PtrToStringUni($p) }
  }
  $row -join ' | '
}
if ($rc -ne 101) { throw "query failed with code $rc" }
[void][Lite]::sqlite3_finalize($st); [void][Lite]::sqlite3_close($h)
```

2. Query 1:
   `SELECT p.name, m.type, m.base_quantity, m.reason, m.packaging_id, m.packaging_quantity, m.base_unit_cost, m.reference_type, m.reference_id FROM stock_movements m JOIN products p ON p.id = m.product_id WHERE p.name LIKE 'Gaseosa Guaran%' OR p.name IN ('Cerveza Pilsen 305ml', 'Botella 650ml retornable', 'Nuevo Contado') ORDER BY p.name, m.rowid`
3. Query 2:
   `SELECT p.name, p.current_stock, COALESCE(SUM(m.base_quantity), 0) FROM products p LEFT JOIN stock_movements m ON m.product_id = p.id AND m.deleted_at IS NULL GROUP BY p.id HAVING p.current_stock <> COALESCE(SUM(m.base_quantity), 0)`

Expected:
- Query 1, per product, in this order:
  - Gaseosa Guaraná 1.5L: `opening_stock` 8; `adjustment` 22; `adjustment` -20; `adjustment` 14; `adjustment` 1.
  - Cerveza Pilsen 305ml: only `opening_stock` 12.
  - Botella 650ml retornable: `opening_stock` 240; `adjustment` -5.
  - Nuevo Contado: `sale` -5; `opening_stock` 25.
- Every `adjustment` has reason `stocktake` and every `opening_stock` has reason NULL. In both, the five
  columns after the reason are NULL.
- Query 2 returns no rows.

## Not covered

- A save that fails (the dialog must stay open with the error above its buttons): the app cannot be made to fail
  from outside. Widget tests cover it.
- The use case refusing an assistant who reaches the dialog anyway: no screen leads there. A use case test covers
  it.
- A sale recorded while the dialog is open (the difference is taken from the stock at the moment of saving): one
  window and one user cannot do both. A database test covers it.
- A returnable with stock and no opening stock, whose first count is negative: the demo returnables already have
  an opening stock. A database test covers it.
- A real barcode reader, other display scaling and a larger Windows text size.
- No rule says where the focus goes when the dialog closes, so whether the next scan reaches the search field is
  not judged.

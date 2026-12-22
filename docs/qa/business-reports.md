# QA cases: the business reports

Rules: BR-100 to BR-104, with BR-10, BR-11, BR-18, BR-22, BR-24, BR-61 to BR-63, BR-110 and BR-113
(`docs/domain/02-business-rules.md`), ADR-0030, ADR-0031 and the spec `docs/specs/business-reports.md`. These cases
cover the four sections and the CSV files.

Data: the demo data and its history (`docs/domain/03-test-data.md`, "Seeded history"): 200 sales over the 45 business
days before today, and today's cash session open with nothing sold. So the cases about past figures use the previous
week or month.

Each run needs a new, empty data folder, started as the project's [`verify` skill](../../.claude/skills/verify/SKILL.md)
says, with `SEED=history` in place of `SEED=demo` and `VROOT` = the `app` folder of the run. Users: Dueña Demo, PIN
1234 (administrator); Asistente Demo, PIN 5678 (assistant).

The queries below run on the run's own database, `VROOT/data/LicoreriaSystem/licoreria.sqlite`, opened read-only with
any SQLite client, such as `node:sqlite` of Node 22 with `readOnly: true`. Amounts in it are in céntimos. They take the
cutoff hour of the demo store, 05:00.

The CSV files go to `VROOT/data/LicoreriaSystem/reports`, never to the real `Documents`. "Abrir carpeta" opens that
folder on the desktop. In Excel, save nothing and close only the files opened by the run.

The arrows "Anterior" and "Siguiente" have only an icon, so the driver does not find them by name: reach them with
`key~tab` and press them with `key~enter`.

### C1: Each period and section shows the same sales

Rule: BR-101, BR-103

1. As Dueña Demo, open "Reportes" from the user menu. Press "Semana", then "Anterior". Take a screenshot.
2. Run the query below with the Monday and the Sunday of that week.
3. Press "Día" and go back to one of the days of that week. Take a screenshot.
4. Press "Productos" and take a screenshot.
5. Press "Resumen", "Mes" and go to the previous month. Take a screenshot.
6. Press "Pagos y horas", then "Anuladas y salidas". Take a screenshot of each.
7. Press "Exportar CSV" and open the nine files in a spreadsheet.

```sql
SELECT COUNT(DISTINCT s.id) AS sales, SUM(l.subtotal) AS sold
FROM sales s JOIN sale_lines l ON l.sale_id = s.id
WHERE s.status = 'completed' AND l.is_returnable_line = 0
  AND date(s.occurred_at / 1000, 'unixepoch', 'localtime', '-5 hours') BETWEEN '<first day>' AND '<last day>';
```

Expected:
- Step 1: "Vendido" and "Ventas" are the sums of those columns of "Por día".
- Step 2: the same "Ventas" and "Vendido" as the screen.
- Step 3: the day's "Ventas", "Vendido" and "Ganancia bruta" are those of its row in step 1. No "Por día".
- Step 4: "Más vendidos" is ordered by units, most first. "Sin movimiento en 30 días" does not depend on the period.
- Step 5: "Por día" has one row for each day of the month, at 0 and "—" on a day with no sales. If part of the month
  sold before its products had a cost, the line "… vendidos sin costo conocido no entran en la ganancia." shows.
- Step 6: the "Total" of "Por método de pago" is "Vendido" plus "Depósitos cobrados" of "Resumen". The "Ventas" of
  "Por hora" add up to those of "Resumen", and 00:00 comes after the hours of the evening. The totals of "Salidas sin
  venta" are the sums of its rows by type.
- Step 7: each file has the rows and the figures of its table on the screen, in the same order.

### C2: A sale after midnight counts in the day before

Rule: BR-10, BR-11, ADR-0030

1. Run the query below. It gives the latest sale of the history made after midnight.
2. In "Reportes", go in "Día" to the day before its date, then to its date.

```sql
SELECT datetime(occurred_at / 1000, 'unixepoch', 'localtime') AS at, total
FROM sales
WHERE status = 'completed' AND time(occurred_at / 1000, 'unixepoch', 'localtime') < '05:00'
ORDER BY occurred_at DESC LIMIT 1;
```

Expected:
- The sale is among those of the day before its date, not of its date: C1's query, with that one day as both bounds,
  gives the "Ventas" and "Vendido" of each of the two days.
- "Por hora" of the day before has the hour of the sale, in its last rows.

### C3: A sale and its void move the figures

Rule: BR-24, BR-102, ADR-0022

1. In "Reportes", "Día" on today, note the figures: they are 0 and "—".
2. In "Venta", sell one unit of any product. Go back to "Reportes".
3. In "Ventas", void that sale with a reason. Go back to "Reportes", and look also at "Pagos y horas" and "Anuladas y
   salidas".

Expected:
- Step 2: "Ventas" is 1 and "Vendido" is what was sold, with nothing pressed to reload. "Más vendidos" shows the
  product.
- Step 3: the figures are those of step 1, and "Más vendidos" says "No hay ventas en este periodo.". The five methods
  are at S/ 0.00. "Ventas anuladas" shows the sale with its number, date and time, total, reason and "Dueña Demo".

### C4: The assistant has no "Reportes"

Rule: BR-110, BR-113

1. Sign in as Asistente Demo and open the user menu. Take a screenshot.

Expected:
- There is no "Reportes".

### C5: Exporting again, and with a file open

Rule: BR-101

1. In "Reportes", on the previous week, press "Exportar CSV" twice. Take a screenshot.
2. Press "Abrir carpeta".
3. Open the file `productos_…` of that week in Excel and leave it open. Press "Exportar CSV". Take a screenshot.
4. Close it in Excel and press "Exportar CSV" again.
5. Press "Anterior".

Expected:
- Step 1: "Se guardó en …" with the full path of the folder, and "Abrir carpeta". That week has nine files, not eighteen.
- Step 2: the folder opens, with the nine files and no `exporting.tmp`.
- Step 3: in place of the notice, "No se pudo guardar productos_….csv. Ciérralo si está abierto y vuelve a
  intentarlo.", with the whole name of the file. The report stays on the screen, and the file open is as it was.
- Step 4: "Se guardó en …" again, with no error.
- Step 5: the notice is gone.

### C6: The files in Excel, with Windows in Spanish (Peru)

Rule: BR-101

It needs a PC with Excel and Windows in Spanish (Peru).

1. Export the previous month. In its folder, open each file with a double click.

Expected:
- Each column is apart, and the headers and names keep their accents: "Día", "Método", "Cerveza Cusqueña 620ml
  retornable".
- The amounts are numbers: selecting some of them shows their sum.

### C7: An external withdrawal paid in cash

Rule: BR-63, BR-104

1. In "Reportes", "Día" on today, "Anuladas y salidas", note the four totals: they are S/ 0.00.
2. In "Catálogo", record a "Salida externa" of 2 units of a product that has a cost, with a reason and S/ 5.00 in
   "Cobrado en efectivo". Go back to "Reportes". Take a screenshot.

Expected:
- "Salidas sin venta" shows it with its date and time, "Salida externa", the product, 2 units, its cost and its reason.
- "Costo de salidas externas" is that cost, and "Cobrado en efectivo" is S/ 5.00. The other two stay at S/ 0.00.
- In "Resumen", "Vendido" does not change.

### C8: The figures of a month are what the rules say

Rule: BR-18, BR-22, BR-61, BR-101, BR-103

1. As Dueña Demo, in "Reportes", "Mes" on the previous month, "Resumen". Take a screenshot.
2. Press "Pagos y horas". Take a screenshot of each table.
3. Run the three queries below with the first and the last day of that month.

```sql
SELECT SUM(CASE WHEN l.is_returnable_line = 0 AND l.base_unit_cost > 0
             THEN l.subtotal - l.base_unit_cost * l.base_quantity END) AS profit,
  SUM(CASE WHEN l.is_returnable_line = 0 AND l.base_unit_cost > 0 THEN l.subtotal END) AS sold_with_cost,
  SUM(CASE WHEN l.is_returnable_line = 0 AND l.base_unit_cost = 0 THEN l.subtotal ELSE 0 END) AS sold_without_cost,
  SUM(CASE WHEN l.is_returnable_line = 0 AND l.is_chilled = 1
        THEN l.applied_chilled_surcharge * l.packaging_quantity ELSE 0 END) AS chilled,
  SUM(CASE WHEN l.is_returnable_line = 1 THEN l.subtotal ELSE 0 END) AS deposits
FROM sales s JOIN sale_lines l ON l.sale_id = s.id
WHERE s.status = 'completed'
  AND date(s.occurred_at / 1000, 'unixepoch', 'localtime', '-5 hours') BETWEEN '<first day>' AND '<last day>';

SELECT p.method, SUM(p.amount) AS amount
FROM sales s JOIN sale_payments p ON p.sale_id = s.id
WHERE s.status = 'completed'
  AND date(s.occurred_at / 1000, 'unixepoch', 'localtime', '-5 hours') BETWEEN '<first day>' AND '<last day>'
GROUP BY p.method;

SELECT strftime('%H:00', s.occurred_at / 1000, 'unixepoch', 'localtime') AS hour,
  COUNT(DISTINCT s.id) AS sales, SUM(CASE WHEN l.is_returnable_line = 0 THEN l.subtotal ELSE 0 END) AS sold
FROM sales s JOIN sale_lines l ON l.sale_id = s.id
WHERE s.status = 'completed'
  AND date(s.occurred_at / 1000, 'unixepoch', 'localtime', '-5 hours') BETWEEN '<first day>' AND '<last day>'
GROUP BY hour;
```

Expected:
- "Ganancia bruta", "Por frío" and "Depósitos cobrados" are `profit`, `chilled` and `deposits`.
- "Margen" is `profit` ÷ `sold_with_cost`, as a whole percent, a half rounded away from zero.
- The line under the figures says `sold_without_cost`. If that is 0, there is no line.
- "Por método de pago" lists Efectivo (`cash`), Yape, Plin, Tarjeta (`card`) and Fiado (`tab`) with those amounts,
  S/ 0.00 for a method the query does not give.
- "Por hora" has the hours of the query and no other, with those figures, from 05:00 on; 00:00 and 01:00 come last.

### C9: The products of a month, and the ones that do not move

Rule: BR-100, BR-101

1. In "Reportes", "Mes" on the previous month, press "Productos". Take a screenshot of each table.
2. Run the two queries below, the first one with the first and the last day of that month.

```sql
SELECT l.product_id, MAX(l.product_name) AS name, SUM(l.base_quantity) AS units, SUM(l.subtotal) AS sold,
  SUM(CASE WHEN l.base_unit_cost > 0 THEN l.subtotal - l.base_unit_cost * l.base_quantity END) AS profit
FROM sales s JOIN sale_lines l ON l.sale_id = s.id
WHERE s.status = 'completed' AND l.is_returnable_line = 0
  AND date(s.occurred_at / 1000, 'unixepoch', 'localtime', '-5 hours') BETWEEN '<first day>' AND '<last day>'
GROUP BY l.product_id ORDER BY units DESC, name;

SELECT * FROM (
  SELECT p.name, p.current_stock,
    (SELECT MAX(date(s.occurred_at / 1000, 'unixepoch', 'localtime', '-5 hours'))
     FROM sales s JOIN sale_lines l ON l.sale_id = s.id
     WHERE l.product_id = p.id AND l.is_returnable_line = 0 AND s.status = 'completed') AS last_sale
  FROM products p
  WHERE p.is_active = 1 AND p.is_returnable = 0 AND p.deleted_at IS NULL)
WHERE last_sale IS NULL OR last_sale < date('now', 'localtime', '-5 hours', '-29 days')
ORDER BY current_stock DESC, name;
```

Expected:
- "Más vendidos" has the rows of the first query, in its order, with its units, "Vendido" and "Ganancia". An empty
  `profit` reads "—". "Botella 650ml retornable" and "Jaba plástica x12" are not there.
- "Sin movimiento en 30 días" has the rows of the second query, in its order, with its stock and the day of the last
  sale. An empty `last_sale` reads "Nunca se vendió".

### C10: The voided sales and the exits of a month

Rule: BR-62, BR-63, BR-102, BR-104

1. In "Reportes", "Mes" on the previous month, press "Anuladas y salidas". Take a screenshot of each table.
2. Run the three queries below with the first and the last day of that month.

```sql
SELECT s.receipt_number, datetime(s.occurred_at / 1000, 'unixepoch', 'localtime') AS at, s.total, s.void_reason, u.name
FROM sales s JOIN users u ON u.id = s.voided_by_user_id
WHERE s.status = 'voided'
  AND date(s.occurred_at / 1000, 'unixepoch', 'localtime', '-5 hours') BETWEEN '<first day>' AND '<last day>'
ORDER BY s.occurred_at DESC;

SELECT datetime(m.occurred_at / 1000, 'unixepoch', 'localtime') AS at, m.type, p.name, -m.base_quantity AS units,
  -m.base_quantity * m.base_unit_cost AS cost, m.reason
FROM stock_movements m JOIN products p ON p.id = m.product_id
WHERE m.type IN ('shrinkage', 'own_use', 'external_withdrawal')
  AND date(m.occurred_at / 1000, 'unixepoch', 'localtime', '-5 hours') BETWEEN '<first day>' AND '<last day>'
ORDER BY m.occurred_at DESC;

SELECT COALESCE(SUM(amount), 0) AS cash FROM cash_movements
WHERE type = 'external_withdrawal'
  AND date(occurred_at / 1000, 'unixepoch', 'localtime', '-5 hours') BETWEEN '<first day>' AND '<last day>';
```

Expected:
- "Ventas anuladas" has the rows of the first query, in its order: number, the clock's date and time, total, reason
  and who voided it.
- "Salidas sin venta" has the rows of the second one, in its order, with "Merma" (`shrinkage`), "Autoconsumo"
  (`own_use`) or "Salida externa" (`external_withdrawal`). Units and cost are positive, and a cost of 0 reads "Sin
  costo".
- The three costs above are the sums of `cost` by type, and "Cobrado en efectivo" is `cash`.

### C11: Shrinkage and own use of today, with no cost and with a long reason

Rule: BR-61, BR-62, BR-65, BR-104

It goes after C7. "The long reason" is this text, of 200 characters:
`Se rompieron al bajar la caja del estante alto de la izquierda, junto a la puerta, porque el piso estaba mojado y la escalera se movió; se limpió todo y se avisó a la dueña ese mismo día por la tarde.`

1. Run the first query below. Choose A, a product with a cost, and B, one with `average_cost` 0.
2. In "Catálogo", record a "Merma" of 3 units of A with the long reason, and an "Autoconsumo" of 1 unit of B with the
   reason `=1+1; "prueba"`.
3. Press "Contar" on A and save one unit fewer than its stock.
4. In "Reportes", "Día" on today, "Anuladas y salidas". Take a screenshot.
5. Press "Exportar CSV" and read the `salidas` and `salidas-totales` files of today as text.

```sql
SELECT name, current_stock, average_cost FROM products WHERE is_active = 1 ORDER BY name;
```

Expected:
- Step 4: the two exits are above the one of C7, the "Autoconsumo" first. The "Merma" costs 3 × the `average_cost` of
  A and its reason is on one line, cut with "…". The "Autoconsumo" reads "Sin costo". The count is not listed.
- Step 4: "Costo de mermas" is the cost of the "Merma", "Costo de autoconsumo" is S/ 0.00, and the other two are as C7
  left them.
- Step 5: the long reason is whole. The cost of the "Autoconsumo" is empty, and its reason is `"'=1+1; ""prueba"""`.
  The totals are those of the screen, as `1234.50`, with no "S/".

### C12: The limits of a period, and what is kept on leaving

Rule: BR-10, BR-101, spec R2, R16 and R18

1. In "Reportes", press "Semana" and go to the current one. Take a screenshot. Try to press "Siguiente".
2. The same with "Mes".
3. Press "Anterior", then "Productos", then "Exportar CSV". Take a screenshot.
4. Open the tab "Venta" and go back to "Reportes" through the tab "Catálogo" or the user menu. Take a screenshot.

Expected:
- Step 1: the label is "Del … al …", from the Monday to the Sunday of this week, also when it has not ended. "Por día"
  has one row for each day from Monday to today. "Siguiente" is disabled: nothing changes.
- Step 2: the label is the month and the year, such as "diciembre 2026". "Por día" goes from the 1st to today.
  "Siguiente" is disabled.
- Step 3: the notice with the folder shows.
- Step 4: it is still the previous month, in "Productos", and the notice is gone.

## Not covered

- The tooltip with the whole reason, and "Abrir carpeta" failing: the driver has no pointer to hover with, and no
  screen makes the folder fail. Widget tests cover them; the owner can check the tooltip by hand.
- A full disk, and "Exportar CSV" disabled while it writes: it lasts too little to see. Tests cover them.
- The period moving to a new business day, and another cutoff hour: they need the clock to pass the cutoff, or a store
  with no session yet. Tests cover them.
- A product renamed between two sales of a period, and a sale at a loss: tests against a real database cover them.

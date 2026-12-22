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
any SQLite browser. Amounts in it are in céntimos. They take the cutoff hour of the demo store, 05:00.

The CSV files go to `VROOT/data/LicoreriaSystem/reports`, never to the real `Documents`. "Abrir carpeta" opens that
folder on the desktop.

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

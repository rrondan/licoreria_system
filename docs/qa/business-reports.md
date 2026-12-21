# QA cases: the business reports

Rules: BR-100 to BR-103, with BR-10, BR-11, BR-18, BR-24, BR-61, BR-110 and BR-113
(`docs/domain/02-business-rules.md`), ADR-0030 and the spec `docs/specs/business-reports.md`. These cases cover
"Resumen" and "Productos".

Data: the demo data and its history (`docs/domain/03-test-data.md`, "Seeded history"): 200 sales over the 45 business
days before today, and today's cash session open with nothing sold. So the cases about past figures use the previous
week or month.

Each run needs a new, empty data folder, started as the project's [`verify` skill](../../.claude/skills/verify/SKILL.md)
says, with `SEED=history` in place of `SEED=demo` and `VROOT` = the `app` folder of the run. Users: Dueña Demo, PIN
1234 (administrator); Asistente Demo, PIN 5678 (assistant).

The queries below run on the run's own database, `VROOT/data/LicoreriaSystem/licoreria.sqlite`, opened read-only with
any SQLite browser. Amounts in it are in céntimos. They take the cutoff hour of the demo store, 05:00.

### C1: Each period and section shows the same sales

Rule: BR-101, BR-103

1. As Dueña Demo, open "Reportes" from the user menu. Press "Semana", then "Anterior". Take a screenshot.
2. Run the query below with the Monday and the Sunday of that week.
3. Press "Día" and go back to one of the days of that week. Take a screenshot.
4. Press "Productos" and take a screenshot.
5. Press "Resumen", "Mes" and go to the previous month. Take a screenshot.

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

### C3: A sale and its void move the figures

Rule: BR-24, BR-102, ADR-0022

1. In "Reportes", "Día" on today, note the figures: they are 0 and "—".
2. In "Venta", sell one unit of any product. Go back to "Reportes".
3. In "Ventas", void that sale with a reason. Go back to "Reportes".

Expected:
- Step 2: "Ventas" is 1 and "Vendido" is what was sold, with nothing pressed to reload. "Más vendidos" shows the
  product.
- Step 3: the figures are those of step 1, and "Más vendidos" says "No hay ventas en este periodo.".

### C4: The assistant has no "Reportes"

Rule: BR-110, BR-113

1. Sign in as Asistente Demo and open the user menu. Take a screenshot.

Expected:
- There is no "Reportes".

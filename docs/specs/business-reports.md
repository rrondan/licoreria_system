# Spec: the business reports, without the NRUS indicator

- **Status:** approved by Richard Rondán on 2026-12-21; amended for the second pull request, approved by the owner on 2026-12-21
- **Rules:** BR-01, BR-10, BR-11, BR-16, BR-18, BR-21, BR-22, BR-24 to BR-26, BR-51, BR-52, BR-61 to BR-63, BR-81,
  BR-100 to BR-104, BR-110, BR-113;
  prohibitions 3, 4, 7 and 9 of `CLAUDE.md`; ADR-0022, ADR-0024, ADR-0030, ADR-0031, ADR-0033, ADR-0036, ADR-0038
- **Read first:** `CLAUDE.md`, `REVIEW.md`, issue #77, §10 to §12 of `docs/domain/02-business-rules.md`, "Seeded
  history" in `docs/domain/03-test-data.md`, `lib/core/utils/business_day.dart`, `lib/core/auth/permission.dart`,
  `lib/core/database/tables/sale_lines_table.dart`, `lib/core/database/seeds/demo_seed.dart`,
  `lib/core/database/database_opener.dart`, `lib/core/navigation/user_menu.dart`,
  `lib/core/navigation/app_router.dart`, the sales list
  (`lib/features/sales/presentation/pages/sales_list_page.dart`, the closest screen); for the second pull request also
  `lib/features/reports/`, `lib/features/backup/data/datasources/`, `lib/core/constants/payment_strings.dart`,
  `lib/core/database/database_location.dart`, `lib/core/database/tables/stock_movements_table.dart`

## Problem

The app records every sale, cost and stock movement and shows none of it as a report: the only summary is the cash
close of one session (BR-74). The administrator cannot say what sold, what it earned or what does not move.

It builds on: the snapshots of `sale_lines` (BR-100); `sale_payments`; the stock exits with their cost snapshot
(BR-62); `Permission.viewReports`, declared and unused; `BusinessDay` (ADR-0030). No design draws any report screen.

## Requirements

Built in two pull requests (P9), each leaving the app complete:

1. R1 to R10, R17 to R20: the screen with the sections "Resumen" and "Productos" only, and the demo history. Merged
   on 2026-12-21 (#79).
2. R11 to R16 and R21: the sections "Pagos y horas" and "Anuladas y salidas", and the CSV. R17 to R19 apply to them too.

| # | Requirement | Rule | Checked by |
|---|---|---|---|
| R1 | "Reportes" is an item of the user menu, shown with `Permission.viewReports`, and opens `/reports` in Catálogo's branch, as "Respaldo" does. An assistant who reaches the route sees "Necesita al administrador". The use cases that read and export check the permission too and refuse without it. | BR-110, BR-113, ADR-0036, *P3* | unit test, widget test |
| R2 | A period selector: "Día", "Semana" (Monday to Sunday), "Mes", with previous and next arrows. It opens on "Día" at today's business day. "Siguiente" is disabled on the period that holds today. The label names the period (see Text). On entering the screen again, a period that was the current one moves to the current one if the business day changed; nothing moves while she is on the screen. Every figure is of the period, except "Sin movimiento" (R9). | BR-10, *P4* | unit test (the bounds), widget test |
| R3 | A sale belongs to the business day of its `occurred_at` with `store.cutoff_hour`; a week or a month is made of business days. With the cutoff at 05:00, a sale at 00:30 on the 1st belongs to the last day of the month before. No query groups by calendar date. | BR-10, BR-11 | test against a real database |
| R4 | **Vendido** = sum of `subtotal` of the lines with `is_returnable_line = 0` of completed sales. **Ventas** = the count of completed sales. Voided sales and deposits are in neither. Tab sales count; tab payments do not. `discount` is always 0 (BR-26) and is not read. | BR-81, BR-102, BR-103 | test against a real database |
| R5 | **Ganancia bruta** = over the same lines with `base_unit_cost > 0`, `subtotal − base_unit_cost × base_quantity`. It may be negative. **Margen** = that ÷ the `subtotal` of those lines, a whole percent rounded half away from zero, in integer arithmetic. Lines with `base_unit_cost = 0` are left out of both, and the screen says how much was sold with no cost, when that is above 0. With no line with a cost, both read "—". | BR-61, BR-100, *P2* | test against a real database, widget test |
| R6 | **Por frío** = sum of `applied_chilled_surcharge × packaging_quantity` over the chilled, non-deposit lines of completed sales. | BR-16, BR-18 | test against a real database |
| R7 | **Depósitos cobrados** = sum of `subtotal` of the deposit lines of completed sales. It is shown apart, never added to Vendido. | BR-103 | test against a real database |
| R8 | **Por día**, in Semana and Mes: one row per business day of the period up to today, a day with no sales included at 0: day, ventas, vendido, ganancia ("—" as R5). Oldest first. | BR-101 | test against a real database, widget test |
| R9 | **Sin movimiento**: active products with `is_returnable = 0` and no non-deposit line in a completed sale in the last 30 business days, today included. A product created less than 30 days ago is listed too. Each row: name, stock, business day of its last sale or "Nunca se vendió". Most stock first, then name. | BR-101, *P5* | test against a real database |
| R10 | **Más vendidos**: one row per `product_id`, named with the `product_name` of its latest line in the period: units (sum of `base_quantity`), vendido, ganancia (R5's rule). Deposit lines are left out. Ordered by units, most first, then name. No price, cost or name of `products` changes a figure. | BR-100, BR-101, *P6* | test against a real database |
| R11 | **Por método de pago**: the sum of `sale_payments.amount` of completed sales for Efectivo, Yape, Plin, Tarjeta and Fiado, all five always listed, and their total, which equals Vendido + Depósitos cobrados. A note says so. | BR-22, BR-81, BR-103 | test against a real database |
| R12 | **Por hora**: ventas and vendido per clock hour of `occurred_at` over the whole period, only hours with a sale, ordered from the cutoff hour (with 05:00, 00:00 comes after 23:00). | BR-101 | test against a real database |
| R13 | **Ventas anuladas**: the voided sales whose `occurred_at` falls in the period: number, date and time, total, reason, who voided it. Newest first. The total is `sales.total`, deposits included. The date and time are the clock's, not the business day: a sale made at 00:30 on the 10th is listed on the 9th as "jue 10 dic., 00:30". | BR-24, BR-102, *P12* | test against a real database, widget test |
| R14 | **Salidas sin venta**: the `shrinkage`, `own_use` and `external_withdrawal` movements of the period, by business day of `occurred_at`: date and time (as R13), type, product, units, cost (`units × base_unit_cost`, "Sin costo" at 0), reason. Units and cost are shown positive; newest first. Above them, the total cost of each of the three types ("Sin costo" rows add nothing) and the cash received for external withdrawals (`cash_movements` of that type, in the period); the four show at S/ 0.00 too. The product's name is read from `products`, the only thing read from it, because the movement keeps none. Stocktake adjustments are not listed. | BR-63, BR-104, *P6*, *P12* | test against a real database |
| R15 | **Exportar CSV** writes the tables of the chosen period into `Documents\LicoreriaSystem\reports\` (rules below), created if missing. A file of the same name is replaced whole, written under a temporary name first, as the backup does: a failed write leaves the earlier file as it was. The files hold the figures on the screen when it is pressed, whatever she opens meanwhile. The button is disabled while it writes. | BR-101, *P8* | unit test (the writer), test with a temporary folder |
| R16 | After exporting, a notice says where the files are, with "Abrir carpeta". It is not a toast: it goes away when she presses "Exportar CSV" again, changes the period, or opens another tab or screen, as in Respaldo. An error shows in its place and goes away the same way. If she changes the period while the files are being written, the notice or the error still shows when it ends. If the folder does not open, the notice stays, with the error under it. `FolderOpenerDataSource` moves from `backup` to `core/datasources/`, with its own error text, and both use it. | *P8* | widget test; the backup's repository test, with its import updated |
| R17 | Every figure updates by itself when a sale, void, purchase or exit is recorded; the repository exposes deduplicated `Stream`s. Exporting is a command with `Result`. | ADR-0022, ADR-0033 | test against a real database |
| R18 | States: a progress indicator while loading, as Compras. A failed read is not a screen state (ADR-0022). With no completed sale, the figures are 0 and "—", "Por día" and "Por método de pago" still show their rows, and "Más vendidos" and "Por hora" show their empty text. "Exportar CSV" is enabled once loaded. Leaving for another tab and coming back keeps the period and the section. | ADR-0022 | widget test |
| R19 | At 1366×768, the period selector and "Exportar CSV" stay on top, and the sections under them: **Resumen** (the six figures, the no-cost line, "Por día"), **Productos** ("Más vendidos", "Sin movimiento"), **Pagos y horas** ("Por método de pago", "Por hora"), **Anuladas y salidas** ("Ventas anuladas", "Salidas sin venta"). Long tables scroll; the selector stays visible. | ADR-0038 | widget test |
| R20 | **The history of `03-test-data.md` is a second seed step**, run only with `--dart-define=SEED=history`, which loads the demo data and then the history, only into a database with no sales and no cash session: 200 sales over the 45 business days before the seeding day, 45 closed sessions, today's open with no sales, and each count of its table except the returnable refunds (P7). `SEED=demo` stays as today. The generator takes a `Clock`, uses no unseeded randomness (only ids differ between runs), and writes through the real write path. Some sales come before their product's first purchase, so "sin costo" is not empty, and most after. It leaves no receipt waiting to print. The result satisfies all the invariants of `04-invariants.md`. | BR-21, BR-25, *P7*, *P10* | a test of the history: its counts and invariants |
| R21 | A long reason (up to 200 characters) shows on one line, cut with "…", and whole in a tooltip over it. The CSV has it whole. | BR-24, BR-62 | widget test, unit test (the writer) |

### CSV files

- One file per table: `resumen`, `por-dia`, `productos`, `sin-movimiento`, `pagos`, `horas`, `anuladas`, `salidas`,
  `salidas-totales`. Names: `<table>_<first day>_<last day>.csv`, the period's first and last day even if it has not
  ended; `sin-movimiento_<today>.csv`. Days as `yyyy-MM-dd`.
- All are written in the three periods; a table with no rows has only its header.
- UTF-8 with BOM, separated by semicolons (*P11*), CRLF. A header row with the columns below. Fields quoted when they
  hold a semicolon, a quote or a line break, a quote inside doubled; a text field starting with `=`, `+`,
  `-` or `@` is prefixed with `'`.
- Columns and rows, in the order of the screen:

  | File | Columns | Rows |
  |---|---|---|
  | `resumen` | Vendido; Ventas; Ganancia bruta; Margen; Por frío; Depósitos cobrados; Vendido sin costo | one |
  | `por-dia` | Día; Ventas; Vendido; Ganancia | R8's; in "Día", that one day |
  | `productos` | Producto; Unidades; Vendido; Ganancia | R10's |
  | `sin-movimiento` | Producto; Stock; Última venta | R9's |
  | `pagos` | Método; Monto | the five methods, then "Total" |
  | `horas` | Hora; Ventas; Vendido | R12's |
  | `anuladas` | N.º; Fecha; Total; Motivo; Anuló | R13's |
  | `salidas` | Fecha; Tipo; Producto; Unidades; Costo; Motivo | R14's |
  | `salidas-totales` | Costo de mermas; Costo de autoconsumo; Costo de salidas externas; Cobrado en efectivo | one |

- Amounts as `1234.50`, negative `-12.50`, from `int`, no symbol, no grouping. Margen as a number with no "%".
  A value the screen shows as "—" or "Sin costo" is an empty field; "Nunca se vendió" is written as is. Counts
  and units with no grouping. Date and time as `yyyy-MM-dd HH:mm`. A day alone, in any cell, as `yyyy-MM-dd`.
  Hours as `HH:00`. "Vendido sin costo" is `0.00` when there is none.
- A failed write stops there, says which file (*P13*) and keeps the screen; files already written stay.

### Text on screen

| Where | Text |
|---|---|
| Menu item and title | Reportes |
| Periods | Día / Semana / Mes |
| Period label | Día: "miércoles 9 dic." (`DayLabel.long`) · Semana: "Del 7 dic. al 13 dic." · Mes: "diciembre 2026" |
| Arrows (tooltips) | Anterior / Siguiente |
| Sections | Resumen / Productos / Pagos y horas / Anuladas y salidas |
| Figures | Vendido / Ventas / Ganancia bruta / Margen / Por frío / Depósitos cobrados |
| Under the margin, when some lines have no cost | {amount} vendidos sin costo conocido no entran en la ganancia. |
| Table titles | Por día / Más vendidos / Sin movimiento en 30 días / Por método de pago / Por hora / Ventas anuladas / Salidas sin venta |
| Columns | Día / Ventas / Vendido / Ganancia / Producto / Unidades / Stock / Última venta / Método / Monto / Hora / N.º / Fecha / Total / Motivo / Anuló / Tipo / Costo |
| "Fecha" cells | "mié 9 dic., 17:05" (the same, and the 24-hour time) |
| "N.º" cells | the number alone, "128" |
| Last row of "Por método de pago" | Total |
| "Día" and "Hora" cells | "mié 9 dic." (`DayLabel.weekdayShort`) · "17:00" |
| No sale ever / no cost | Nunca se vendió / Sin costo |
| Payments note | Incluye los depósitos cobrados. |
| Exits totals | Costo de mermas / Costo de autoconsumo / Costo de salidas externas / Cobrado en efectivo |
| Empty | No hay ventas en este periodo. / No hay productos sin movimiento. / No hay ventas anuladas en este periodo. / No hay salidas en este periodo. |
| Button | Exportar CSV |
| Notice | Se guardó en {folder}. ({folder} is the full path) |
| Notice button | Abrir carpeta |
| Export failed | No se pudo guardar {file}. Ciérralo si está abierto y vuelve a intentarlo. |
| Export failed, disk full | `AppStrings.persistenceDiskFull`, the text the backup already shows |
| Folder not opened | No se pudo abrir la carpeta. |

Method and exit-type names are the ones the app already shows ("Merma", "Autoconsumo", "Salida externa").

## Decisions

| # | Question | Decided | Why |
|---|---|---|---|
| P1 | A screen detail this spec does not decide? | The closest screen of the app; the builder lists it as an assumption. | Only what changes use, data or a rule is asked |
| P2 | Margin of a product with no cost yet (open question 13)? | Its lines are left out of the profit and the margin, and the screen says how much was sold with no cost. | A 100% margin would inflate the figure while products still have no purchase |
| P3 | Where "Reportes" lives? | In the user menu, as "Respaldo", for the administrator only. | The bar already has six tabs |
| P4 | Which periods? | Day, week (Monday to Sunday) and month with arrows, opening on today. No custom range. | Enough to decide what to buy |
| P5 | What "non-moving" means? | Active products with no sale in the last 30 business days, most stock first, returnables left out. | A single day would list almost everything |
| P6 | How a product is identified across renames? | By `product_id`, named with its latest name sold in the period; stock exits show today's name. This changes the data model's "never reports" note on `product_id` and is the one read of `products` for a past record. | A rename must not split a product in two |
| P7 | The seed's three returnable refunds, with F4 not built? | Left out; F4 is outside issue #77. | No write path can record one |
| P8 | Where the CSV goes? | `Documents\LicoreriaSystem\reports\`, with "Abrir carpeta". | No new plugin; the folder is already hers |
| P9 | In how many pull requests? | Two: first Resumen, Productos and the demo history; then Pagos y horas, Anuladas y salidas, and the CSV. | The first one is useful alone before the install |
| P10 | How the history is loaded? | By its own flag, `SEED=history`. | With `SEED=demo` it would break the tests, the QA documents and the manual tasks that expect untouched stock, no sales and no open session |
| P11 | Which character separates the CSV columns? | The semicolon. | With Windows in Spanish (Peru) Excel separates by `;`: a file with commas opens with every column in one |
| P12 | What does "Fecha" show for a sale or an exit after midnight? | The date and time of the clock, in both tables, still listed in its business day. | It is when it happened |
| P13 | Does the failed export say which file? | Yes, by its name. | There are nine, and she has to know which one to close |

## Out of scope

- The NRUS indicator, its alert and any tax or accounting rule, the history's "75% of the threshold" included.
- F4, the returnable refund without a purchase.
- Stocktake differences, purchases, tab balances and cash closes as reports; charts; printing a report; a custom
  date range.
- Issues #80 to #83, each on its own.
- Deleting old CSV files. The factory reset leaves `reports\`, as it leaves `backups\`.

## QA cases

With `SEED=history`, on the previous week or month (today has no sales).

1. Each period and section, the figures against the CSV opened in a spreadsheet.
2. A sale at 00:30 shows in the day before.
3. Record a sale, void it: the figures go up and back, and it appears in "Ventas anuladas".
4. The assistant has no "Reportes".
5. Export twice; export with a file open in Excel: the error names it, and exporting again once closed works.
6. The CSV files opened with a double click in Excel, on Windows in Spanish (Peru): each column apart, accents right,
   amounts as numbers.
7. Record an external withdrawal paid in cash: it appears in "Salidas sin venta", in its total and in "Cobrado en
   efectivo".

## Done when

1. Every requirement of the pull request is met, each with a test that fails without it or a QA case; every report of
   BR-101 has a test against the seeded history, with expected values worked out apart from the code under test.
2. The checks of `REVIEW.md` pass, and macOS builds.
3. These say what changed, each in the pull request that makes it true:
   - `02-business-rules.md` §12: the margin with no cost, the periods, non-moving, product identity, R4 to R12; in the
     second, also R13 to R15, and in §7 a note under BR-51 and under BR-52: the indicator and its warning are not in
     this version (decided on 2026-12-21);
   - prohibition 9 of `CLAUDE.md` and BR-100, in the second: the one exception is "Salidas sin venta", which reads the
     product's name, and nothing else, from `products`, because `stock_movements` keeps none (*P6*); the doc comment of
     `reports_local_data_source.dart` says the same;
   - `01-data-model.md` and the doc comment of `sale_lines_table.dart`: grouping by `product_id`;
   - `03-test-data.md` and the doc comment of `demo_seed.dart`: the history exists behind `SEED=history`, without
     refunds or the NRUS total; `CLAUDE.md` project commands: the flag;
   - `roadmap.md` (Phase 5 without NRUS) and `01-vision-and-scope.md` (the NRUS alert is not in this version);
   - `status.md`: open question 13 moved to Decisions made;
   - `02-glossary.md` and `lexicon.md`: the report terms;
   - `docs/manual/14-los-reportes.md`, new, with screenshots of the sections built, taken with `SEED=history` on the
     previous month, at 2049×1152; its task in `docs/qa/user-manual.md`;
   - `docs/qa/business-reports.md` with the cases above;
   - `docs/specs/business-reports.screens.md`: the second build's choices;
   - `CLAUDE.md` ("File location") and a dated note in ADR-0031: `reports\` next to `backups\`.
4. The manual, in the second: chapter 14 gains "Pagos y horas", "Anuladas y salidas" and "Exportar a Excel", its step 4
   and its opening name the four sections, and `reportes-resumen.png` and `reportes-productos.png` are taken again,
   because the section pills and "Exportar CSV" change the top of the screen. No image shows the path of the notice. The
   task `ff` of `docs/qa/user-manual.md` gains the new sections, or a new task does.

## Notes for whoever builds it

- A new slice, `lib/features/reports/`. It imports no other feature.
- The second pull request adds its sections; the first shows only two, with no export button.
- `demo_seed.dart` in `core/` already imports a feature; `tool/check_architecture.dart` does not check `core/`.
- The receipt is queued by `RecordSaleUseCase`, not the repository: a history written through the repository queues
  none.
- Opening stock is seeded at the real "now", after the history's dates: the history needs it dated before.
- `DemoSeed.apply` is used by several tests that expect today's demo state; leave it as it is.
- `sales.total` includes deposits; do not use it for Vendido.
- A `purchase` movement can be negative with no cost; no report sums purchase movements.
- `watch` needs `readsFrom` to name every table of a custom query. `watchReport` uses `watchTables`: the new sections add
  `sale_payments`, `stock_movements`, `cash_movements` and `users` to its set, or R17 fails in silence.
- An exit's `base_quantity` is negative in the table, and its `base_unit_cost` is nullable.
- `store.cutoff_hour` holds minutes, always a whole hour from 2 to 9 (`StoreInputRules.cutoffOptions`).
- `ReportRow` gives the room left to the first column and right-aligns 160 px for each other one. The tables with a
  reason need another layout.
- Every period now carries four more lists: `PeriodReport` compares lists element by element, so `distinct` still works.
- `FolderOpenerDataSource` throws `BackupStrings.folderNotOpened`: `core/` cannot keep importing it. Its text goes to
  `AppStrings`, and `backup` uses it from there.
- "Merma", "Autoconsumo" and "Salida externa" live in `CatalogStrings` (the last one in `CashStrings` too), which
  `reports` cannot import: they move to `lib/core/constants/`, as `PaymentStrings`, and the three features
  read them there.
- The codes of a full disk are private to `BackupFilesDataSource`: they move to `core/` and both writers use them.
- No test opens a real folder: `FolderOpenerDataSource` is only mocked, and stays so.
- The export awaits inside `ReportsBloc`, where issue #80 says that a closed bloc goes on. The new handler must not add
  another case of it.
- Tests and QA write to their own folder, never to the real `Documents`.
- The repository is public: the path of the notice can hold the name of a Windows user.

## Changes

- **2026-12-21** — Before the second pull request (issue #84), going through what the first one left to build. The CSV is
  separated by semicolons (*P11*), its columns are listed file by file, and a failure names the file (*P13*). "Fecha" is
  the clock's date and time (*P12*). R11 to R16 say what is exported, how long the notice stays and that the totals show
  at 0; R21 is new, for long reasons. A cold review added the temporary name of each file, the format of a day alone, and
  the exception to prohibition 9 that P6 already implied. "Done when" gains the notes under BR-51 and BR-52, the
  manual's new sections and the `reports\` folder.

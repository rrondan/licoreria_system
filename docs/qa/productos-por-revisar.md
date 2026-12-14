# QA cases: productos por revisar

Rules: BR-114, with BR-93, BR-110 and BR-113 (`docs/domain/02-business-rules.md`); the filter chips of
ADR-0038, amended 2026-12-14; and the spec "products pending review in the catalog", approved by the owner on
2026-12-14 (R1 to R11 and P1 to P7), with two decisions taken while it was built: a saved product that is still
in view stays selected, and the pills sit closer together.
Data: the demo catalog and users (`docs/domain/03-test-data.md`). It has twelve products, one of them inactive
("Agua San Luis 2.5L"), and none pending review.

Each run needs a new, empty data folder. The project's [`verify` skill](../../.claude/skills/verify/SKILL.md)
starts the app that way.

Users: Dueña Demo, PIN 1234 (administrator); Asistente Demo, PIN 5678 (assistant). Both exist only in the demo
data.

Before the first case the window is already sized so the app draws at 1366×768; do not resize it. Sign in as
Dueña Demo and **do not open the cash session**: answer "Ahora no". The cases run in order. After a save, the
message "Producto guardado." covers the bottom buttons for a few seconds: wait for it to go.

The four products the cases create, all with the barcode typed by hand on the sales screen:

| Name | Barcode | Category | Price | Permite frío |
|---|---|---|---|---|
| Nuevo Frio | 9990000000011 | Cerveza | S/ 6.00 | yes, with a chilled surcharge of S/ 0.50 if it asks |
| Nuevo Simple | 9990000000028 | Ron | S/ 12.00 | no |
| Nuevo Tercero | 9990000000035 | Gaseosa | S/ 3.00 | no |
| Nuevo Cuarto | 9990000000042 | Agua | S/ 2.00 | no |

"The filter" below is the chip "Por revisar · N" of the catalog. Take a screenshot wherever a case says so.

### C1: With nothing pending the filter says zero, and the chip bar is whole

Rule: R3, R8, R11; ADR-0038

1. As Dueña Demo, open the catalog. Take a screenshot.
2. Press "Por revisar · 0". Take a screenshot.
3. Type "zzz" in the search field. Then empty it and press "Todas".

Expected:
- The chips are, in this order: "Todas", the five categories, "Por reponer · n", "Por revisar · 0",
  "Inactivos · 1".
- At 1366×768 all nine chips are on **one line**, each read whole, none cut or on top of another. The search
  field, the table, the pane and the top buttons are where they belong.
- "Por revisar" is drawn like "Inactivos": neutral and outlined, not in the warning colour of "Por reponer".
- Step 2 says "No hay productos en este filtro.".
- Step 3 says that nothing matches what was typed, not the message of step 2.

### C2: The assistant creates three unknown products in a sale

Rule: BR-93, BR-114

1. Switch user to Asistente Demo and open the cash session with S/ 50.00.
2. On the sales screen, type the barcode of "Nuevo Frio", press Enter twice, and save the quick add with the
   data of the table above. Do the same for "Nuevo Simple" and "Nuevo Tercero".
3. Charge the sale in cash, with the exact amount.

Expected:
- Each product goes into the cart when saved.
- The total is S/ 21.00 (6.00 + 12.00 + 3.00, none chilled), and the sale is recorded.

### C3: The assistant sees the label and the filter, and cannot confirm

Rule: R1, R3, R4, R9, R10; BR-113

1. As Asistente Demo, open the catalog. Press "Por revisar · 3". Take a screenshot.
2. Type "Simple" in the search field. Then empty it.
3. Select "Nuevo Frio" and look at the pane. Take a screenshot.

Expected:
- Step 1: the chip says "· 3" and the table has exactly the three new products, each with "Por revisar".
- Step 2: only "Nuevo Simple" is listed, and the chip still says "· 3".
- Step 3: the pane says "Por revisar". The row of "Nuevo Frio" shows "Por revisar" first and then "Permite
  frío", both read whole.
- There is no button to edit the product and no button to confirm it.

### C4: Selling a pending product does not review it

Rule: R7

1. On the sales screen, type the barcode of "Nuevo Simple", press Enter and charge it in cash.
2. Open the catalog.

Expected:
- The sale is recorded with S/ 12.00.
- The filter still says "· 3" and "Nuevo Simple" keeps "Por revisar".

### C5: Going back keeps the view, and a barcode goes back to "Todas"

Rule: R6, P7

1. Switch user to Dueña Demo. In the catalog press "Por revisar · 3", type "Nuevo" and select the second row.
2. Press "Editar", then go back without saving.
3. Empty the search, press the filter again, type 9990000000028 in the search field and press Enter.

Expected:
- After step 2 the filter is still lit at "· 3", the field still says "Nuevo" and the same product is selected.
- After step 3 "Todas" is lit and "Nuevo Simple" is selected.

### C6: Deactivated, it leaves the filter and keeps its label; reactivated, it comes back

Rule: R1, R2, R7, P3, P5

1. Press the filter, select "Nuevo Frio" and deactivate it from the pane.
2. Press "Inactivos". Take a screenshot.
3. Press "Todas", find "Nuevo Frio" and take a screenshot of its row and pane.
4. Reactivate it from the pane.
5. Select "Nuevo Tercero" and deactivate it. Then press "Nuevo producto" and type the barcode of
   "Nuevo Tercero" to reactivate it.

Expected:
- After step 1 the filter says "· 2" and "Nuevo Frio" is not in it.
- Steps 2 and 3, at 1366×768: the row of "Nuevo Frio" shows "Por revisar" first, then "Inactivo", and "Permite
  frío" on a second line of the same row. The three are read whole, none cut at the bottom or at the side, and
  none over the next row. "Por revisar" and "Inactivo" look alike: neutral and outlined. The other rows look as
  before.
- "Inactivos" says "· 2" while it is inactive.
- After step 4 the filter says "· 3".
- After step 5 "Nuevo Tercero" is active again and still "Por revisar"; the filter says "· 3".

### C7: Correcting and saving takes it out of the filter, with the view kept

Rule: R5, R6

1. Press the filter, type "Nuevo" and select "Nuevo Simple". Press "Editar".
2. Change its price to S/ 13.00 and save the product.

Expected:
- Back in the catalog, the filter is still lit and says "· 2", and the field still says "Nuevo".
- "Nuevo Simple" is not listed, and the first row of the list is the one selected, shown in the pane.
- Under "Todas", "Nuevo Simple" costs S/ 13.00 and has no "Por revisar".

### C8: A saved product that is still in view stays selected

Rule: the owner's decision of 2026-12-14 on R6

1. Press "Todas", empty the search, select "Nuevo Tercero" and press "Editar".
2. Save without changing anything.

Expected:
- "Todas" is lit and "Nuevo Tercero" is still the selected product, not the first of the list.
- It has no "Por revisar", and the filter says "· 1".

### C9: Saving the last one unchanged leaves zero

Rule: R5, R8

1. Press the filter, select "Nuevo Frio", press "Editar" and save without changing anything.

Expected:
- The filter is still lit and says "· 0".
- The list says "No hay productos en este filtro." and the pane shows no product.
- Under "Todas", "Nuevo Frio" keeps "Permite frío" and has no "Por revisar".

### C10: Saved while inactive, it does not come back to the filter

Rule: R7

1. Switch user to Asistente Demo, create "Nuevo Cuarto" on the sales screen as in C2 and charge it in cash.
2. Switch user to Dueña Demo and open the catalog.
3. Deactivate "Nuevo Cuarto", find it under "Inactivos", press "Editar" and save without changing anything.
4. Reactivate it.

Expected:
- At step 2 the filter says "· 1" again.
- After step 3 it has no "Por revisar".
- After step 4 it is active, without "Por revisar", and the filter says "· 0".

## Not covered

- Activating and deactivating a packaging (R7): the new products have only one. `test/features/catalog/pending_review_test.dart` covers it.
- "Carga masiva" as a way to reactivate: it shares the path of "Nuevo producto".
- Counts of two digits, more categories than the demo's five, and longer product names.
- A maximised window on the store PC, which gives the app less than 768 of height, and other display scaling.
- A real barcode reader: the codes are typed.

# Screen choices: the business reports

The screen details that `docs/specs/business-reports.md` did not decide, as each build chose them. No design draws
these screens; each one follows the closest screen named. The owner checks them in the app, and the designs are
updated from them after QA passes.

## 2026-12-21, at `82a0918`

### The screen

- The title bar says "Reportes" with the automatic back arrow, as Respaldo, and the content takes the full width with
  the page padding, not the narrow column, because of the tables.
- "Reportes" sits in the user menu after "Respaldo" and before "Cambiar usuario", with a bar-chart icon.
- Periods and sections are pills as the catalog's filters, and it opens on "Resumen".
- Loading is a centred progress indicator. While another period is read, the selector stays and the indicator shows
  under it. A failed read has no state of its own.
- Changing period or section starts at the top. No control takes special focus or keyboard shortcuts.
- Today's business day is read again on entering, on coming back to the tab and on pressing an arrow or a period,
  never on its own.
- "Anterior" is never disabled, so she can go back before the first sale.

### Resumen and Productos

- The six figures are labelled tiles in one row; the margin reads as "N%".
- The line about sales with no known cost is under the row of figures, not inside the margin tile.
- Column headers are written as in the spec, not in capitals.
- A table with no rows shows its title and its empty text, without column headers.
- The month is named "setiembre" for September, as the app already shortens it.
- "Última venta" is written as "mié 9 dic.", with no year.
- Negative stock in "Sin movimiento" is marked in solid danger, as in the catalog.

## 2026-12-21, at `6d9f743`

### The screen

- "Exportar CSV" is an outlined button with a download icon, at the right end of the row of the periods.
- What the export said goes under the section pills and above the line, so it stays visible while the tables scroll:
  the notice in bold with "Abrir carpeta" beside it, or the error in its place, in the colour of errors.
- While the files are being written the button is disabled, with no progress indicator.
- Choosing another section keeps the notice, and so does pressing the period already chosen.
- Pressing "Abrir carpeta" again takes away the error of the time before.

### Pagos y horas

- "Total" is the last row of the table, in bold, and the note about the deposits is under the table.
- The five methods go in the order of the checkout: Efectivo, Yape, Plin, Tarjeta, Fiado.
- The first column takes the room left, as in the other tables.

### Anuladas y salidas

- The four totals of the exits are tiles as those of "Resumen", in one row between the title and the table. With no
  exits they show over the empty text.
- The reason takes the room left; in the exits it shares it in halves with the product.
- "Anuló" has a fixed width, and a longer name ends in "…". Only the reason has a tooltip.
- "Anuló" is the user's name today.
- "Sin costo" is written as plain text, not as an amount.

## 2026-12-21, at `f02a688`

More choices of the second build, which the section above leaves out.

- "Exportar CSV" is also disabled while another period is being read.
- If she opens another tab while the files are being written, the notice or the error shows when she comes back, as in
  Respaldo.
- When the period moves by itself to the new business day, a message that is showing stays.
- The tooltip is on every reason, cut or not.
- In the tables with a reason, text is on the left, and amounts and units on the right.
- The amount of "Total" is larger than those of the five methods.

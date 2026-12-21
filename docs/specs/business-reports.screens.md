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

# Screen choices: the empties handed to the supplier

The screen details that `docs/specs/empties-to-supplier.md` did not decide, as each build chose them. No design draws
these screens; each one follows the closest screen named. The owner checks them in the app, and the designs are
updated from them after QA passes.

## 2026-12-17, at `0d56f36`

### The section "Envases entregados al proveedor"

- It sits between the lines and the total bar, inside the page's padded column, with no card or border of its own.
  Follows `purchase_page.dart`.
- The title is in the section title style, with the two buttons at the end of its row; the line under it is in the
  secondary body style. Follows `exchange_dialog.dart`. The spacing inside the section has no precedent.
- "Entregué todos" and "No entregué ninguno" are compact outlined buttons, sized like "Proveedores", and out of the
  Tab order. The size follows `purchase_page.dart`; leaving the Tab order follows `exchange_dialog.dart`.
- Up to three rows are always shown whole, warnings included. From four on, the rows' box is three plain rows tall
  (180) and the rest scroll inside it. No precedent.

### One row

- The returnable's name in bold, in the returnables' green, then "Llegaron: {count}" in the secondary style, then the
  "Entregados" field, as wide as a line's "Empaques" field. The name follows `exchange_dialog.dart`; the field
  follows `purchase_line_row.dart`.
- An inactive returnable shows with no mark of its own. No precedent.
- The stock warning is the field's helper text, small and in the warning colour, up to three lines; the refusal
  replaces it while both apply. The colour follows `stock_exit_dialog.dart`.
  *Replaced 2026-12-17 after the QA: see the section of that date below.*
- Focusing a count selects it. Enter moves the focus as the packs field does. Follows `exchange_dialog.dart` and
  `purchase_line_row.dart`.
- The section takes no focus when it appears: the keyboard stays where the line flow puts it. Follows the supplier
  row.
- While a field follows "Llegaron", its text is rewritten as the lines change, with the cursor at the end of the new
  text; a typed field is rewritten only by the two buttons, or when its row goes away. The cursor has no precedent.

### After recording

- The refusal of the transaction shows where every refusal of the purchase shows, under the search field, and the
  lines and the counts stay as they were. Follows `purchase_page.dart`.
- The summary's block "Envases entregados" goes after the products and before "Se venden bajo el costo:", its title
  in the section title style and its rows in the body style. Follows `purchase_summary.dart`.

## 2026-12-17, after the QA at `471b6e0`

### One row

- The stock warning and the refusal take one line under the whole row, small, aligned to end under the field: the
  warning in the warning colour, the refusal in the danger colour, which replaces the warning while both apply. A
  refused field keeps its red border, with no text of its own. As the field's helper, "No puedes entregar más de
  60." wrapped to three lines at 1366×768 (C4 of the QA) and took that height from the lines above the section.
  The owner chose it on 2026-12-17. No precedent.

# Screen choices: suppliers

The screen details that `docs/specs/suppliers.md` did not decide, as each build chose them. No design draws these
screens; each one follows the closest screen named. The owner checks them in the app, and the designs are updated
from them after QA passes.

## 2026-12-16, at `7717789`

### The purchase

- The supplier row mirrors the document row: the label "Proveedor" in `AppTextStyles.label`, then the picker, with a
  width token of its own (`AppSpacing.purchaseSupplierWidth`). Follows `document_fields.dart`.
- The picker uses compact padding and a compact "Nuevo proveedor", so the row is no taller than the document row.
- The picker draws the same focus border as a line's packaging picker. Follows `purchase_line_row.dart`.
- "Nuevo proveedor" beside the picker uses `Icons.add` (no precedent for the icon). It is disabled while a supplier
  is being saved and while the purchase is being recorded.
- After the "Nuevo proveedor" dialog closes, the keyboard goes back to the button that opened it (Flutter's
  default, as the customer dialog).
- "Proveedores" is a compact `OutlinedButton.icon` with `Icons.local_shipping_outlined` at the end of the title row,
  disabled while recording. No precedent for the icon.
- "No se pudieron leer los proveedores." beside the picker is `AppTextStyles.error`.
- "Proveedor: {name}" on the summary is `AppTextStyles.bodySecondary` under the title, as "Autorizada por {name}".
- "Proveedor {name} guardado." is a SnackBar, on the purchase as on the sub-screen. Follows the categories
  sub-screen; the customers show an inline notice instead.

### The supplier dialog

- The name field has the keyboard when it opens, and Enter saves. Follows `customer_dialog.dart` and
  `submit_dialog.dart`.
- The RUC field's keyboard type and formatters follow `store_form.dart`.
- With both the name and the RUC taken, the name's refusal is the one shown.

### Proveedores, the sub-screen

- An AppBar with a back arrow that goes to `/purchases` and the title "Proveedores", over one 760 px column
  (`AppSpacing.narrowPageWidth`). Follows `category_management_page.dart`.
- The header shows the count (`cardTitle`) on the left and "Nuevo proveedor" (`Icons.add`) on the right; the count
  shows with no suppliers too ("0 proveedores"), above the empty text.
- The search "Buscar por nombre" has a label, a search icon, the keyboard on opening, and `TextLimits.name`.
  Follows `customers_page.dart`.
- The list sits in a bordered surface with dividers, and scrolls. Follows the categories sub-screen.
- A row: the name (`bodyStrong`, cut with an ellipsis), the RUC in a numeric column, the phone (ellipsis), then
  "Editar". A missing RUC or phone reads "—" in `bodySecondary`. No precedent for the column layout.
- While a supplier is being saved, "Nuevo proveedor" and every "Editar" are disabled.
- Saving clears the search, so the saved supplier is listed. Follows `customers_bloc.dart`.
- Loading is a centred progress indicator; a failed read shows only the centred error text, with no search or
  button. Follows `customers_page.dart`.
- The empty and no-match texts are `bodySecondary` with large padding; the no-match text uses the trimmed query.
- The assistant reaching it by a stale route sees the existing "Necesita al administrador" screen; its back arrow
  returns to the purchase, which keeps her authorization and lines.

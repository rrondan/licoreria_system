# Screen choices: stock exits

The screen details that `docs/specs/stock-adjustments.md` did not decide, as each build chose them. No design draws
these screens; each one follows the closest screen named. The owner checks them in the app, and the designs are
updated from them after QA passes.

## 2026-12-17, at `52043c7`

### The catalog's detail pane

- "Contar" and "Registrar salida" are outlined and share their row in equal widths, with the medium gap between the
  two rows. Outlined follows "Contar" before; the equal widths have no precedent.
- The notice after an exit is the catalog's inline notice, not a SnackBar, with the amount written "S/ 12.50".
  Follows the count's.

### The exit's dialog

- It is as wide as the count's, and scrolls if it does not fit. Follows `stocktake_dialog.dart`.
- The line that explains the chosen type is the dropdown's helper text, so an error takes its place, and it may take
  two lines. Follows `store_form.dart`; the two lines have no precedent.
- After choosing a type the keyboard stays on the type, and Tab goes on to the units. Flutter's default, as
  `packaging_dialog.dart`.
- Enter and the numpad's Enter on the type open its list. Follows `customer_dialog.dart`.
- "Stock después" is `AppTextStyles.bodyStrong` under the units, as the count's difference, and shows at exactly 0
  too. The warning is the same style in `AppColors.warning`, and starts when the stock would end below zero.
- "Motivo" starts sentences with a capital, and its counter shows only near the limit. Follows
  `cash_movement_dialog.dart`.
- Changing the type or editing the amount clears whatever refusal is showing, not only the one about the cash
  session. Editing the units or the reason leaves it, as the count does.
- While it saves the two buttons are disabled, "Guardar" keeps its text and the fields stay as they are. Follows
  `stocktake_dialog.dart`.
- When it closes, the keyboard goes back to the button that opened it. Flutter's default, as the count's.

### Caja

- "Movimientos" lists the paid external withdrawals, which its filter left out until now.
- The caption under "Movimientos" and the empty text say "salidas externas cobradas", because an unpaid one never
  reaches Caja: "Retiros, ingresos, salidas externas cobradas, cobros de fiado en efectivo y anulaciones. Cada venta
  se ve en la pestaña Ventas.", and "Todavía no hay retiros, ingresos, salidas externas cobradas, cobros de fiado ni
  anulaciones.". Follows how those two texts name each kind the list holds.

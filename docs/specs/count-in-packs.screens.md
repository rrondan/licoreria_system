# Screen choices: count in packs and loose units

The screen details that `docs/specs/count-in-packs.md` did not decide, as each build chose them. No design draws this
dialog; each one follows the closest screen named. The owner checks them in the app.

## 2026-12-29, at `66b9e3b`

- The fields are stacked, one per row, with the medium gap, as the dialog of "Registrar salida". The dialog keeps its
  width.
- The total and the difference are both in strong body text with the small gap above, as the difference already was.
- A long pack name is cut with "…" on one line and its "({factor} u.)" stays whole beside it, inside the empty field and
  above it. No precedent.
- With too many packs, the total and the difference scroll with the fields. Only the message and the buttons stay
  fixed. No precedent.
- The message above the buttons is outside the scrolling part for every product, also with one field.
- When the total is over the limit the keyboard does not move, because the message belongs to no field. No precedent.
- Once the over-limit message has gone, it comes back only on the next save (ADR-0039).
- A refusal from saving stays until the next save, as before. An over-limit message replaces it, so only one shows. A
  save with every field empty leaves an older refusal in view, as before.
- Holding Enter down moves one field and does not run on to save. No precedent.
- The fields stay editable while it saves, as before.
- A total of 1 reads "Total: 1 unidades", as "Stock actual: {count} unidades" does.
- When the dialog closes, the keyboard goes back to the button that opened it, as before.

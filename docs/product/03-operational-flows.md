# Operational flows

How the system is used at the counter, step by step. These flows are the UX contract: if a screen
requires more steps than described here, it is badly designed.

**Guiding principle:** the sales screen is operated **without a mouse**. Scan, type, Enter.

---

## F1 — Normal sale

The flow that happens hundreds of times a day. Optimizing this one is worth more than anything
else.

1. The shopkeeper scans a bottle. The scanner emits the EAN-13 and an Enter (BR-92).
2. The system looks up the packaging by barcode and adds **1 unit** of the default packaging to the
   cart (BR-05).
3. If the product is chillable (BR-17), the line shows the chilled toggle. Initial state: ambient
   (BR-19).
4. Repeat scanning for more products. Scanning the same barcode twice **increments the quantity of
   the existing line**, it does not create a second one.
5. For large quantities, typing the number before scanning applies it as the quantity.
6. `Enter` or `F12` opens checkout.
7. She picks a payment method. For cash, she types the amount received and the system shows the
   change (BR-22). Change is not persisted.
8. `Enter` confirms. The sale is persisted in full in one transaction (BR-21).
9. The receipt is enqueued and printed. The cash drawer opens if the payment was cash.
10. The screen returns to an empty cart, ready for the next customer.

**Never:** a confirmation dialog between steps 8 and 9. If step 9 fails, the sale is already
recorded and the receipt stays in the queue (BR-90).

### Variant: keyboard without scanner

If the barcode will not read, she types part of the name and the system filters live. With 50–70
products the filter is local and needs no index.

### Variant: unknown product

If the scanned barcode does not exist, the screen says so under the field and keeps the code. Enter
again, or "Darlo de alta", opens quick add with the barcode already filled in (BR-93); the next
scan replaces the code instead.
Minimum fields: name, category, unit price. Everything else is completed later. On save, the
product goes into the cart and the sale continues.

### Variant: no license

With no license for this PC, or after its grace, step 6 does not open the checkout and the line under
"Cobrar" says why (BR-128). The cart can still be built, and is not lost: "Ver licencia", in the notice
across the top, opens "Licencia", and loading one turns "Cobrar" on. If the license stops selling with
the checkout already open, step 8 is refused there and nothing is recorded.

### Variant: switching user, or closing the program, in the middle of a sale

"Cambiar usuario" and closing the program ask before discarding a cart with products. "Volver" goes back to the sale
as it was (BR-111). Decided 2026-12-19.

---

## F2 — Sale with chilled surcharge

Identical to F1, with one extra step:

3b. She presses the line's toggle. The line price goes up by that packaging's `chilledSurcharge`
    (BR-16). The surcharge is **not multiplied by the factor**: a chilled crate adds the crate's
    surcharge, not twelve bottle surcharges.

On the receipt, the line reads "HELADA" so the customer sees why they paid more. *(Receipt text is
customer-facing and stays in Spanish — see `docs/hardware/escpos-printer.md`.)*

---

## F3 — Sale with returnables

Three scenarios. She picks one when adding the line (BR-32).

### F3a — Brings the empties (full exchange)

1. Adds the crate of 12 to the cart.
2. Marks "exchange" and states how many returnables come back, by type (12 bottles, 1 crate).
3. Only the contents are charged. No deposit lines are generated.
4. On confirm: product stock goes out, returnable stock **comes in** by the empties she received
   (BR-32: returnable stock counts the empties on hand).

### F3b — Brings no empties

1. Adds the crate of 12 to the cart.
2. The system automatically adds the deposit lines from `packaging_returnables`: 12 bottle deposits
   + 1 crate deposit, each with `isReturnableLine = true`.
3. Contents + deposits are charged.
4. On confirm: product stock goes out. Returnable stock **does not move**: no empty came in, and the
   deposits stand for the glass that left full (BR-32, corrected 2026-12-10; it said "goes out").

### F3c — Partial exchange

She brings 8 of the 12 bottles (BR-33). Four bottle deposits are charged. The returned amount is
captured **per returnable type**, not as a yes/no. On confirm, returnable stock comes in by the 8
bottles she received.

> UX consequence: the returnable control is a small per-line form, not a checkbox. It is the most
> expensive point on the sales screen.

---

## F4 — Returnable refund without a purchase

Someone brings empties back and takes cash.

1. From the cash screen, "Returnable refund".
2. Pick the returnable and the quantity.
3. The system computes the amount to refund from the current deposit.
4. On confirm: returnable stock **comes in**, cash **goes out** as a `cash_movements` row of type
   `returnable_refund` (BR-34).

It is not a sale and generates no sale receipt. It is not a discrepancy.

---

## F5 — Merchandise intake

The supplier arrives. This flow is done calmly, not with customers waiting.

1. She opens the **Compras** tab, the sixth, after Clientes. It shows "Nueva compra". Under
   "Documento" she chooses "Sin documento", "Factura", "Boleta" or "Guía de remisión", and with a
   type other than "Sin documento" she may type its "Número" (up to 20 characters, BR-119). Under
   it, in "Proveedor", she may choose who sold it, each supplier as "{name}" or "{name} · RUC
   {ruc}". It is optional: every purchase starts with "Sin proveedor", and a supplier chosen is
   never carried to the next purchase (BR-127). The administrator registers a new one with "Nuevo
   proveedor" beside it, which chooses it, and lists and edits them in "Proveedores", at the end of
   the "Nueva compra" row; going back finds the purchase as she left it. The assistant chooses
   among the suppliers there are.
   *Until 2026-12-16 this step read "New purchase. Optionally supplier and document number."
   Decided by the project owner on 2026-12-16 (spec merchandise-intake).*
   *Until 2026-12-16 its last sentence read "The supplier is chosen from Phase 4's step 2,
   suppliers; until then every purchase stores `supplier_id` NULL." Decided by the project owner
   on 2026-12-16 (spec suppliers).*
2. For each product that arrived:
   a. Scan **one unit** from the pack (BR-03) — the shrink-wrap has no barcode — or type part of
      its name ("Escanea una unidad o escribe el nombre"). Digits typed before a scan are not a
      quantity here: the packs have a field of their own.
   b. Pick the purchase packaging: paquete x15, jaba x12, caja x24. The picker lists the product's
      active packagings of type `purchase` or `both`, each as "{packaging} ({factor} u.)". A scan
      of a packaging she can buy chooses it, and a product with only one chooses it by itself.
      Adding a product and packaging already on the purchase takes her to that line.
   c. Type how many packs arrived ("Empaques").
   d. Type the cost per pack ("Costo por empaque"). S/ 0.00 is accepted for free packs.
   The line shows, as she types, the units that come in, the cost per unit, the line's subtotal,
   and the product's cost per unit before → after this purchase ("Costo por unidad: S/ {before} →
   S/ {after}"). Only the product's complete lines count for the "after"; with none complete it
   shows the current cost alone.
   A code not in the catalog, an inactive product, or a product with no packaging she can buy adds
   nothing and says what to fix in Catálogo; there is no quick add inside a purchase.

   **The empties handed to the supplier** (BR-32). When a line, with its packaging chosen and its
   packs typed, uses a packaging that carries returnables — "Jaba x12" carries 12 "Botella 650ml
   retornable" and 1 "Jaba plástica x12" (BR-31) — the purchase shows **"Envases entregados al
   proveedor"** between the lines and the total, "Lo que llegó trae estos envases. Escribe cuántos
   vacíos le entregaste." It has one row per returnable type, summed over the lines: "Llegaron:
   {count}", and a field "Entregados". The field starts at "Llegaron" and follows the lines until she
   types a number; "Entregué todos" puts every row back to following them, and "No entregué
   ninguno" sets every row to 0. A count over "Llegaron" is refused, "No puedes entregar más de
   {count}.", and the purchase is not recorded until it is fixed. A count above 0 that leaves the
   returnable's stock below 0 only warns: "Hay {stock} en la tienda. Quedará en {after}." Enter in
   an "Entregados" goes to the next one, and from the last to the search field. Past three rows the
   section scrolls inside itself.
   *Added 2026-12-17, decided by the project owner (spec empties-to-supplier). Until then a purchase
   recorded the contents only, and no stock of an empty moved.*
3. The system shows the total, over "Compáralo con el documento del proveedor.", and she compares
   it with the supplier's invoice.
4. On "Registrar compra", in a single transaction (BR-60, ADR-0024):
   - The purchase and its lines are created, with `applied_factor` as a snapshot. The factor is
     read from the packaging **inside the transaction**, not from the line on screen.
   - Stock comes in: `pack_quantity × factor`, one `purchase` movement per line.
   - Each product's `average_cost` is recomputed once (BR-61).
   - Then the empties handed go out: one `purchase` movement of **minus** the count for each
     returnable with a count above 0, with no cost. They change no average cost and add nothing to
     the total (BR-32).
   - The outbox gets a row for the purchase, each line, each movement and each product whose cost
     was written (ADR-0029).
   - **No cash moves**, and no open cash session is needed. Paying the supplier from the drawer is
     a withdrawal recorded in Caja (BR-73).
   - If a packaging changed while she was writing — a different factor, or one that can no longer
     be bought — **the whole purchase is refused** and nothing is written. It stays on screen, and
     the message names the line to review (BR-06).
   - If the returnables the lines carry changed in the catalog while she was writing — a link added,
     removed or changed — **the whole purchase is refused** and nothing is written: "Los envases de
     la compra cambiaron en el catálogo. Revisa la compra y vuelve a registrarla." (BR-06).
5. The screen shows what changed, "Compra registrada · S/ {total}", per product: "{product}:
   {before} → {after} unidades · costo por unidad S/ {before} → S/ {after}", from what was written,
   and under "Se venden bajo el costo:" the packagings still priced under the new cost.
   With empties handed, "Envases entregados" lists each returnable: "{name}: {before} → {after}
   vacíos", where "before" is the stock this purchase's lines left.
   "Nueva compra" starts the next one.

**If the sale price ended up below the new cost**, the system warns. This is the exact moment when
you discover a product is being sold at nearly cost. It warns twice (BR-66): on the line, before
confirming — "{packaging}: precio S/ {price}, costo S/ {cost}. Se vende bajo el costo." — where a
mistyped cost gets caught, and again in the summary after recording. It compares each active
packaging's ambient price with the new cost per unit × its factor, and never blocks.

### Variant: the assistant records the purchase

Recording a purchase shows the cost, so the assistant cannot do it alone (BR-115). In Compras they
see only the authorization panel: "Registrar una compra necesita al administrador. Que escriba su
PIN para autorizar esta compra." The administrator types her PIN in "PIN de {name}" and presses
"Autorizar", enabled once the PIN has 4 digits. A wrong PIN counts towards her wait (BR-117), as at
sign-in. A right one opens the purchase, marked "Autorizada por {name}", and stores her as the
administrator who authorized it.

The authorization is good for **one purchase**, with no time limit. The assistant sees its summary
after recording; "Nueva compra" returns them to the panel. Discarding the purchase also ends it.
**"Cambiar usuario" with a purchase that has a line asks first**, as "Descartar compra" does, and
discards it if she accepts, so its costs do not stay on screen for the next person (BR-115). Decided
2026-12-19; until then it did not ask.

Closing the program with a purchase that has a line asks the same. Decided 2026-12-17.

---

## F6 — Opening and closing the cash session

### Opening

1. After signing in, if there is no open session, it asks for the opening float. She can answer
   "Ahora no" and use the rest of the app (BR-75).
2. No open session, no selling (BR-20).
3. If the open session is from an earlier business day, it leads her to close that one first,
   with its count (BR-76).

### During the day

1. Withdrawals and cash deposits are recorded with a reason (BR-73).
2. A withdrawal larger than the expected cash asks for confirmation (BR-77).

### Closing

1. She chooses "Close session".
2. The system shows, for the **business day** in progress:
   - Total sales and count
   - Breakdown by payment method
   - Withdrawals and cash deposits with their reasons
   - Returnable refunds
   - **Expected cash amount** (cash only, BR-71)
   - The undocumented sales over S/ 5, which called for a Boleta each, and the amount of those up to
     S/ 5, for the day's single Boleta (BR-43)
3. If she issues that Boleta from the book, she says so, and the system fills in the next number of
   the book (BR-41); it is stored in `cash_sessions.consolidated_boleta_*`. Closing without it
   is allowed, and the summary says it was not recorded. A sale documented individually stores
   `issued_document = 'boleta'` instead (BR-41), at checkout (F4) or from Ventas before the close.
4. She counts the drawer and types the counted amount.
5. The system shows the variance. If it does not balance, it shows the difference once more and
   asks her to confirm; then it is stored as-is with an optional note (BR-72). **The system does
   not adjust numbers.**
6. It prints the closing summary (BR-74). If the paper is lost or never came out, "Reimprimir
   último cierre" in Caja prints it again while no session is open.

---

## F7 — Voiding

1. Find the sale by receipt number or from the day's list: the **Ventas** tab, which lists the
   open session's sales, newest first, for both roles.
2. It can only be voided if it belongs to the **current cash session** (BR-24). The assistant voids
   only a sale of their own; the administrator, any (BR-110). A sale with a tab part takes its debt
   back from the customer (BR-24).
3. A written reason is required. The dialog says what to give back, by each way it was paid: the
   cash leaves the drawer, and Yape, Plin and card go back outside the system (BR-24).
4. On confirm, in one transaction: reversing stock movements, reversing cash movement, and
   `status = 'voided'`. A cash refund larger than the expected cash asks to confirm first, as a
   withdrawal does (BR-77); if the drawer changed while the dialog was open, it opens again with
   the reason kept.
5. The receipt number is not reused (BR-25). A receipt still waiting for the printer leaves the
   queue, and "Reimprimir ticket" is no longer offered (BR-24).

---

## F8 — Inventory adjustments

### Stocktake

Administrator only (BR-110), one active product at a time.

1. In the catalog, scan or select the product and click "Contar".
2. Type what was counted. The dialog shows the product's stock and the difference.
   - A product with packs that merchandise arrives in has one field per pack, "{packaging} ({factor}
     u.)", from the largest factor to the smallest, and last "Unidades sueltas". Under them it says
     "Total: {count} unidades". An empty field counts as 0 when another one has a number. Enter goes
     to the next field, and in "Unidades sueltas" it saves. A packaging that is "Solo venta" or
     inactive has no field.
   - Any other product has one field, "Unidades contadas".

   *Until 2026-12-29 this step read "Type the units counted. The dialog shows the product's stock and
   the difference." Decided by the project owner on 2026-12-29 (spec count-in-packs).*
3. Save. The system generates a movement for the difference: `opening_stock` on the product's
   first count, then `adjustment` with reason "stocktake" (BR-65). With no difference, nothing is
   recorded. **It never overwrites stock directly.**

### Shrinkage, own use, external withdrawal

Administrator only (BR-110), one active product at a time.

1. In the catalog, scan or select the product and click "Registrar salida", beside "Contar".
2. Choose the "Tipo de salida": "Merma", "Autoconsumo" or "Salida externa". None is chosen when the
   dialog opens, and a line under it says what the chosen one means. There is no "Ajuste": the
   count is the adjustment (BR-65).
3. Type the "Unidades que salen", from 1 to 99,999, in units and never in packs. The dialog shows the
   stock that will be left. When more leaves than there is, it warns and still saves (BR-23).
4. Write the "Motivo", required for the three (BR-62).
5. Only for "Salida externa", type what was "Cobrado en efectivo", or leave it empty if nothing was
   paid (BR-63). An amount needs the open session of today's business day (BR-20, BR-76). Without
   one the whole exit is refused, and the dialog stays open with what she typed. An amount also needs
   a license for this PC, and is refused in the same way without one (BR-128); with it empty, the exit
   is recorded.
6. Save. In a single transaction (BR-60, ADR-0024):
   - The stock goes out with a movement of the chosen type, which keeps the reason and the product's
     average cost of that moment. The average cost does not change (BR-61).
   - With an amount, the cash comes in as a `cash_movements` row of type `external_withdrawal`, with
     the same reason.
   - The outbox gets a row for each movement (ADR-0029).
7. The catalog says the stock that was left and, with an amount, what came into the drawer.

An exit recorded wrong is not voided yet (item 11 of "Rules not yet decided"): a count corrects the
stock, and a withdrawal in Caja the cash.

*Until 2026-12-17 this section read "Same form, different type. All three require a reason (BR-62).
`external_withdrawal` allows optionally recording an associated cash inflow." Decided by the project
owner on 2026-12-17 (spec stock-adjustments).*

---

## F9 — Tab

### Tab sale

1. At checkout, method "tab" (F3), or the tab amount of a mixed payment. Requires picking a customer
   (BR-80): part of the name or the arrows, then Enter. Enter alone picks nobody. The name that is
   exactly what she typed comes first, then those that start with it.
2. It shows what they will owe, or what stays in their favour. If that exceeds the limit, it warns but allows continuing (BR-82).
3. The sale is recorded normally, but **generates no cash movement** (BR-81).
4. It generates a `charge` in `tab_movements`. The receipt names the customer (BR-85).

### Tab payment

1. From the customer, in the **Clientes** tab, "Cobrar fiado". It needs an open session (BR-83).
2. Amount, up to what the customer owes, and method. Generates a `payment` and a cash movement if it
   was cash.
3. It is not applied to specific sales: the balance is a single number (BR-83).
4. Recorded by mistake, it can be voided with a reason while its session is open (BR-83).

### What was owed before the system

The administrator records it from the customer, "Anotar deuda anterior", with a note (BR-84): a
`charge` with no sale, so the customer has to be allowed a tab (BR-80). A wrong one is voided with a reason and recorded again.

### Customers

The **Clientes** tab lists them with what each one owes, both roles alike. Only the administrator
registers and edits them: name, phone, note, whether they may take a tab and its limit (BR-80).

---

## F10 — First run

1. Setup wizard: trade name, RUC, address, phone, NRUS category, business-day cutoff hour and,
   optionally, the receipt footer (BR-121). Then the administrator, and the recovery code (BR-116).
2. Printer selection from those installed in Windows.
3. Printing a test receipt.
4. License: "Licencia", in the user menu, shows the PC's code to send to the developer, and takes the
   license they answer with (BR-128). It comes after the printer because a new installation has none,
   and cannot sell without it.
5. Backup: nothing to configure. The folder is always `Documentos\LicoreriaSystem\backups`.

These values are **never versioned in git**. They live only in the local database.

Step 1 is three screens, decided by the developer on 2026-12-12: the store's data, the administrator,
and the recovery code. The store's data is saved on "Continuar"; the administrator, on "Ya lo anoté",
once the code is on paper. Closing the app halfway reopens on the first screen whose data is not saved.
From the administrator she can go back to the store's data. After the code she is signed in and lands
on "Impresora", without being asked to open the cash session yet (BR-75).

Steps 2 and 3 exist since 2026-12-11 as the administrator's "Impresora" screen, reached from the
user menu, rather than as a step of the wizard: the printer is chosen again whenever it changes, not
only on the first run. **The printer's name is the one value here kept outside the database**: it is
an app preference of this PC, in `shared_preferences` (CLAUDE.md, prohibition 6 — not domain data),
decided by the developer on 2026-12-11. Until one is chosen, every receipt waits in the queue
(BR-90).

Step 4 exists since 2026-12-25. Both roles may load a license, and no trial starts by itself.

Step 5 exists since 2026-12-13; it was step 4 until 2026-12-25. The copies on the PC start by themselves
(BR-123). What is left for her is to connect a USB stick and take "Copiar a USB" once, in "Respaldo"; after that the stick is recognized (BR-124).
If she does not, the dark bar reminds her after a week (BR-125).

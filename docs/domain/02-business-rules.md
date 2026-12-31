# Business rules

Every rule has a stable identifier (`BR-XX`) so tests and code comments can reference it. If a
rule is not here, it does not exist: ask before inventing it.

---

## 1. Catalog and packagings

**BR-01 — Stock lives in base units.**
Every stored quantity is in individual units. Packagings are a *way of counting*, not a unit of
inventory. Buying 5 packs of 15 bottles records `+75`.

**BR-02 — Price belongs to the packaging, not to the product.**
Selling the unit at S/4.00 and the crate of 12 at S/45.00 is not a discount: they are two
independent prices. There is no price derived from the factor.

**BR-03 — The barcode is optional on a packaging.**
Most shrink-wrapped packs carry no barcode of their own. The intake flow is: scan *one unit* from
the pack → pick the purchase packaging → state how many packs.

**BR-04 — One barcode identifies exactly one packaging.**
If scanning finds more than one match, that is a data error and must be reported, not resolved by
picking the first one.

**BR-05 — Scanning without choosing uses the default packaging.**
Scanning a bottle's EAN-13 adds 1 unit. Selling a crate requires picking the packaging explicitly
or using the grid shortcut.

**BR-06 — Editing a packaging never alters history.**
Changing price, surcharge or factor affects future sales only.

**BR-07 — Returnable and one-way are different products.**
The same brand in a returnable bottle and in a can has its own EAN, price and stock.

**BR-08 — Search by barcode or by name.**
With 50–70 products, name search is a local filter over the in-memory catalog. No full-text index
is required.

---

## 2. Business day

**BR-10 — Reports group by business day, never by calendar date.**
The store sometimes trades until 1 a.m. A sale at 00:30 belongs to the previous day.

```
businessDay(timestamp) = localDate(timestamp − cutoffHour)
```

**BR-11 — The cutoff hour is configurable.**
`store.cutoff_hour`, default 05:00. Chosen during first-run setup, among the whole hours from 2:00 to
9:00.
**It can be changed only until the first cash session is opened** (decided by the developer on
2026-12-12). No sale or session stores its business day: it is worked out from the cutoff, so changing
it later would move what is already recorded to another day.

**BR-12 — It applies everywhere.**
Daily, weekly and monthly reports; cash session close; consolidation of undocumented sales; NRUS
threshold accumulation. Any query that groups by the raw date is a defect.

---

## 3. Chilled sales

**BR-15 — Chilling is a surcharge, not a packaging.**
A chilled bottle and an ambient one are the **same inventory unit**. Only the line price changes.

**BR-16 — The surcharge is absolute per packaging and does not scale with the factor.**
A chilled bottle may add S/1.00 and a chilled crate S/5.00, not S/12.00.

**BR-17 — The toggle only appears if the product allows it.**
`products.is_chillable` governs visibility. A packaging with a null or zero `chilled_surcharge`
does not offer it either.

**BR-18 — The surcharge is persisted in its own column.**
Never folded into `unit_price`. This makes it possible to report the revenue attributable to
chilling.

**BR-19 — The toggle starts in "ambient".**
**Confirmed by the shopkeeper, 2026-12-09:** the chilled toggle is off by default, and she turns it
on per line when the customer wants it cold.

---

## 4. Sale

**BR-20 — Every sale belongs to an open cash session.**
No open session, no selling. The app blocks it and offers to open the session. Selling
also needs a license for this PC (BR-128).

**BR-21 — The sale is persisted before printing.**
Validate → transaction (sale + lines + payments + stock movements + cash movement + outbox) →
confirm → enqueue printing. A printer failure **never** rolls back a sale.

**BR-22 — Payments must balance exactly.**
The sum of `sale_payments` equals the total. Mixed payment is allowed. Change is not persisted.

**BR-23 — Selling without enough stock.**
Decided by the shopkeeper on 2026-12-10, closing undecided question 1. It **warns but allows**, and
stock goes negative. Negative stock indicates unrecorded goods; it is information, not an error to
hide. It shows highlighted in inventory.
- The sale screen warns on the line whose quantity is more than the stock on hand, counting every
  line of the same product in the cart. The warning never blocks the line or the checkout.

**BR-24 — Sales are not edited or deleted, they are voided.**
Voiding generates reversing movements and requires a reason. Only a sale from the **current cash
session** can be voided.
- Every stock movement of the sale is reversed with a `void` movement referenced to it: the
  merchandise comes back in, and the empties she received go back out (BR-32).
- **Only the cash part leaves the drawer**, as a `void` cash movement with the reason. A part paid
  by Yape, Plin or card is given back by the same means, outside the system; the void dialog says
  how much by each. Decided by the developer on 2026-12-11.
- **A cash refund larger than the expected cash asks to confirm first**, as a withdrawal does
  (BR-77): the drawer may hold more than the system computes (BR-72). Decided by the developer on
  2026-12-11.
- A session left open from an earlier business day refuses a void, as it refuses a sale or a
  movement (BR-76): it is closed first.
- **Its receipt stops waiting for the printer.** If it had not printed yet, it leaves the queue with
  the void, and it cannot be reprinted: nobody should be handed a valid-looking receipt for a voided
  sale. Decided by the developer on 2026-12-11 (PR #12 review).
- **A sale with a tab part takes its debt back** from the customer's tab in the same transaction: the
  charge stays in the customer's history, marked as voided. If the customer had already paid it, the
  balance goes below zero, and that is money in their favour (BR-83). Decided by the developer on
  2026-12-12. Until the tab was built that day, such a void was refused (decided on 2026-12-11, PR
  #11 review).
- If the drawer loses cash while the void dialog is open, the refusal at submit reopens the dialog
  with the reason already typed and the BR-77 warning, so she confirms instead of starting over
  (PR #11 review, 2026-12-11).

**BR-25 — The receipt number is global and never reused.**
A voided sale keeps its number. Gaps are normal and auditable.

**BR-26 — Discount exists but is switched off.**
`store.discount_enabled` defaults to `false`. The store does not haggle today. If it ever does, it
is switched on without a migration.

**BR-27 — Payments are in soles only.**
Decided by the shopkeeper on 2026-12-09. Every amount the store charges, receives or refunds is in
soles (PEN): cash, Yape, Plin, card and tab alike. Accepting US dollars is **out of scope**: no
currency field, no exchange rate, no change computed across currencies. This was never listed as an
open question. It is written down so that the absence of a currency column reads as a decision, not
an oversight.

**BR-28 — The price charged is the one at checkout.**
Decided by the shopkeeper on 2026-12-11 (PR #10 review, B1). The cart can stay open while the
catalog is edited in another tab, so a line could otherwise keep the price it had when it was
scanned.
- The cart follows the catalog: a price changed while it is open shows in the cart straight away.
- The sale is written from the catalog as it is **inside** the sale's transaction: price, chilled
  surcharge, deposits and the cost snapshot (`base_unit_cost`, BR-100). If a price changed in the
  moment between her last look and the checkout, the sale is refused with "El precio de … acaba de
  cambiar" and nothing is written; she checks the total and charges again.
- A packaging that is no longer sold (deactivated or deleted, itself or its product) is never sold.
  Its line stays in the cart, marked, and checkout is blocked until she removes it.

---

## 5. Returnables

**BR-30 — A returnable is a product with a deposit price.**
The deposit is the `price` of its packaging with `factor = 1`.

**BR-31 — One packaging may involve several distinct returnables.**
A crate of 12 involves 12 bottles **and** 1 crate. The relation lives in `packaging_returnables`.

**BR-32 — The three counter scenarios.**

| Scenario | Effect |
|---|---|
| Brings the empties and buys (*exchange*) | Charges the contents only. Returnable stock comes in by the empties handed over. |
| Brings no empties and buys | Charges contents + deposits as `is_returnable_line` lines. Returnable stock does not move. |
| Only returns empties | No sale. Returnable stock comes in, cash goes out. |

**What returnable stock counts** — decided by the shopkeeper on 2026-12-10. A returnable's stock is
the **empties on hand** in the store. The full bottle that leaves with the customer is the contents
product's stock, which every sale takes out; the glass is not counted a second time. So:
- an exchange of 12 bottles is `+12` on the bottle;
- buying with no empties moves nothing: the deposits are charged instead;
- a partial exchange of 8 of 12 is `+8`, and 4 deposits are charged (BR-33);
- a refund without a purchase (F4) is `+n`;
- the empties handed to the supplier on a purchase are `−n` (see "The purchase's side", below).

Until 2026-12-10 the second row said "returnable stock goes out", which counted the same bottle
leaving twice. The empties that come in during a sale are a `stock_movements` row of type `sale` with
a **positive** quantity, referenced to the sale, so a later void reverses them with the rest of the
sale's movements. That type was the developer's choice on 2026-12-10: the schema has no other type
for it, and `returnable_refund` is the refund without a purchase.

**The purchase's side: the empties handed to the supplier** — decided by the project owner on
2026-12-17 (spec empties-to-supplier), closing item 10 of "Rules not yet decided". The distributor
takes the empties back when it brings full crates, and they leave the stock of empties:
- **Where she writes them.** Once per returnable type, summed over the purchase's lines, in a section
  of the purchase: "Envases entregados al proveedor". What the lines carry ("Llegaron") is packs ×
  what one pack implies (BR-31), over the lines with a packaging chosen and packs typed. She hands the
  distributor a stack of crates, not crates per brand; the purchase charges nothing for them.
- **It starts at everything the lines carry**, and follows the lines until she types a number. "No
  entregué ninguno" sets every count to 0, "Entregué todos" puts every count back to following the
  lines. Handing them all is the usual case: starting at 0 would leave the stock of empties high
  every time she forgets.
- **Never more than the lines carry**: from 0 to "Llegaron", as the sale's exchange (BR-33). A count
  over it is refused and the purchase is not recorded until it is fixed. Handing extra empties for
  money is the supplier refunding deposits, which moves cash: item 13 of "Rules not yet decided".
- **More than the stock of empties says there are warns and is allowed**, as a sale is (BR-23): the
  empties did leave, and a negative stock says some came in unrecorded. Only a count above 0 warns.
- **An inactive returnable moves all the same**: the stock counts what is in the store, and they left.
  A deleted link, or a link to a deleted product, implies nothing, as in the sale.
- **How it is recorded.** One `stock_movements` row per returnable with a count above 0, of type
  `purchase` with a **negative** quantity, referenced to the purchase, with no cost, in the purchase's
  transaction, after its lines. No average cost is recomputed for it (BR-61), neither the contents'
  nor the returnable's, and the purchase's total does not change. It mirrors the sale: the empties
  that come in during a sale are type `sale`, positive, referenced to the sale. No migration.
- **The deposits the supplier charges for the empties not handed are not recorded** (item 12 of
  "Rules not yet decided"): she types the cost per pack without the deposit, and pays the deposit as
  she pays the rest. A deposit is not merchandise cost: mixed into the cost per pack it would raise
  the average cost.

**BR-33 — Exchange can be partial.**
If 8 of the 12 bottles come back, 4 deposits are charged. The returned amount is captured **per
returnable type**, not as a yes/no.

**BR-34 — Refunding without a purchase takes cash out of the drawer.**
It generates a `cash_movements` row of type `returnable_refund` with a negative amount. It is not
a discrepancy.

**BR-35 — Each returnable's deposit is shown separately.**
Decided by the shopkeeper on 2026-12-09, closing undecided question 6. The crate deposit and the
bottle deposit are quoted and shown as separate amounts, one per returnable type, never as a
single combined deposit. They come from different situations:
- The crate usually comes with beer.
- Returnable soft-drink bottles are handled one by one.

This matches BR-33, which already counts returns per returnable type. UI only: the schema already
stores one `is_returnable_line` line per returnable.

---

## 6. Tax documents

The store is registered under the **Nuevo RUS** and is **not required to issue electronic tax
documents** (art. 3 of *R.S. 279-2019/SUNAT* and amendments — Peruvian tax authority resolution).

**BR-40 — What the system prints is an internal receipt with no tax validity.**
The receipt footer must say so explicitly, so nobody is misled. It also tells the customer to ask
for their Boleta, except when the sale already has one (decided by the developer on 2026-12-12).
That is decided when the receipt is queued, and the stored bytes are what prints (ADR-0027): a
receipt still waiting keeps the line even if the Boleta is recorded meanwhile (accepted by the
developer on 2026-12-12).

**BR-41 — The physical Boleta is recorded, not generated.**
It is filled in from a printer-authorized book; the shopkeeper records its series and number.
Stored as `sales.issued_document = 'boleta'` — the same string `purchases.document_type` uses for a
supplier's Boleta. One document, one value: the two tables are read together in the tax reports.
Decided by the developer on 2026-12-11:
- It is recorded **at checkout** (F4), and the receipt then prints it; or **later, from the sale's
  detail in Ventas**, while the session is open. There it can also be corrected or taken off. A
  voided sale takes none.
  Taking one off in Ventas **asks to confirm first** (decided by the developer on 2026-12-12).
- Both roles may record one, on any sale of the session: it changes nothing in the sale.
  Who recorded, corrected or took off a Boleta later is **not kept** (decided by the developer on
  2026-12-12): it moves no money and no stock, so it is not one of the operations of BR-112.
- **The system fills in the next number** (changed the same day, after the developer's walkthrough):
  the series recorded last, and the number after its highest. She checks it against the paper and
  types nothing. She types the series and number only for the first Boleta, for a new book, or when
  the paper has another number. The paper's number rules: it is printed there beforehand.
  Correcting a Boleta's number does not move the suggestion to its book; recording one, or changing
  its series, does. Taking one off leaves the suggestion to the Boletas still recorded: without the
  only one of a new book, it goes back to the book before (both decided by the developer on
  2026-12-12).
- A refused Boleta says why **in the dialog**, with everything she typed still there.
- A series and number already recorded, on a sale or on a close, are refused. A voided sale keeps
  its number used: that paper left the book.

**BR-42 — Identification threshold: S/700.**
If the total exceeds it and a Boleta from the book is issued, the system requires the customer's
national ID number. Also if the customer asks for it.
The total here is what the customer pays, deposits included. Only a DNI is taken: 8 digits.
**The receipt never prints the DNI** (decided by the developer on 2026-12-11): it belongs on the
paper Boleta, which is the valid document, and a receipt thrown away would leave the customer's data
in sight. The sale's detail in Ventas shows it, to check it.

**BR-43 — Mandatory issuance threshold: S/5.**
Below it, issuance is optional unless the customer demands it. Undocumented sales are consolidated
into a single Boleta at the close of the **business day**; the system computes that amount.
Decided by the developer on 2026-12-11:
- **A sale over S/ 5 with no Boleta is warned about, never blocked.** Checkout says one is due, and
  she can still charge.
- **The single Boleta adds up only the undocumented sales of up to S/ 5.** Each one over S/ 5 called
  for a Boleta of its own, so those are shown on a line apart, with their number and amount, and
  never added to it.
- **Returnable deposits are left out** of both amounts and of the S/ 5 limit (BR-103). A sale of
  deposits alone sold nothing and is not counted.
- The amount covers the **session** being closed, since a business day may have several (F6). It is
  stored whether or not she issued the paper, and the close never waits for it. It can be recorded
  only at the close: afterwards the summary is printed and the session does not change.
- **To confirm with the store's accountant before using it in the store:** that only sales of up to
  S/ 5 may be consolidated, and that a returnable deposit stays off the Boleta. A search of SUNAT's
  pages on 2026-12-11 agrees with the first, but only in old material seen as search extracts
  ([other obligations](https://orientacion.sunat.gob.pe/node/1226)). It found nothing on deposits,
  and no exemption for stores outside Lima: what the NRUS is exempt from is *electronic* issuing.

**BR-44 — NRUS cannot issue invoices.**
The option does not exist in the UI. Not hidden, not conditional.

---

## 7. Tax regime monitoring

This section is not accounting: it is an alarm. Exceeding the threshold without changing regime
triggers retroactive exclusion, with penalties and interest.

**BR-50 — Current thresholds.**

| Concept | Value |
|---|---|
| Category 1 — monthly income or purchases | up to S/5,000 → flat fee S/20 |
| Category 2 — monthly income or purchases | up to S/8,000 → flat fee S/50 |
| Annual income threshold | S/96,000 |
| Annual purchases threshold | S/96,000 |

**BR-51 — Monthly status indicator.**
Month-to-date against S/8,000: green <70%, amber 70–90%, red >90%. And against the current
category's threshold, to advise whether declaring category 2 is warranted.
*Not in this version (decided by the project owner on 2026-12-21).*

**BR-52 — Warning on exceeding the threshold.**
A persistent notice stating that the regime should change from the following month and that she
must consult her accountant. It is not a block.
*Not in this version, with the indicator (decided by the project owner on 2026-12-21).*

**BR-53 — The values are configurable.**
Thresholds and flat fees live in the `parameters` table, not hardcoded. They change by regulation.

---

## 8. Inventory

**BR-60 — The movement is the truth, stock is the cache.**
Every change in holdings inserts a row into `stock_movements` within the same transaction that
updates `products.current_stock`.

**BR-61 — Weighted average cost, recomputed only on purchase.**
If previous stock is zero or negative, the new cost is the purchase cost.
Decided by the project owner on 2026-12-16 (spec merchandise-intake):
- **How it rounds.** A line's cost per unit (`base_unit_cost`) is the cost per pack divided by the
  factor, rounded half up to the céntimo. The line's subtotal is exact: packs × cost per pack. The
  average comes from the exact subtotals of the product's lines in one purchase and is rounded once,
  half up, so it carries no rounding error from each unit and the total matches the supplier's
  document to the céntimo.
- **Once per product per purchase.** The average is recomputed once for each product of the
  purchase, from the stock and the cost read before the purchase's first movement. A product with
  two lines is averaged over the stock it had before either.
- **An average cost of 0 means "no cost yet".** Counted stock carries no cost, so a product whose
  cost is 0 takes the purchase's own cost, as it already does when its stock is zero or less.
  Averaging with it would give a cost near 0 (100 counted and 10 bought at S/ 3.00 give S/ 0.27).
- **A free purchase** (*bonificación*, a cost of S/ 0.00) meets the same case. From zero stock,
  12 units bought at S/ 0.00 leave the cost at 0, and 12 more bought next at S/ 3.00 give S/ 3.00,
  not S/ 1.50. A free purchase over a cost above 0 is averaged as usual and lowers it: S/ 3.00 × 12
  on hand plus 12 free gives S/ 1.50.
- **Only a purchase changes the cost.** A sale, a count or any other movement leaves it as it is.

**BR-62 — Shrinkage, adjustment, own use and external withdrawal require a reason.**
Nothing is recorded without a written reason. These are the ways to reduce stock without a sale,
and the ones that lend themselves to covering shortfalls.
Decided by the project owner on 2026-12-17 (spec stock-adjustments), for shrinkage, own use and
external withdrawal, the three stock exits:
- **Only the administrator records one** (BR-110), from the product in the catalog, beside "Contar",
  one product at a time: an exit can hide a shortfall, as a count can (BR-65).
- **There is no manual adjustment.** The count is the adjustment (BR-65).
- **In units, from 1 to 99,999**, never in packs, and **only of an active product**. The limit and the
  active product are as in the count; how it is typed is not, since a count also takes packs (BR-65).
  An inactive product is reactivated first.
- **More units than there are warns and is allowed**, as a sale is (BR-23): negative stock says that
  goods came in unrecorded.
- **Each exit keeps the product's average cost of that moment** (`base_unit_cost`), 0 when it has no
  cost yet (BR-61), so what left without a sale (BR-104) can be valued later without reading today's
  cost. The average cost itself does not change.
- **An exit is not voided or edited yet** (item 11 of "Rules not yet decided"). A count corrects the
  stock, and a withdrawal or a deposit in Caja the cash, if there was any and only while that cash
  session is open and belongs to today's business day (BR-73). The wrong exit stays in the records.

**BR-63 — Own use and external withdrawal are distinct types.**
`own_use`: consumed by the shopkeeper or her family; no money comes in.
`external_withdrawal`: handed to a third party; may optionally generate a cash inflow.
Decided by the project owner on 2026-12-17 (spec stock-adjustments):
- **The inflow is cash only, and optional.** Only cash enters the drawer (BR-71); a payment by Yape,
  Plin or card, or on a tab, has nowhere to be recorded yet. Left empty, nothing was paid; typed, it
  is more than zero.
- **It is a cash movement of its own type**, `external_withdrawal`, with the exit's reason, written
  with the stock movement in one transaction: both are recorded or neither is.
- **It needs the open session of today's business day** (BR-20, BR-76). Without one, the whole exit is
  refused and nothing is written. With nothing paid, no exit needs a session.
- **It also needs a license for this PC** (BR-128), and is refused in the same way without one. With
  nothing paid, no exit needs it.

**BR-64 — Reorder level alert.**
An active product with `current_stock <= reorder_level` appears in the restocking panel.

**BR-65 — A stocktake is recorded as a movement.**
A count produces a movement for the difference. Stock is never overwritten directly.
Decided by the project owner on 2026-12-14:
- **Only the administrator counts** (BR-110): a count can hide a shortfall, the reason BR-62 gives.
- **A product's first count is `opening_stock`**, with no reason: the product has no `opening_stock`
  movement yet. A later count is an `adjustment`, with reason "stocktake", so the first count is
  never confused with a later correction.
- **Only active products are counted.** An inactive one is counted after reactivating it.

Decided by the project owner on 2026-12-29 (spec count-in-packs):
- **A count can be typed in packs and loose units**, and the system adds them up: 20 boxes of 20 and 7
  loose units are 407. A field left empty counts as 0 when another one has a number.
- **The packs are the product's active packagings with a factor above 1 that are not of type `sale`**:
  the ones a purchase offers, less the loose unit. A product with none is counted in units only.
- **What is recorded stays in base units** (BR-01): one movement for the difference, which does not keep
  how many packs were counted. The total goes from 0 to 99,999 units, however it is typed.

**BR-66 — Warning when price falls below cost.**
If after a purchase any packaging's `price` ends up below the new `average_cost` scaled by the
factor, the system warns.
Decided by the project owner on 2026-12-16 (spec merchandise-intake):
- **It warns twice**: on the purchase line, before confirming, where a mistyped cost gets caught;
  and again in the summary after recording.
- **Per active packaging with a price.** Each one is compared on its ambient `price` against the
  new cost per unit × its factor. The chilled surcharge does not count.
- **It never blocks** the purchase.
- **While the product has no valid line** on the purchase (a packaging chosen, packs from 1 to
  999,999 and a valid cost), there is no warning: an invalid line cannot be recorded.

---

## 9. Cash

**BR-70 — One open session at a time.**
Opening requires an opening float. Closing requires a counted amount.
- The opening float is **more than zero**: the drawer never opens empty. Decided by the developer on
  2026-12-10, during the manual walkthrough of the cash slice, which had accepted S/ 0.00.
- The counted amount at close may be zero: an empty drawer is a count, and the variance shows it.

**BR-71 — Only cash enters the cash count.**
Yape, Plin and card are reported separately and do not affect the physical count of the drawer.

**BR-72 — The variance is recorded, not corrected.**
If it does not balance, it is stored as-is with an optional note. The system does not adjust
numbers.
- Before a count that does not balance is stored, the app shows the difference ("Faltan" or
  "Sobran"), what it expected and what she counted, and asks her to confirm ("Cerrar igual"). If
  she edits the count, the question is withdrawn. A count that balances closes with one press.
  The note stays optional. Decided by the developer on 2026-12-10, during the walkthrough: a typo
  in the count would otherwise be stored as a shortfall, and a close cannot be undone.
- The close is never refused for not balancing: a refusal would make her type the expected figure
  to get out, and hide the one number the owner needs to see.

**BR-73 — Withdrawals and cash deposits require a reason.**
Taking money out to pay a supplier is a `withdrawal` with a reason, not a discrepancy.
- **They also correct a cash amount typed wrong**: a withdrawal, a deposit, the opening float or the cash
  of a stock exit (BR-62). **Only while that session is open and belongs to today's business day**,
  decided by the project owner on 2026-12-23. After the close, nothing is corrected in the next session:
  the difference already stayed in that close (BR-72). A session of an earlier business day takes no
  withdrawal or deposit (BR-76): it is closed with its difference.

**BR-74 — Closing prints the summary.**
Total per payment method, number of sales, expected, counted, variance, undocumented-sales
consolidation (BR-43) and total returnable refunds.
Decided by the developer on 2026-12-11:
- Every withdrawal and cash deposit prints with its reason, under its total.
- With no session open, the cash screen offers **"Reimprimir último cierre"** to both roles. It
  prints the latest close only, marked as a reprint; older closes wait for the reports.
- The undocumented sales print in two lines, up to S/ 5 and over it, with the number of the single
  Boleta or `SIN ANOTAR` (BR-43). Added with the Boleta; the first version left them out, because
  no sale could be documented yet.
- What was sold and the totals per method cover completed sales only (BR-102), with the returnable
  deposits on a line of their own (BR-103). The cash part starts from the cash every sale brought
  in and takes the voided ones back, so it adds up to the expected amount.
- It never opens the drawer, and the close does not wait for it (BR-90).

Decided by the developer on 2026-12-12, with the tab:
- **What went on the tab is a line among the methods, "Fiado", and the total reads "TOTAL
  VENDIDO"**: it is what was sold, not what was collected.
- **What customers paid of their tabs prints apart, by method**, without the voided payments, and
  only when there was any. It is not a sale of the day (BR-81). Its cash has a line of its own in
  the drawer's sum.

Decided by the project owner on 2026-12-17 (spec stock-adjustments):
- **The external withdrawals paid in cash print under "Salidas externas"** (BR-63), between the cash
  deposits and the withdrawals: their total, and under it each one with its reason. The line prints
  only when there was one.

**BR-75 — After signing in with no open session, the app offers to open one.**
Decided by the shopkeeper on 2026-12-10. F6 says the system asks for the opening float on start;
since Phase 2 "start" means "after signing in".
- Right after a sign-in, if no session is open, the app asks for the opening float.
- She can answer **"Ahora no"**: the catalog and everything else that is not selling stays usable.
  Selling still needs an open session (BR-20).
- The question is asked once per sign-in, not every time she returns to the catalog.
- **It is not asked right after the first-run setup** (F10). Decided by the developer on 2026-12-13: the
  catalog is still empty, and opening a session would lock the cutoff (BR-11). It is asked from the next
  sign-in on. An administrator who fills in a missing store (BR-121) is not on the first run: there it is
  asked.

**BR-76 — A session left open from an earlier business day is closed before selling.**
Decided by the shopkeeper on 2026-12-10. If nobody closed the drawer last night, the session that
is still open belongs to an earlier business day (ADR-0030).
- After signing in, the app says so and leads her to close it, with its own cash count.
- Until it is closed, no new sale is recorded on it. Each close then matches one business day.
- The app never closes it on its own: only a person counts the drawer (BR-72).

**BR-77 — A withdrawal larger than the expected cash asks for confirmation.**
Decided by the shopkeeper on 2026-12-10. The expected amount is what the system computes, and the
drawer may hold more (BR-72).
- When a withdrawal is larger than the expected cash, the app shows how much the system expects
  and asks her to confirm.
- If she confirms, the withdrawal is recorded as typed. Any difference shows up in the count at
  close; nothing is adjusted.

**BR-78 — The count at close is one total.**
Decided by the shopkeeper on 2026-12-10. She counts the drawer by hand and types the total. The
system does not ask for bills and coins one by one.

---

## 10. Tab

**BR-80 — A tab requires a registered customer.** There is no anonymous tab.
- The customer also has to be **allowed a tab** (`tab_enabled`). One who is not allowed takes no new
  charge, and can still pay what they owe. An earlier debt (BR-84) is a charge too: the tab has to be
  allowed first. Decided by the developer on 2026-12-12.
- **A new customer starts allowed a tab**: it is what they are registered for. Decided by the
  developer on 2026-12-12.
- **Only the administrator** registers and edits customers, allows them a tab and sets their limit.
  The assistant sells on the tab and takes tab payments. Decided by the developer on 2026-12-12.
- Any part of a sale can go on the tab, the rest paid by any other method (BR-22).

**BR-81 — A tab does not enter the day's cash.**
A `tab` payment generates no cash movement. The tab payment does, when it is made in cash.

**BR-82 — The credit limit warns, it does not block.**
She knows her customers better than the system does.
- **An empty limit, or a limit of zero, is no limit**: the customer can owe any amount and the system
  does not warn. The form says so. Decided by the developer on 2026-12-12.

**BR-83 — Tab payments are independent movements.**
They are not applied to specific sales. The balance is a single number per customer.
Decided by the developer on 2026-12-12:
- A payment is made in cash, or by Yape, Plin or card. The system keeps **how it was paid and who
  took it** (BR-112).
- **It is never more than the customer owes**: it is refused. Only voiding a charge already paid, a
  sale's (BR-24) or an earlier debt (BR-84), leaves a balance in the customer's favour, which their
  next charges use up.
- It needs an open session of today's business day, as a sale does (BR-20, BR-76).
- **A payment recorded by mistake can be voided**, with the rules of a sale (BR-24): while its session
  is open, with a reason, and the assistant only those they took. The debt comes back, and the cash
  goes back out of the drawer. It stays in the history, marked as voided.

**BR-84 — What a customer already owed before the system can be recorded.**
Decided by the developer on 2026-12-12. It is how the notebook's debts get in: a charge with no sale
and a required note. Only the administrator records one, and only for a customer who is allowed a tab
(BR-80). It moves no cash and no stock, so it needs no open session.
- **A wrong one is corrected by voiding it**, with a reason, and recording it again. Only the
  administrator, and at any time: there is no session to be open. It stays in the history, marked
  as voided.

**BR-85 — The receipt of a tab sale names the customer, not their balance.**
Decided by the developer on 2026-12-12. It prints the customer's name and the amount left on the tab.
What they owe in all is left out: a receipt lies around in sight, as the DNI would (BR-42).

**A tab payment prints no receipt** for now, so it does not open the cash drawer either (BR-94).
Decided by the developer on 2026-12-12; it can be added later.

---

## 11. Hardware

**BR-90 — The system operates without a printer.**
If it fails, the sale completes anyway and the receipt stays in the queue, visible and retryable.

**BR-91 — Hardware failures are reported persistently.**
"Out of paper" is actionable and stays visible until resolved. It is not a 4-second toast.

**BR-92 — The scanner is told apart from typing by speed.**
Characters less than ~50 ms apart, terminated by Enter, are a scan.

**BR-93 — An unknown barcode offers to create the product.**
The screen says so under the field and keeps the code there; Enter again, or "Darlo de alta",
opens quick add with the barcode already filled in. This is how the catalog gets built in
practice. (Until 2026-12-10 quick add opened on the first scan; a misread code threw her into a
form. See `docs/plan/status.md`, Decisions made.)

**BR-94 — The cash drawer only opens on cash payments.**
It opens **at checkout, on the first attempt to print the receipt**. If that attempt fails, or the app
closes before it, the receipt prints later **without opening the drawer**: by then nobody is paying,
and five receipts that waited for paper would open it five times. Decided by the developer on
2026-12-11 (PR #12 review). A reprint never opens it.

---

## 12. Reports

**BR-100 — Reports read snapshots, never live joins.**
Every historical report is built from `sale_lines`.
Decided by the project owner on 2026-12-21 (spec business-reports):
- **A product is the same product after a rename.** A report groups its lines by `product_id` and
  names the row with the latest `product_name` sold in the period. No price, cost or name of
  `products` changes a figure.
- **The one exception is "Salidas sin venta"** (BR-104). It reads the product's name, and nothing
  else, from `products`, because `stock_movements` keeps none: a stock exit shows today's name.

**BR-101 — Minimum reports.**
Sales by day, week and month (by business day). Gross margin. Best sellers. Non-moving products.
Sales by payment method. Sales by hour. Revenue from chilled surcharge.
Decided by the project owner on 2026-12-21 (spec business-reports):
- **Periods.** A business day, a week from Monday to Sunday, or a month, each made of business days
  (BR-10); there is no custom range. The reports open on today. Every figure is of the period chosen,
  except the non-moving products.
- **Sold** (*"Vendido"*) is the sum of the merchandise lines of the completed sales, and **sales**
  (*"Ventas"*) is how many there are. Voided sales and deposits are in neither. A sale on the tab
  counts; a tab payment does not. The discount is not read: it is always 0 (BR-26).
- **Gross profit** is, over the merchandise lines with a cost, what they sold for minus
  `base_unit_cost × base_quantity`. It may be negative. **The margin** is that over what those same
  lines sold for, a whole percent rounded half away from zero.
- **A line with no cost** (`base_unit_cost` 0, BR-61) is left out of the profit and the margin, and
  the screen says how much was sold with no cost. With no line with a cost, both read "—". Counted as
  cost 0, it would show a 100% margin.
- **Chilled-surcharge revenue** is `applied_chilled_surcharge × packaging_quantity` over the chilled
  merchandise lines.
- **By day**, in a week or a month: one row for each business day up to today, also with no sales.
- **Best sellers** are ranked by units (`base_quantity`), most first, then by name. Deposit lines are
  left out.
- **Non-moving** (*"Sin movimiento"*) is an active product, not a returnable, with no merchandise line
  in a completed sale in the last 30 business days, today included; a product created since is listed
  too. Most stock first, then by name.
- **By payment method** is what the completed sales were paid with: cash, Yape, Plin, card and tab,
  all five always listed, and their total. It includes the deposits, so the total is what was sold
  plus the deposits collected (BR-103).
- **By hour** is how many sales there were, and what was sold, in each hour of the clock over the whole
  period. Only hours with a sale are listed, starting at the cutoff hour: with 05:00, 00:00 comes after
  23:00.
- **"Exportar CSV"** saves the figures on the screen, one file per table, in
  `Documents\LicoreriaSystem\reports\` (ADR-0031). The name of a file says its table and the first and
  last day of the period; the non-moving products carry today's date. A file of the same name is
  replaced whole, and one that fails leaves the earlier file as it was. The export stops at the first
  file that cannot be saved and names it; the ones already saved stay. Columns are separated by
  semicolons, because a spreadsheet with Windows in Spanish (Peru) opens a file with commas in one
  column.

**BR-102 — Every voided sale is excluded from revenue but stays consultable.**
Decided by the project owner on 2026-12-21 (spec business-reports): the reports list them in
*"Ventas anuladas"*, newest first, in the period the sale was made in, whenever it was voided. Each
one shows its number, date and time, total with its deposits, reason and who voided it. The date and
time are the clock's: a sale made at 00:30 on the 10th is listed on the 9th and says the 10th, 00:30.

**BR-103 — Returnable deposits are not revenue.**
Lines with `is_returnable_line = 1` are reported apart from merchandise revenue. A deposit is
money that may go back out. The sales list's "N ventas · S/ X" follows this rule too: S/ X is what
was sold, deposits left out (decided by the developer on 2026-12-11, from the PR #11 review).
In the reports the deposits collected (*"Depósitos cobrados"*) are a figure of their own, never added
to what was sold (decided by the project owner on 2026-12-21, spec business-reports).

**BR-104 — Own use and external withdrawals are reported separately.**
They are not sales, but they do consume stock. A product that "disappears" without a sale must be
visible.
Decided by the project owner on 2026-12-21 (spec business-reports):
- The reports list them in *"Salidas sin venta"* with the shrinkage, newest first, by business day.
  Each one shows its date and time by the clock (as BR-102), type, product, units, cost and reason.
  The adjustments of a stocktake are not listed.
- **The cost is the one kept when it left** (BR-62), times the units. With no cost yet it reads "Sin
  costo" and adds nothing to the totals.
- Above the list, the total cost of each of the three types, and the cash received for external
  withdrawals (BR-63).

---

## 13. Users

Decided by the shopkeeper on 2026-12-09. The design is in ADR-0036.

**BR-110 — Two roles: administrator and assistant.**
The shopkeeper is the administrator and can do everything. The assistant can do everything
**except**:
- edit products, packagings and prices (creating one mid-sale is the exception, BR-114);
- see reports, costs and margins;
- record purchases without the administrator's PIN (BR-115);
- void a sale someone else recorded;
- register or edit a customer, allow them a tab, set their limit (BR-80), or record what they already
  owed (BR-84);
- void a tab payment someone else took (BR-83);
- choose the receipt printer or print its test page (F10 steps 2 and 3, the "Impresora" screen).
  Decided by the developer on 2026-12-11: it is a setting of the PC, like the users;
- correct the store's data (BR-121);
- see the backups or make one by hand (BR-126);
- count a product's stock (BR-65). Decided by the project owner on 2026-12-14;
- register or edit a supplier (BR-127). Decided by the project owner on 2026-12-16; this list left it
  out until 2026-12-17 (PR #38 audit);
- record a stock exit: shrinkage, own use or an external withdrawal (BR-62). Decided by the project
  owner on 2026-12-17.

They **can** sell, void **a sale of their own** from the current session (BR-24), record withdrawals
and cash deposits, and open and close the cash session. "Their own" was decided by the developer on
2026-12-10: the administrator voids any sale of the current session. Both roles **see** every sale of
the session in the Ventas list; the assistant's void button shows only on their own. Decided by the
developer on 2026-12-11.

Both roles can also retry or **discard** a receipt that did not print, whoever made the sale, and
**no record is kept of who discarded it**: the sale is intact and the receipt can be printed again
from Ventas. Decided by the developer on 2026-12-11 (PR #12 review).

**BR-111 — Each user signs in with their own 4-digit PIN.**
The app asks for it on start and on "Cambiar usuario". The PIN is stored only as a salted hash,
never in plain text and never in `shared_preferences` (ADR-0021 rule 5).
- **"Cambiar usuario" asks before it discards a sale with products in the cart** (decided by the
  owner on 2026-12-19; until then it discarded it without asking): "¿Descartar esta venta? Se pierde
  su línea.", or how many lines it has. "Volver" keeps the same user signed in and the cart as it
  was. "Descartar" discards the cart and signs out. With an empty cart it does not ask, and while
  the sale is being recorded it does nothing. Opening another tab keeps the cart, so it does not ask
  either.
- **Closing the program with products in the cart asks the same** (decided by the owner on
  2026-12-19). "Volver" leaves the program open and the cart as it was; "Descartar" closes it. With
  an empty cart it closes without asking, and while the sale is being recorded it does not close.
- A purchase being written and an unsaved product are asked about the same way (BR-115).

**BR-112 — One shared cash session; every operation records who did it.**
The assistant does not open a shift of their own: BR-70's single open session stays. Every sale,
void, cash movement and tab movement, and the opening and closing of the session, records the user
who did it.
The count at close is one count for the whole drawer.

**BR-113 — A restricted action is hidden, not refused after the fact.**
The assistant does not see the menu entries for the catalog editor or the reports. A screen
reached anyway, for example by a stale route, shows that it needs the administrator rather than
the data.

**BR-114 — The assistant can create an unknown product in the middle of a sale, for later
review.**
Decided by the shopkeeper on 2026-12-09. BR-93 still applies to the assistant: an unknown barcode
opens quick add, and the assistant fills in the name, the category and the price, so the sale is
never held up (vision: the system never prevents a sale; its one exception is BR-128). If no category
fits, they choose the closest one. The category was approved by the owner on 2026-12-23: quick add starts with none chosen
and does not save without one. *Until then this rule named the name and the price only.*
- The product is marked **pending review**.
- The administrator sees the pending products and confirms or corrects them.
- Saving such a product in the product form clears the mark, whatever was changed: also if only a
  packaging was activated or deactivated (confirmed by the owner on 2026-12-19), or nothing at all.
  Nothing else does: not selling it, not deactivating or reactivating it, not reactivating a
  packaging by its barcode in quick add.
- Until then the catalog shows it as **"Por revisar"**, active or not, to both users, and the
  "Por revisar" filter lists the active ones (approved by the owner on 2026-12-14).

This is the only catalog write the assistant can make; editing stays administrator-only (BR-110).

**BR-115 — Purchases are administrator-only, unless the administrator types her PIN on the spot.**
Decided by the shopkeeper on 2026-12-09. Recording a purchase shows the cost, which is what margins
are made of. The assistant cannot open it on their own. If the administrator types her PIN at that
moment, the assistant can record that one purchase. The purchase stores both the user who
recorded it and the administrator who authorized it.
Decided by the project owner on 2026-12-16 (spec merchandise-intake):
- **Where.** The purchase is the sixth tab, **Compras**, after Clientes, and both roles see it, so
  the entry is not hidden from the assistant (BR-113). The administrator writes a purchase with no
  further step. The assistant sees only an authorization panel, where the administrator types her
  PIN; the assistant never sees a cost outside an authorized purchase and its summary.
- **The PIN is checked as sign-in checks it**, by the same code. A wrong PIN counts towards her
  BR-117 wait, a waiting one is told how long, and a right one puts her count back to zero.
- **"Autorizar" stays disabled until 4 digits are typed.** A shorter PIN is never checked and never
  counts towards BR-117, as sign-in checks a PIN only on its fourth digit.
- **The authorization has no time limit.** It covers one purchase and ends when that purchase is
  discarded, when "Nueva compra" is taken after recording, or on "Cambiar usuario". The next
  purchase asks again.
- **The authorized assistant sees the summary** after recording, costs included: it is still the
  purchase that was authorized. "Nueva compra" then returns them to the authorization panel.
- **"Cambiar usuario" asks before it discards a purchase that has a line**, with the question of
  "Descartar compra" (decided by the owner on 2026-12-19; until then it discarded without asking).
  "Volver" keeps the same user signed in and the purchase as it was. "Descartar" discards the
  purchase and its authorization, and signs out, so its costs do not stay on screen for the next
  person. With no line, on the summary or on the authorization panel, it does not ask. While the
  purchase is being recorded, it does nothing.
- **An unsaved change in "Editar producto" is asked about the same way**, with that form's own
  question.

**BR-116 — A forgotten administrator PIN is recovered with a one-time recovery code.**
Decided by the shopkeeper on 2026-12-09.
- The first-run wizard shows a recovery code **once**, for the shopkeeper to keep on paper. **The
  administrator is saved only when she says she wrote it down** ("Ya lo anoté"; decided by the
  developer on 2026-12-12): saved before, closing the app with the code on screen lost it for good.
- The code is stored only as a salted hash, like a PIN.
- Typing it lets her set a new administrator PIN, and then a new recovery code is issued.

No internet and no support call is needed, because the system is offline (vision).

**BR-117 — After five wrong PINs in a row, a user waits before the next try.**
Decided by the shopkeeper on 2026-12-09 (PR #5 review, question 1). Without it, anyone at the
counter could try the administrator's PIN over and over, unseen.
- After the **fifth** wrong PIN in a row for a user, the next try for that user is accepted only
  after **30 seconds**. Each further wrong PIN **doubles** the wait, up to 15 minutes.
- The count and the wait are kept in the database, so restarting the app does not skip them.
- A right PIN, a PIN recovered with the code (BR-116), or a PIN set by the administrator puts the
  count back to zero.
- It never locks anyone out for good: after the wait, the next try is checked as usual.

**BR-118 — Changing an administrator's PIN asks for her current PIN.**
Decided by the shopkeeper on 2026-12-09 (PR #5 review, question 2). If she steps away while
signed in, the assistant must not be able to set her PIN and keep administrator access.
- Changing an **administrator's** PIN from the users screen asks for that administrator's current
  PIN first. A wrong one counts towards BR-117.
- If she forgot it, the way is "Olvidé mi PIN" with the recovery code (BR-116).
- Changing an **assistant's** PIN needs no current PIN: the administrator sets it (BR-110).

---

## 14. Text input

**BR-119 — Free text has a length limit.**
Chosen by the developer on 2026-12-10 (PR #6 review, D12). Without a limit, a key held down or a
paste could store a name that breaks every list and receipt it appears in.
- A **name** (product, packaging, category, user) takes up to **60** characters.
- A **reason or a note** (a cash withdrawal's or deposit's reason, the close's notes) takes up to
  **200**.
- A **barcode** takes up to **32**.
- The **store's address** takes up to **100**, and its **receipt footer** up to **200** (decided by the
  developer on 2026-12-12). Its trade name is a name, and its phone takes **20**, like a customer's.
- A **purchase's document number** takes up to **20** (`TextLimits.documentNumber`). It is a limit
  of its own, not a phone's 20. Decided by the project owner on 2026-12-16 (spec
  merchandise-intake).
- A **supplier's** name is a name (**60**), its **phone** takes **20**, like a customer's, and its
  **note** is a note (**200**). Decided by the project owner on 2026-12-16 (spec suppliers, BR-127).
- The field stops accepting characters at the limit. A counter (`48/60`) appears only from 80% of
  the limit, so a short field shows nothing extra.
- The limit lives in the form field (`TextLimits`). Neither the use cases nor the database check
  it, so text written by another path (the Phase 6 sync, a bulk import) is not cut.
- **A name already longer than the limit** (written by such a path) is cut to the limit by the
  field when she edits it, and the field shows red until then. Chosen by the developer on
  2026-12-10 (PR #8 review, S2): no such name exists today, and only the Phase 6 sync could write
  one.
- A **whole number** (a factor, a reorder level, a quantity of returnables) takes digits only, up
  to **6** (999,999). Like the cap on amounts, it guards against a held key and is not a business
  limit. Chosen by the developer on 2026-12-10 (PR #8 review, S4).
- **The quantity typed in the sale's search field** (`6*`, or digits before a scan) follows the
  same cap: 1 to 999,999. Out of range, it is refused and stays in the field; it never falls back
  to one unit. Unlike the text limits, the sale's use case checks it too, together with a cart
  total no larger than the cap on amounts, because a wrong quantity there becomes stock, cash and
  a sale. Chosen by the developer on 2026-12-11 (PR #10 review, B2 and suggestion 5).

**BR-120 — How a typed amount is read.**
Decided by the developer on 2026-12-12. Until then every comma was a decimal point: `1,526` became
S/ 1.53, and `1,526.50`, as the screen itself shows an amount, was refused. It holds for every field
that takes an amount: the cash session, the checkout and the prices.
- A **comma before exactly three digits** groups the thousands, as the screen shows them: `1,526` is
  S/ 1,526.00 and `1,526.50` is S/ 1,526.50.
- A comma before one or two digits is the decimal separator, like the point: `4,50` is S/ 4.50.
- **More than two decimals are refused**, never rounded: `1.526` is not an amount. So is a comma that
  neither groups nor starts the decimals.

---

## 15. The store's data

Decided by the developer on 2026-12-12, with the plan of the first-run wizard (F10).

**BR-121 — The store's data is captured on first run, and can be corrected later.**
- Trade name, RUC, address and NRUS category are **required**; the phone and the receipt footer are
  optional. The footer is printed under the notice of BR-40, never in its place.
- The administrator corrects them in "Datos de la tienda", in the user menu. The assistant does not
  see it (BR-113). The cutoff hour is the exception: see BR-11.
- **A receipt prints the store's data as it is when the receipt is queued.** Correcting it does not
  change what is already printed, or waiting to print (ADR-0027).
- With users but no store, the **administrator** is asked for the data on signing in. The assistant
  sells meanwhile, and the receipt prints with no header.
- The data is never versioned in git and, for now, never leaves the PC: it writes no outbox row.
  Whether Phase 6 sends it is decided then.

**BR-122 — A RUC has 11 digits, and the last one checks the others.**
The check digit catches nearly every slip while typing it. What the first two digits say about the
taxpayer is not checked.
- It checks the store's RUC (BR-121) and **a supplier's, when one is typed** (BR-127). A supplier
  with no RUC is accepted. Decided by the project owner on 2026-12-16 (spec suppliers): a RUC is a
  RUC, and the check digit catches a slip while typing it.

---

## 16. Backup

Decided by the developer on 2026-12-13, with the plan of the backup. How it is done is in ADR-0041, and how to
put a copy back, in `docs/product/04-restoring-a-backup.md`.

**BR-123 — The system copies its data by itself.**
- It makes a copy **when a cash session closes**, and **when the last copy is of an earlier business day**
  (§2). It looks on start, on every close and every hour, so an app left open for days still copies, and a
  copy that failed is tried again.
- **One copy per business day, the last 14 days.** A later copy of the day takes the place of the earlier one,
  but only once it is whole: a copy that fails never takes the good one with it.
- **A copy dated after today is set apart**: it is not deleted, is not one of the 14, does not go to the stick
  and is not shown as the last one. The PC's clock was wrong when it was made, or is wrong now, and the system
  cannot tell which. Decided by the developer on 2026-12-13. A close dated after now does not count either.
- It does so whoever is signed in, and also with nobody.
- **It never holds up a sale or a close.** A close whose copy fails is a close like any other.
- Before there are users there is nothing to copy.

**BR-124 — The copy on a USB stick starts with a button, and goes on by itself.**
- The first time, the administrator takes "Copiar a USB". With several sticks connected, it asks which.
- From then on the system recognizes that stick by its folder of copies. If it is connected when an automatic
  copy is made, the copy goes there too. A stick that never had one is never written to without being asked.
- **A copy that did not reach the stick is tried again every hour**, while a stick that the system recognizes is
  connected: plugging it in again is enough. Decided by the developer on 2026-12-13.
- The stick also keeps the last 14 days. Nothing else on it is touched.
- Only removable sticks are offered. An external hard disk is not.

**BR-125 — What is missing is said on the dark bar, to both roles.**
- When a copy on the PC fails, when the copy to the stick fails, and when **7 days** go by with no copy on a
  stick. With none ever made, the 7 days count from the oldest copy on the PC. If the last one is dated after
  now, the clock was wrong then, and the notice shows at once.
- Not being able to read the copies, or whether one is due, is said like a copy that failed.
- A failure stays until a copy works. The one of the stick also stays when the app is started again. The one of
  the PC does not need to: on start, a copy that is due is tried again. What is forgotten is a "Copiar ahora" that
  failed with no copy due. Decided by the developer on 2026-12-14.
- One notice at a time, the worst first.
- The assistant sees it too, to tell the administrator.

**BR-126 — Only the administrator sees the backups and makes one by hand.**
- "Respaldo", in the user menu, shows when the last copies were made, and "Copiar a USB", "Copiar ahora" and
  "Abrir carpeta". The assistant does not see it (BR-113).
- **The copy is not encrypted.** Whoever has the stick can read the sales and the customers' data, and the
  screen says to keep it somewhere safe.
- A copy is put back by hand, with the app closed. There is no button for it yet.

---

## 17. Suppliers

Decided by the project owner on 2026-12-16 (spec suppliers). Until then `suppliers` was the one table
with no rule of its own.

**BR-127 — The administrator registers the suppliers, and a purchase may name one.**
- **Only the administrator registers and edits a supplier** (BR-110): in "Proveedores", a sub-screen
  of Compras, or with "Nuevo proveedor" beside the purchase's "Proveedor". The assistant sees
  neither (BR-113). An assistant authorized for a purchase (BR-115) chooses among the suppliers
  there are.
- **Its fields**: a name, required; a RUC, optional, checked by BR-122 when one is typed; a phone and
  a note, both optional. Their limits are BR-119's: 60, 20 and 200. Text is trimmed, and an
  optional field left empty is stored empty.
- **No two suppliers not deleted share a name or a RUC.** Names are compared ignoring case, accents
  and the spaces around them. Editing a supplier without changing its name or RUC is not a
  duplicate of itself. Two equal names cannot be told apart in the picker, and one RUC is one
  taxpayer.
- **The supplier is optional on a purchase, and never carried to the next.** Every purchase starts
  with "Sin proveedor": the first one, the one after "Nueva compra", after a discard and after
  "Cambiar usuario". A supplier that is no longer there when the purchase is recorded (deleted
  meanwhile, for example by a later sync) refuses the whole purchase, and nothing is written.
  Purchases recorded before keep no supplier.
- **A supplier is not deleted or deactivated yet.** A misspelled one is corrected with "Editar". The
  table has no `is_active`, and no rule says what a deleted supplier's purchases show.

---

## 18. License

Decided by the project owner on 2026-12-23 (issue #93) and 2026-12-25 (spec store-license). How it is
signed, kept and checked is ADR-0043.

**BR-128 — Selling needs a license for this PC.**
The developer issues it. It names one PC and the last day it covers, and the app checks its signature with
no internet. It is the one exception to "the system must never prevent a sale" (vision), accepted by the
project owner on 2026-12-23.
- **Days are business days** (BR-10), so a license never ends in the middle of a night of sales.
- The app warns from 15 days before the last day. After it there are **7 days of grace** with everything
  working.
- **With no license, or after the grace, two things are refused**: recording a sale, whatever it is paid
  with, and money taken in a "Salida externa" (BR-63). Everything else works, taking a tab payment included.
- A new installation has no license, and no trial starts by itself.
- **Both roles may load a license.** The one issued last is the one that counts: an earlier one never
  replaces it.
- **Renewing adds a year to the old date**, also during the grace. After the grace, the year counts from the
  day the new license is issued.
- **A clock set back does not make it last longer**: on a day that the app already left behind, it does not
  sell until the clock is right.

---

## Rules not yet decided

**Do not resolve these on your own.**

1. ~~Is selling with negative stock allowed, or blocked? (BR-23 proposes allowing it)~~ **Decided
   2026-12-10: allowed, with a warning.** See BR-23.
2. ~~Does the chilled toggle start chilled or ambient? (BR-19 assumes ambient)~~ **Decided
   2026-12-09: ambient**, the toggle is off by default. See BR-19.
3. Can a sale from an already-closed business day be voided, and with what authorization?
4. ~~Is a PIN or separate users needed if her assistant serves customers?~~ **Decided
   2026-12-09: separate users, each with a PIN, and one shared cash session.** See §13,
   BR-110 to BR-116, and ADR-0036. BR-117 and BR-118 were added the same day, from the PR #5
   review.
5. Are returnables tracked as lent per customer, or only as global stock?
6. ~~Are the crate deposit and the bottle deposit quoted separately or as a single amount? Affects
   the UI only, not the schema.~~ **Decided 2026-12-09: separately.** See BR-35.
7. Do prices change by hour or by day of week? (assumed: no)
8. Does she sell bundles or promotions made of several products? (assumed: no)
9. How is a purchase recorded wrong corrected? Added 2026-12-16 (spec merchandise-intake). There is
   no edit and no void of a purchase yet: undoing a weighted average is not a reversing movement,
   and it needs a rule of its own. Meanwhile the stock is corrected with a count (BR-65); the cost
   is not.
10. ~~Does a purchase move the empties handed to the supplier? Added 2026-12-16 (spec
    merchandise-intake). Today a purchase records the contents only: no stock of an empty moves, and
    nothing makes the stock of empties go down. **Placed 2026-12-17**, by the project owner (spec
    stock-adjustments): it is a step of its own in Phase 4, right after the stock exits, and it goes
    on the purchase, because the empties leave when the purchase arrives, not as a loose exit. How
    the purchase records them is still to decide. *Until then this item ended "It becomes a step of
    its own in Phase 4, or part of the step for shrinkage and adjustments."*~~ **Decided 2026-12-17:
    yes, out of the stock of empties**, by the project owner (spec empties-to-supplier): she writes
    once per returnable type how many empties she handed, from 0 to what the lines carry, starting at
    all of them, and each count above 0 is a `purchase` movement with a negative quantity and no cost.
    The empties did leave the store, and nothing else ever took them out of its stock. See BR-32, "The
    purchase's side".
11. How is a stock exit recorded wrong undone? Added 2026-12-17 (spec stock-adjustments). There is no
    void and no edit of a shrinkage, an own use or an external withdrawal yet: voiding one needs a
    list of exits to void from, and the catalog has no history of movements. Meanwhile the stock is
    corrected with a count (BR-65), and the cash, if there was any, with a withdrawal or a deposit
    (BR-73); the wrong exit stays in the records. **The cash part decided 2026-12-18**, by the project
    owner, on PR #44, and recorded on the audit of #45: an amount typed too high is corrected with a
    withdrawal for the difference, and one typed too low with a deposit, each with its reason. *Until
    then this item named the withdrawal only.* **Only while that cash session is open, decided
    2026-12-21**, by the project owner: once it is closed, nothing is corrected in the next one,
    because the difference already stayed in that close (BR-72), and correcting it again would leave a
    false difference in the next. **And only while it belongs to today's business day, decided
    2026-12-23**, by the project owner: one left open from an earlier day takes no withdrawal or deposit
    (BR-76). *Until then this item named only the close.* How the exit itself is undone is still to
    decide.
12. Does the purchase record the deposits the supplier charges for the empties not handed? Added
    2026-12-17 (spec empties-to-supplier). Today it does not: she types the cost per pack without the
    deposit, and pays the deposit as she pays the rest. There is no column for it, which is a
    migration, and a deposit is not merchandise cost: mixed into the cost per pack it would raise the
    average cost (BR-61).
13. How does the supplier refunding deposits get recorded, for empties handed without a purchase or for
    more than a purchase's lines carry? Added 2026-12-17 (spec empties-to-supplier). Today a purchase
    hands at most what its lines carry (BR-32), and nothing else takes empties out for money. It moves
    cash, and needs a rule of its own.

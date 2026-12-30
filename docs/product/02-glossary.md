# Glossary

The project's naming authority. Code uses exactly these terms.

Every entry has three parts:

- **The English term** and its code identifier — what you write.
- ***"the Spanish word"*** — what the shopkeeper says. Requirements arrive in her vocabulary, and
  this is the bridge back to it. When she says *"me quedan tres jabas"*, you need to know that is
  `Crate`.
- The definition.

If a domain concept is not here, **do not name it yourself**: ask, and add it.
`lexicon.md` is the ES → EN translation authority and stays in sync with this file.

---

## Catalog

**Product** — *"producto"*
Inventory unit. The thing you count. `Cerveza Pilsen 650ml retornable` is one product; the same
brand in a can is a different product.
→ `Product`

**Packaging** — *"presentación"*
The form in which a product is bought or sold, with its conversion factor and its own price.
`Unidad`, `Six-pack`, `Paquete x15`, `Jaba x12`.
→ `Packaging` — never `Presentation`, see false friends

**Factor** — *"factor"*
How many base units a packaging contains. The loose unit has factor 1; the crate of 12 has factor
12.
→ `factor`

**Base unit** — *"unidad base"*
The individual unit in which all stock is carried. Stock is never stored in packs.
→ `baseQuantity`

**Category** — *"categoría"*
Catalog grouping for the POS grid: Cerveza, Ron, Gaseosa, Agua, Envases.
→ `Category`

**Barcode** — *"código de barras"*
→ `barcode`

**Quick add** — *"alta rápida"*
Creating a product from the sales screen when scanning an unknown barcode.
→ `quickAdd`

**Packaging returnable link** — *no shopkeeper-facing name; structural only*
One row of `packaging_returnables`: which returnable a packaging implies, and how
many (BR-31). A crate of beer links to two: 12 bottles and 1 crate. Added
2026-08-16, when Phase 1 first read and wrote this table through the repository —
Phase 0 never consumed it as a domain concept.
→ `PackagingReturnable`

**Product with packagings** — *"producto con sus presentaciones"*
The read model the catalog listing and the POS grid consume: one product together with the
packagings that belong to it. It is an **aggregate**, not a table, and it is the one case in the
catalog where ADR-0023 rule 2 justifies a type of its own — it collapses two tables into the shape
the screen actually needs. Added 2026-08-15, when Phase 0 needed to name it.
→ `ProductWithPackagings`

---

## Chilling

**Chilled** — *"helada"*
Sold cold, with a surcharge.
→ `isChilled`

**Ambient** — *"al tiempo"*
Sold at room temperature, no surcharge. This is the base state.
→ absence of `isChilled`

**Chilled surcharge** — *"recargo por frío"*
Absolute amount added to a packaging's price when sold chilled. Does not scale with the factor.
→ `chilledSurcharge`

**Chillable** — *"permite frío"*
Whether the product offers the toggle at all.
→ `isChillable`

---

## Returnables

**Returnable** — *"envase"*
A returnable container with value of its own: glass bottle or plastic crate. It is a product with
`isReturnable = true`.
→ `Returnable` — never `Container`, see false friends

**Crate** — *"jaba"*
The plastic case that holds returnable bottles. Note that Spanish *"caja"* is reserved for the
disposable cardboard box, and also means the cash register — context disambiguates it for her, not
for us, which is why we use `Crate`.
→ in code it is a `Product` with `isReturnable = true`

**Deposit** — *"depósito"*
Amount charged for a returnable when the customer takes it away. Refunded on return. It is not
merchandise revenue.
→ `deposit`

**Exchange** — *"canje"*
Handing over empty returnables to avoid paying the deposit on a purchase. Can be partial.
→ `exchange`

**Returnable refund** — *"devolución de envase"*
Bringing empties back without buying anything. Cash leaves the drawer.
→ `returnableRefund`

**Returnables handed to the supplier** — *"envases entregados al proveedor"*
The empties she gives the distributor when it brings a purchase, written once per returnable type on
the purchase, from 0 to what its lines carry (BR-32). They leave the stock of empties; no cash
moves. Not an *exchange*, which is the customer's at the counter. Added 2026-12-17.
→ `HandedReturnable` (one returnable's row on the purchase), `RecordedPurchase.handedReturnables`

---

## Sale

**Sale** — *"venta"*
A complete counter transaction. A sale has lines, payments and a receipt.
→ `Sale`

**Sale line** — *"línea"*
Each row of a sale: product, packaging, quantity, price.
→ `SaleLine`

**Cart** — *"carrito"*
The set of lines under construction, before charging. Not persisted until checkout.
→ `Cart`

**Checkout** — *"cobro"*
The act of taking payment and closing the sale.
→ `Checkout`

**Receipt** — *"ticket"*
Internal printed slip, **with no tax validity**. Do not call it a Boleta.
→ `Receipt`

**Boleta** — *"boleta"*
Physical tax document from the SUNAT-authorized book. The system only records its series and
number; it neither generates nor prints it. **Not translated** — see false friends.
→ `Boleta`; on the sale, `issuedDocument`, `documentSeries`, `documentNumber`

**Boleta book** — *"talonario"*
The printer-authorized book the Boletas are filled in from. The system knows the thresholds and the
next number, which it fills in (BR-41).
→ `BoletaBook`

**Undocumented sales** — *"ventas sin boleta"*
Completed sales with no Boleta of their own. Those of up to S/ 5 go on the day's **consolidated
Boleta** (*"boleta única"*), recorded at the close (BR-43).
→ `UndocumentedSales`, `consolidatedBoleta`

**Void** — *"anular"*
Cancelling a sale that was already recorded, generating reversing movements. Sales are never
edited or deleted.
→ `void`, `voidSale`

**Discount** — *"descuento"*
Reduction on a sale total. **Exists in the schema but is switched off**
(`store.discountEnabled`, default `false`): the store does not haggle today. No UI is built for it
until it is switched on (BR-26). Not to be confused with the chilled surcharge, which adds.
→ `discount`

**Change** — *"vuelto"*
Cash returned to the customer. Computed, shown, and not persisted.
→ `change`

---

## Payment methods

**Cash** — *"efectivo"*
The only method that enters the cash count (BR-71).
→ `cash`

**Yape** — *"Yape"*
Peruvian mobile wallet. Recorded as a payment method but **does not affect the physical count of
the drawer**. Proper noun, **not translated**.
→ `yape`

**Plin** — *"Plin"*
The other Peruvian mobile wallet. Same treatment as Yape, and recorded separately because she
tells them apart. Proper noun, **not translated**.
→ `plin`

**Card** — *"tarjeta"*
Payment on a bank terminal outside the system. The amount is recorded; the system does not
integrate with the terminal.
→ `card`

---

## People

**Customer** — *"cliente"*
The person buying. **Only recorded when needed**: for a tab (BR-80), or to put an ID number on a
Boleta above the threshold (BR-42). An ordinary counter sale is anonymous and creates no customer.
Not to be confused with the **shopkeeper**, who is the owner operating the system.
→ `Customer`

**Shopkeeper** — *"la dueña"*, *"la usuaria"*
The owner who runs the store and operates the system. Appears throughout the product docs as the
person whose time the UI is spending. In the system she is the user with the **administrator**
role. Until 2026-12-09 she was the only user and was not modelled; see ADR-0036.
→ a `User` with `UserRole.admin`

**User** — *"usuario"*
A person who signs in to the system with their own PIN. There are two roles. Added 2026-12-09,
ADR-0036.
→ `User`

**Administrator** — *"administrador"*
The role that can do everything. It is the shopkeeper's role.
→ `UserRole.admin`

**Assistant** — *"asistente"*
The role for the person who occasionally covers the counter. It can sell, void, take cash out
and close the cash session, but **cannot edit products or prices, nor see reports or margins**
(decided 2026-12-09), and **cannot record purchases** unless the administrator types her PIN on
the spot (BR-115).
→ `UserRole.assistant`

**Pending review** — *"pendiente de revisión"*
The mark on a product the assistant created mid-sale (BR-114). The administrator confirms or
corrects it, and saving it in the product form clears the mark. On screen it reads *"Por revisar"*.
→ `products.pending_review`

**Recovery code** — *"código de recuperación"*
The one-time code shown to the shopkeeper when her administrator user is created, for her to
write on paper, so a forgotten administrator PIN can be reset (BR-116). It is the last screen of the
first-run setup. Resetting the PIN issues a new code. Stored only as a salted hash.
→ `recoveryCode` / `users.recovery_hash`

**PIN** — *"PIN"*
The 4-digit code a user types to sign in. Stored only as a salted hash. Two users may have the
same PIN: the user is picked by name first, so the PIN never identifies anyone (decided
2026-12-09).
→ `pin` / `users.pin_hash`

**PIN wait** — *"espera tras PIN incorrectos"*
After five wrong PINs in a row, the user waits before the next try: 30 seconds, doubling with every
further wrong PIN up to 15 minutes (BR-117). A wait, never a lock-out: after it, the next PIN is
checked as usual, and a right one clears the count. Kept in the user's row so closing the app does
not clear it. Not a sync concern: both columns are local state.
→ `PinAttemptRules` / `users.failed_pin_attempts`, `users.pin_locked_until`

**Current user** — *"quién atiende"*
The user signed in right now: the person at the counter. Held in memory only, never in the
database, and forgotten on "Cambiar usuario" or when the app closes (ADR-0036 rule 3). What
someone records is stamped with this user's id.
→ `CurrentUser` (service in `core/auth/`)

**Switch user** — *"Cambiar usuario"*
Signing the current user out so the other can sign in, without closing the app or the cash
session (ADR-0036 rule 3).
→ `CurrentUser.signOut`

**Permission** — *"permiso"*
Something only some roles may do. A fixed list in code, derived from the role alone (ADR-0036
rule 2). Not a table and not configurable.
→ `Permission` (`editCatalog`, `viewReports`, `recordPurchases`, `manageUsers`, `manageSuppliers`)

**Supplier** — *"proveedor"*
Who supplies the merchandise.
→ `Supplier`

---

## Tab

**Tab** — *"fiado"*
Informal running credit for a known customer, paid later. Does not enter the day's cash.
→ `Tab`

**Charge** — *"cargo"*
A tab movement that increases the balance, normally originated by a sale.
→ `charge`

**Payment** — *"abono"*
Partial or total settlement of a tab debt.
→ `payment`

**Prior debt** — *"deuda anterior"*, *"lo del cuaderno"*
What a customer owed before the system: a charge with no sale and a note saying where it comes from
(BR-84).
→ `priorDebt`

**Balance** — *"saldo"*
A single number per customer. Below zero it is in their favour (BR-83).
→ `balance`

**Credit limit** — *"límite de crédito"*
Warns, does not block (BR-82).
→ `creditLimit`

---

## The store

**Store** — *"la tienda"*, *"el negocio"*
The business itself: trade name, RUC, address, phone, NRUS category, cutoff hour and receipt footer.
There is one. On screen, "Datos de la tienda" (BR-121). Added 2026-12-12.
→ `Store`

**Trade name** — *"nombre comercial"*
The name customers know the store by. It heads the receipt. Not the taxpayer's legal name.
→ `tradeName`

**Receipt footer** — *"mensaje al final del ticket"*
Optional text of hers under the receipt's fixed notice (BR-40).
→ `receiptFooter`

**First-run setup** — *"configuración inicial"*
What the system asks for before anyone can sign in: the store's data, the administrator and the
recovery code (F10). Also "the first-run wizard" in these documents. Added 2026-12-12.

## Time

**Business day** — *"día operativo"*
The grouping unit for every report and for the cash session close. Starts at the configured cutoff
hour (default 05:00) and ends at the same hour the next day. A sale at 00:30 belongs to the
previous business day. **Never group by calendar date.**
→ `businessDay`

**Cutoff hour** — *"hora de corte"*
The moment a new business day begins. Configurable in `store`.
→ `cutoffHour`

---

## Reports

**Report** — *"reporte"*
What the administrator reads of a period, on the screen "Reportes" (BR-101). Added 2026-12-21.
→ `PeriodReport`

**Period** — *"periodo"*
The business days a report covers: one day, a week from Monday to Sunday, or a month.
→ `ReportPeriod`, `ReportPeriodKind`

**Sold** — *"vendido"*
The merchandise of the completed sales of a period. No deposits, no voided sales.
→ `sold`

**Gross profit** — *"ganancia bruta"*
What the lines with a cost sold for, minus their cost.
→ `grossProfit`

**Margin** — *"margen"*
The gross profit over what those same lines sold for, as a whole percent.
→ `marginPercent`

**Sold without cost** — *"vendido sin costo"*
What was sold of lines with no cost yet, left out of the profit and the margin.
→ `soldWithoutCost`

**Chilled revenue** — *"por frío"*
What the chilled surcharge brought in.
→ `chilledRevenue`

**Deposits collected** — *"depósitos cobrados"*
The deposits charged in the period's sales, shown apart from what was sold (BR-103).
→ `depositsCollected`

**Best sellers** — *"más vendidos"*
The products of the period, ranked by units.
→ `BestSeller`

**Non-moving product** — *"sin movimiento"*
An active product with no sale in the last 30 business days, returnables left out.
→ `NonMovingProduct`

**Sales by payment method** — *"por método de pago"*
What the completed sales of a period were paid with, deposits included. For the tab, what was sold on
it, not what was paid back.
→ `PaymentTotal`

**Sales by hour** — *"por hora"*
What sold in each hour of the clock, over all the days of a period.
→ `ReportHour`

**Voided sale** — *"venta anulada"*
A sale taken back. It is not in what was sold, and the reports list it apart (BR-102).
→ `VoidedSale`

**Exits without a sale** — *"salidas sin venta"*
The stock exits of a period, as the reports list them (BR-104). See **Stock exit**.
→ `StockExit`

**Exit totals** — *"costo de mermas"*, *"costo de autoconsumo"*, *"costo de salidas externas"*, *"cobrado en efectivo"*
What the stock exits of a period cost, by type, and the cash received for the external withdrawals.
→ `StockExitTotals` (`shrinkageCost`, `ownUseCost`, `externalWithdrawalCost`, `cashReceived`)

**Export** — *"exportar"*
Saving the tables of a period as CSV files, which a spreadsheet opens.
→ `exportReport`

---

## Cash

**Cash session** — *"sesión de caja"*
The period between opening and closing the register. Every sale belongs to one.
→ `CashSession`

**Earlier-day session** — *"caja de un día anterior"*
A cash session still open whose opening falls in a business day before the current one: nobody
closed the drawer last night. It must be closed with its count before selling; it is never closed
on its own (BR-76).
→ `isFromEarlierDay`

**Cash count** — *"arqueo"*
The act of counting physical cash and comparing it with the expected amount. Happens at close, and
is one total, not a count by denomination (BR-78).
→ `CashCount`

**Opening float** — *"monto inicial"*
Cash placed in the drawer when opening the session.
→ `openingFloat`

**Expected amount** — *"monto esperado"*
What should be in the drawer according to the system.
→ `expectedAmount`

**Counted amount** — *"monto contado"*
What is actually there, according to the shopkeeper's count.
→ `countedAmount`

**Variance** — *"diferencia"*
`counted − expected`. Can be negative. It is recorded, not corrected.
→ `variance`

**Withdrawal / Cash deposit** — *"retiro"* / *"ingreso"*
Cash leaving or entering that is not a sale: paying a supplier, bringing small change. Both require
a reason.
→ `withdrawal`, `cashDeposit`

**Overdraw** — *"retirar más de lo que hay"*
A withdrawal larger than the expected amount. Allowed, because the drawer may hold more than the
system knows, but only after she confirms; the difference then shows in the count at close
(BR-77). Added 2026-12-10, after the PR #6 review found the term in the code and not here.
→ `allowOverdraw`

**Cash drawer** — *"gaveta"*, *"cajón"*
The physical drawer, opened by a pulse from the receipt printer. Only opens on cash payments
(BR-94).
→ `openCashDrawer`

---

## Inventory

**Stock movement** — *"movimiento de stock"*
Every change in holdings. The source of truth for inventory.
→ `StockMovement`

**Shrinkage** — *"merma"*
Loss from breakage, expiry or theft. Requires a reason.
→ `shrinkage`

**Adjustment** — *"ajuste"*
Stock correction. A stocktake records one for a product already given its opening stock (BR-65).
Requires a reason.
→ `adjustment`

**Own use** — *"autoconsumo"*
Merchandise consumed by the shopkeeper or her family. Leaves stock with no sale and no income.
→ `ownUse`

**External withdrawal** — *"salida externa"*
Merchandise handed to a third party away from the counter. May or may not generate cash income.
→ `externalWithdrawal`

**Stock exit** — *"salida de stock"*
Merchandise that leaves the store without a sale: shrinkage, own use or an external withdrawal, the
three together (BR-62). A count is not one (BR-65), and neither is a *"retiro"*, which is cash
leaving the drawer (`withdrawal`). Added 2026-12-17.
→ `StockExit` (`StockExitType`, `recordStockExit`)

**Opening stock** — *"inventario inicial"*
The movement that loads holdings for the first time, when the system goes live. Its own type, not
an `adjustment`, so the first count is never confused with a later correction.
→ `openingStock`

**Stocktake** — *"conteo físico"*
Counting the units on the shelf and recording the difference: as opening stock on a product's
first count, as an adjustment after that (BR-65).
→ `stocktake`

**Countable pack** — *no shopkeeper-facing name*
A packaging that a stocktake can be typed in: active, with a factor above 1, and whose type is not
`sale`. They are the ones a purchase offers, less the loose unit (BR-65). Added 2026-12-29.
→ `countablePack`

**Loose units** — *"unidades sueltas"*
The units of a stocktake that are typed outside any pack (BR-65). Added 2026-12-29.
→ `looseUnits`

**Average cost** — *"costo promedio"*
Cost per base unit, recomputed as a weighted average on each purchase.
→ `averageCost`

**Reorder level** — *"stock mínimo"*
Threshold at or below which an active product appears in the restocking panel (BR-64:
`current_stock <= reorder_level`). Read "at or below": a product exactly at its level already
qualifies. Said "below" until 2026-12-09, which disagreed with BR-64 (PR #3 review S8).
→ `reorderLevel`

**Needs restocking** — *"por reponer"*
An active product at or below its reorder level (BR-64). It names the catalog's "Por reponer"
filter, and the restocking panel BR-64 describes. An inactive product never needs restocking: nobody
restocks what the store stopped selling.
→ `needsRestock` (`Product`), `CatalogFilter.restock`

---

## Purchases

**Purchase** — *"compra"*
Merchandise intake from a supplier.
→ `Purchase`

**Cost per pack** — *"costo por empaque"*
What the supplier charges for one pack, typed on the purchase line. It is not stored:
`purchase_lines` keeps `base_unit_cost` (rounded) and `subtotal` (exact), and the cost per pack is
`subtotal / packaging_quantity`.
→ `costPerPack`

**Authorization** — *"autorización"*
The administrator's PIN typed on the spot so the assistant can record one purchase (BR-115). Only
the core PIN check creates one.
→ `AdministratorAuthorization`

---

## Tax regime

**NRUS** — *"NRUS"*
*Nuevo Régimen Único Simplificado*, the simplified Peruvian tax regime the store is registered
under. **Not translated.**
→ `nrus`

**NRUS category** — *"categoría NRUS"*
1 or 2, depending on monthly income level. Determines the flat fee.
→ `nrusCategory`

**Threshold** — *"tope"*
Monthly (S/8,000) or annual (S/96,000) NRUS income limit. The values live in the `parameters`
table, never in code: they change by regulation (BR-53).
→ `threshold`

**Flat fee** — *"cuota"*
The fixed monthly amount owed for the category.
→ `flatFee`

**RUC** — *"RUC"*
Peruvian taxpayer identification number. **Not translated.**
→ `ruc`

**SUNAT** — *"SUNAT"*
The Peruvian tax authority. **Not translated.**

---

## License

**License** — *"licencia"*
What lets one PC sell until a date. The developer issues it, and the app checks its signature with no
internet (BR-128, ADR-0043). On screen, "Licencia". The municipal *"licencia de funcionamiento"* of a
store is another thing, and is not modelled. Added 2026-12-25.
→ `License`, `LicenseStatus`

**PC code** — *"código de la computadora"*
The sixteen characters that tell one PC from another, which a license names. On screen, "Código de esta
computadora". Added 2026-12-25.
→ `pcCode`

**Grace period** — *"días de gracia"*
The 7 days after the last one a license covers, with everything still working. Added 2026-12-25.
→ `gracePeriod`

---

## Local infrastructure

Technical terms used as if they were domain terms, which is why they are here.

**Print queue** — *"cola de impresión"*
Persistent list of receipts pending printing. A sale enqueues its receipt and is done; if the
printer fails the receipt stays in the queue, visible and retryable, and the sale is not rolled
back (BR-90, ADR-0027).
→ `PrintQueue`

**Closing summary** — *"cierre de caja"* (the paper)
What prints when a cash session is closed: what was sold, by payment method, every withdrawal and
cash deposit with its reason, and the count (BR-74). It is not a receipt: no customer sees it. Each
of its withdrawals and cash deposits is a closing movement. Added 2026-12-11.
→ `ClosingSummary`, `ClosingMovement`

**Print job** — *"ticket sin imprimir"*, *"ticket en cola"*
One entry of the print queue, as the shell and the queue dialog show it: which receipt it prints,
whether it is waiting, being retried or `failed`, how many attempts it took and why the last one
failed. She never sees the word; she sees "2 tickets sin imprimir". Added 2026-12-11.
→ `PrintJob`

**Queued print** — no Spanish word: she never sees it
The bytes of one print job, ready to send to the printer, with its id and the attempts made so far.
What the worker takes from the queue; the receipt was rendered to these bytes once, when it was
queued (ADR-0027). Added 2026-12-11.
→ `QueuedPrint`

**Backup** — *"respaldo"* (the screen and the whole), *"copia"* (each one)
A whole copy of the database on one business day, made by the system itself (BR-123). Added 2026-12-13.
→ `backup`, `BackupStatus`, `AutomaticBackup`

**USB stick** — *"memoria USB"*
Where the copies that survive the PC go (BR-124). One that already holds copies is recognized by itself. Not an
external hard disk. Added 2026-12-13.
→ `UsbDrive`

**Outbox** — *"outbox"*
Table where every syncable operation leaves a record, written **in the same transaction** as the
operation (ADR-0029). Present from v1 so we never migrate with real data on top, and filling since
Phase 1 — Phase 6 is when something starts draining it, not when it starts being written.
→ `syncOutbox`

---

## False friends

The obvious translation is wrong in these ten cases. They are documented so nobody reverts them.

| Do not use | Use | Why |
|---|---|---|
| `Presentation` | `Packaging` | Collides with the `presentation/` layer. A `PresentationRepository` in `domain/` would be unreadable. |
| `Container` | `Returnable` | Collides with Flutter's `Container` widget and with the DI container. |
| `Receipt` for the Boleta | `Boleta` | Two different documents: one internal with no tax validity, one regulated by SUNAT with legal requirements. Translating it would merge them. |
| `Deposit` for cash in | `cashDeposit` | `deposit` is reserved for the returnable deposit. |
| `Credit` | `Tab` | `Tab` captures the informal running balance of a neighborhood store; `Credit` suggests a formal facility with terms. |
| `Cold` | `Chilled` | `Chilled` is the retail term. `Cold` is a temperature, not a product state. |
| `Waste` | `Shrinkage` | `Shrinkage` is the inventory term and covers breakage, expiry and theft alike. |
| `MinStock` | `reorderLevel` | Standard retail term for the same threshold. |
| `Cancel` | `Void` | `Void` is annulling an already-issued document, which is what BR-24 describes. `Cancel` suggests aborting something in progress. |
| `Date` for grouping | `businessDay` | The calendar date is not the grouping unit. Grouping by raw date is a defect (BR-12). |

# QA cases: fiados

Rules: BR-80 to BR-85, with BR-22, BR-24, BR-71, BR-74, BR-110, BR-112, BR-113 and BR-120
(`docs/domain/02-business-rules.md`); INV-10, INV-22 and INV-23 (`docs/domain/04-invariants.md`); flow
F9 (`docs/product/03-operational-flows.md`); the printed close (`docs/hardware/escpos-printer.md`).
Data: the demo catalog, customers and users (`docs/domain/03-test-data.md`), with an empty cash
history. Cliente Uno owes S/ 45.00 (limit S/ 200.00), Cliente Dos owes S/ 120.00 (limit S/ 100.00) and
Cliente Tres owes nothing and is not allowed a tab.

Each run needs a new, empty data folder: on the data of an earlier run the balances and the sale numbers
fail with correct code. The project's [`verify` skill](../../.claude/skills/verify/SKILL.md) starts the
app that way, and says where the receipts are written. On Windows, the printer "Archivo (sin impresora)"
exists only in that demo build.

Users: Dueña Demo, PIN 1234; Asistente Demo, PIN 5678. Both exist only in the demo data.

Before the first case: sign in as Dueña Demo and **do not open the cash session**: answer "Ahora no". The
cases run in order. C1 to C3 need the session closed; C4 opens it, and the rest run in it until C17 closes
it. C21 opens another. Every sale is of one unit, not chilled, with no Boleta. "Fiado" at checkout is the
key F3, and the mixed payment is F9. The expected cash is the one the Caja tab shows.

### C1: The administrator registers a customer with a limit

Rule: BR-80

1. In Clientes, register "Cliente Prueba", allowed a tab, with a limit of S/ 28.00.

Expected:
- Cliente Prueba is in the list and owes nothing.
- Cliente Uno owes S/ 45.00 and Cliente Dos owes S/ 120.00.

### C2: A debt from before needs a note, needs no cash session, and is voided to correct it

Rule: BR-84

1. Record an earlier debt of S/ 10.00 for Cliente Prueba, with no note.
2. Write the note "Del cuaderno viejo" and record it.
3. Void it, with the reason "Monto equivocado".

Expected:
- Step 1 is refused, and it says that the note is missing.
- After step 2 Cliente Prueba owes S/ 10.00, with the cash session still closed.
- After step 3 Cliente Prueba owes nothing. The debt is still in the history, marked as voided, with its
  reason.

### C3: With no cash session no payment is taken

Rule: BR-83

1. Try to take a payment of S/ 5.00 in cash from Cliente Uno.

Expected:
- No payment is recorded, and the app says that the cash session has to be opened.
- Cliente Uno still owes S/ 45.00.

### C4: A sale on the tab up to the exact limit does not warn, and brings no cash

Rule: BR-80, BR-81, BR-82, BR-85

1. Open the cash session with S/ 50.00 and choose the printer "Archivo (sin impresora)".
2. Add 1 "Ron Cartavio 750ml" (S/ 28.00), open the checkout and choose Fiado.
3. Pick Cliente Prueba and look at what the checkout says. Confirm. This is sale 1.

Expected:
- Step 3 says that they will owe S/ 28.00, with no warning about the limit.
- Cliente Prueba owes S/ 28.00.
- The expected cash is still S/ 50.00.
- The receipt says `Cliente: Cliente Prueba`, and `Fiado` with 28.00.

### C5: Over the limit it warns, and does not block

Rule: BR-82

1. Add 1 "Agua Cielo 625ml" (S/ 1.50), open the checkout, choose Fiado and pick Cliente Prueba.
2. Confirm. This is sale 2.

Expected:
- Step 1 says that they will owe S/ 29.50, and warns that it is over the limit of S/ 28.00.
- Step 2 records the sale. Cliente Prueba owes S/ 29.50.

### C6: No tab without a customer, nor for one who is not allowed

Rule: BR-80, INV-23

1. Add 1 "Agua Cielo 625ml", open the checkout and choose Fiado.
2. Confirm without picking anybody: press the confirm button.
3. Search "Tres" among the customers.
4. Leave the checkout and remove the product, so that no sale is recorded.

Expected:
- Step 2 records no sale, and the checkout says that a customer has to be picked.
- In step 3 Cliente Tres cannot be picked.

### C7: Part in cash and part on the tab

Rule: BR-22, BR-81, BR-85, INV-10

1. Add 1 "Gaseosa Kola Real 3L" (S/ 6.00), open the checkout and choose the mixed payment.
2. Type S/ 2.00 in cash and S/ 3.00 on the tab, and look at whether it can be confirmed.
3. Change the tab to S/ 4.00, pick Cliente Prueba and confirm. This is sale 3.

Expected:
- In step 2 it cannot be confirmed: S/ 1.00 is missing.
- After step 3 Cliente Prueba owes S/ 33.50.
- The expected cash is S/ 52.00.
- The receipt says `Cliente: Cliente Prueba`, cash 2.00 and `Fiado` 4.00. It does not have `33.50`
  anywhere.

### C8: A payment is at most what they owe

Rule: BR-83

1. Take a payment in cash of S/ 45.01 from Cliente Uno.
2. Change it to S/ 45.00 and record it.

Expected:
- Step 1 is refused, and it says that they owe S/ 45.00.
- After step 2 Cliente Uno owes nothing.
- The expected cash is S/ 97.00, and Caja shows the payment with the name of Cliente Uno.
- No new receipt is written.

### C9: A typed comma is thousands, and Yape does not enter the drawer

Rule: BR-83, BR-71, BR-120

1. Take a payment by Yape from Cliente Dos, typing `1,000`.
2. Change it to `25,00` and record it.

Expected:
- Step 1 is refused: it is S/ 1,000.00, more than the S/ 120.00 they owe.
- After step 2 Cliente Dos owes S/ 95.00, and the history shows that payment by Yape, taken by Dueña
  Demo.
- The expected cash is still S/ 97.00.

### C10: A payment recorded by mistake is voided

Rule: BR-83

1. Void the S/ 45.00 payment of Cliente Uno, leaving the reason empty.
2. Write the reason "Se equivocó de cliente" and void it.

Expected:
- Step 1 is refused, and it asks for the reason.
- After step 2 Cliente Uno owes S/ 45.00 again.
- The expected cash is S/ 52.00.
- The payment is still in the history, marked as voided, with its reason.

### C11: Voiding a sale on the tab takes its debt back

Rule: BR-24

1. Void sale 2 in Ventas, with the reason "Prueba".

Expected:
- Cliente Prueba owes S/ 32.00.
- The charge of sale 2 is still in their history, marked as voided.
- The expected cash is still S/ 52.00.

### C12: Voiding a sale already paid leaves money in their favour, and the next one uses it

Rule: BR-24, BR-83

1. Take a payment by Plin of S/ 32.00 from Cliente Prueba.
2. Void sale 1 in Ventas, with the reason "Prueba".
3. Look at Cliente Prueba in Clientes.
4. Sell 1 "Gaseosa Kola Real 3L" (S/ 6.00) on the tab of Cliente Prueba. This is sale 4.

Expected:
- After step 1 Cliente Prueba owes nothing.
- In step 3 Cliente Prueba has S/ 28.00 in their favour.
- After step 4 Cliente Prueba has S/ 22.00 in their favour.
- The expected cash is still S/ 52.00.

### C13: Voiding a mixed sale gives back the cash and the debt, each on its side

Rule: BR-24, BR-81

1. Void sale 3 in Ventas, with the reason "Prueba", after looking at what the dialog says to give back.

Expected:
- The dialog says to give back S/ 2.00 in cash, not S/ 6.00.
- Cliente Prueba has S/ 26.00 in their favour.
- The expected cash is S/ 50.00.

### C14: The assistant sells on the tab and takes payments

Rule: BR-80, BR-110, BR-112

1. Change the user to Asistente Demo.
2. Sell 1 "Gaseosa Kola Real 3L" (S/ 6.00) on the tab of Cliente Dos. This is sale 5.
3. Take a payment in cash of S/ 10.00 from Cliente Dos.

Expected:
- In step 2 the checkout says that they will owe S/ 101.00, and warns that it is over the limit of
  S/ 100.00.
- After step 3 Cliente Dos owes S/ 91.00, and the history shows that payment taken by Asistente Demo.
- The expected cash is S/ 60.00.

### C15: The assistant voids only their own payments, and does not touch the customers

Rule: BR-83, BR-84, BR-110, BR-113

1. Go on as Asistente Demo: look at Cliente Dos in Clientes, with their whole history.
2. Take a payment in cash of S/ 4.00 from Cliente Dos, and void it with the reason "Prueba".
3. Change the user back to Dueña Demo.

Expected:
- In step 1 there is no way to register a customer, to edit one or to record an earlier debt.
- In step 1 there is no way to void the Yape payment, taken by Dueña Demo, nor the earlier debt of
  S/ 120.00.
- After step 2 Cliente Dos owes S/ 91.00, and the expected cash is S/ 60.00.

### C16: One who is no longer allowed takes no new charge, and can still pay

Rule: BR-80

1. As Dueña Demo, edit Cliente Dos so that they are not allowed a tab.
2. Add 1 "Agua Cielo 625ml", open the checkout, choose Fiado and search "Dos" among the customers.
3. Leave the checkout and remove the product, so that no sale is recorded.
4. Take a payment in cash of S/ 1.00 from Cliente Dos.

Expected:
- In step 2 Cliente Dos cannot be picked.
- After step 4 Cliente Dos owes S/ 90.00.
- The expected cash is S/ 61.00.

### C17: The close tells what was sold from what was collected of the tab

Rule: BR-74, BR-81

1. Sell 1 "Gaseosa Kola Real 3L" (S/ 6.00) with a mixed payment: S/ 2.00 in cash and S/ 4.00 on the tab of
   Cliente Uno. This is sale 6.
2. Open the close of the cash session, count S/ 63.00 and close, without recording the single Boleta.

Expected:
- After step 1 Cliente Uno owes S/ 49.00.
- The close balances, with no variance: S/ 50.00 of float, S/ 2.00 of sales and S/ 11.00 of tab payments in
  cash.
- The printed summary says 3 sales and 3 voided, and `TOTAL VENDIDO` 18.00: cash 2.00 and `Fiado` 16.00
  (sales 4, 5 and 6).
- It does not say `TOTAL COBRADO`.
- `COBROS DE FIADO` says 68.00: cash 11.00, Yape 25.00 and Plin 32.00. The voided payments of S/ 45.00
  and S/ 4.00 are not in it.
- The drawer's sum counts all the cash that came in, and takes the voided back: `Ventas en efectivo` 4.00
  (sales 3 and 6), `Fiado cobrado en efectivo` 60.00 (45.00, 10.00, 4.00 and 1.00) and `Anulaciones`
  -51.00 (2.00, 45.00 and 4.00).
- `ESPERADO` and `CONTADO` say 63.00.

### C18: After the close a payment is not voided, and an earlier debt still is

Rule: BR-83, BR-84

1. With the cash session closed, look at the history of Cliente Dos in Clientes.
2. Void their earlier debt of S/ 120.00, with the reason "Ya estaba pagada".

Expected:
- In step 1 there is no way to void any of their payments.
- After step 2 Cliente Dos has S/ 30.00 in their favour: S/ 6.00 of sale 5, less S/ 36.00 of payments.

### C19: An earlier debt needs the tab allowed

Rule: BR-80, BR-84

1. With the cash session closed, look at Cliente Tres in Clientes and try to record an earlier debt.

Expected:
- It cannot be recorded, and it says that the tab has to be allowed first.
- Cliente Tres owes nothing and has no movements.

### C20: A new customer starts allowed, and a limit of zero is no limit

Rule: BR-80, BR-82

1. In Clientes, start registering "Cliente Sin Límite", and look at the form before touching the tab or
   the limit.
2. Type a limit of 50.00 and look at what it says.
3. Change it to 0.00, look at what it says, and save.

Expected:
- In step 1 the tab is already allowed, and the form says that with no limit they can owe any amount with
  no warning.
- In step 2 it says that over S/ 50.00 the system warns, and still lets the sale go on the tab.
- In step 3 it says again that there is no limit.
- Cliente Sin Límite is in the list, owes nothing, and their detail says that they have no limit.

### C21: Enter alone puts nothing on anybody's tab

Rule: BR-80

1. Open the cash session with S/ 50.00. Add 1 "Agua Cielo 625ml" (S/ 1.50), open the checkout and choose
   Fiado.
2. Press Enter twice, without typing anything or using the arrows.
3. Press the down arrow once and Enter, and look at who is picked.
4. Leave the checkout and open it again. Choose the mixed payment, type S/ 1.50 on the tab and press
   Enter three times.
5. Leave the checkout and remove the product, so that no sale is recorded.

Expected:
- In step 2 nobody is picked and no sale is recorded. The checkout still says that a customer has to be
  picked.
- In step 3 Cliente Prueba is picked, the first of the list. It says that this sale leaves them
  S/ 24.50 in their favour: the S/ 26.00 of C13 less S/ 1.50.
- In step 4 nobody is picked and no sale is recorded.

### C22: With no limit it never warns

Rule: BR-82

1. Add 1 "Ron Cartavio 750ml" (S/ 28.00), open the checkout, choose Fiado and pick Cliente Sin Límite.
2. Confirm. This is sale 7.

Expected:
- Step 1 says that they will owe S/ 28.00, with no warning about a limit.
- Cliente Sin Límite owes S/ 28.00.
- The expected cash is still S/ 50.00.

## Not covered

- The real printer and the cash drawer, which a tab payment in cash does not open (BR-85): the receipts go
  to a file.
- A cash session left open from an earlier business day, which refuses a payment (BR-83, BR-76): it needs
  the clock of Windows moved forward.
- Voiding a payment when the drawer no longer has its cash (BR-24, BR-77).
- A sale with returnable deposits on the tab (BR-35, BR-103).
- Checkout at the size of the store's screen (ADR-0038): the window opens at the size of this one. A
  widget test covers it.
- Giving back in cash what a customer has in their favour: nobody has decided yet whether it can be done
  (open question 9 in `docs/plan/status.md`). Today it stays for their next purchase.

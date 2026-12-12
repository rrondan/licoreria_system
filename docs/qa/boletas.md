# QA cases: boletas

Rules: BR-40 to BR-43, BR-74 and BR-103 (`docs/domain/02-business-rules.md`); INV-14
(`docs/domain/04-invariants.md`).
Data: the demo catalog and users (`docs/domain/03-test-data.md`), with an empty cash history.

Users: Dueña Demo, PIN 1234; Asistente Demo, PIN 5678. Both exist only in the demo data.

Before the first case: sign in as Dueña Demo, open the cash session with S/ 50.00 and choose the
printer "Archivo (sin impresora)", which writes each ticket to a file. The cases run in order, in
that one session. Every sale is paid in cash for the exact amount. Selling more than the stock is
allowed (BR-23).

### C1: A sale over S/ 5 with no Boleta is warned about, not blocked

Rule: BR-43

1. Add 1 "Ron Cartavio 750ml" (S/ 28.00) and open the checkout.
2. Confirm it with no Boleta. This is sale 1.

Expected:
- The checkout says that the sale calls for a Boleta.
- The sale is recorded.

### C2: The deposit does not count towards the S/ 5

Rule: BR-43, BR-103

1. Add 1 "Cerveza Cusqueña 620ml retornable", one unit, not chilled, and the customer brings no
   bottle: S/ 5.00 of beer and S/ 2.00 of deposit.
2. Open the checkout and confirm it with no Boleta. This is sale 2.

Expected:
- The total is S/ 7.00.
- The checkout does not say that the sale calls for a Boleta.

### C3: The first Boleta is typed, and the ticket prints it

Rule: BR-40, BR-41

1. Add 1 "Gaseosa Kola Real 3L" (S/ 6.00) and open the checkout.
2. Record a Boleta: series `001`, number `46`. Confirm. This is sale 3.

Expected:
- Series and number are empty before typing: nothing is suggested before the first Boleta.
- The ticket says `Boleta: 001-000046`.
- The ticket says `ESTE DOCUMENTO NO ES COMPROBANTE DE PAGO`.

### C4: A paper already used is refused

Rule: BR-41

1. Add 1 "Gaseosa Kola Real 3L" and open the checkout.
2. Record a Boleta, change the number and type series `001`, number `46`. Confirm.

Expected:
- The sale is not recorded.
- The dialog stays open and says that `001-000046` is already on sale 3.
- The series and the number typed are still there.

### C5: The next number is suggested

Rule: BR-41

1. Go on from C4: take the Boleta off the checkout and put it back, without typing anything.
2. Confirm. This is sale 4.

Expected:
- The suggestion is `001-000047`.
- The ticket of sale 4 says `Boleta: 001-000047`.

### C6: Exactly S/ 700 does not need the DNI

Rule: BR-42, INV-14

1. Add 25 "Ron Cartavio 750ml" and open the checkout.
2. Record the suggested Boleta and confirm with no DNI. This is sale 5.

Expected:
- The total is S/ 700.00.
- The sale is recorded with the Boleta `001-000048`.

### C7: Over S/ 700 the DNI is required, and never printed

Rule: BR-42, INV-14

1. Add 26 "Ron Cartavio 750ml" and open the checkout.
2. Record the suggested Boleta and confirm with no DNI.
3. Type the DNI `1234567` and confirm.
4. Type the DNI `12345678` and confirm. This is sale 6.
5. Open sale 6 in Ventas.

Expected:
- The total is S/ 728.00.
- Steps 2 and 3 are refused, and each says why. No sale is recorded.
- Step 4 records the sale with the Boleta `001-000049`.
- The ticket has the Boleta and does not have `12345678` anywhere.
- The detail in Ventas shows the DNI `12345678`.

### C8: The assistant records, corrects and takes off a Boleta later

Rule: BR-41

1. Change the user to Asistente Demo and open sale 1 in Ventas.
2. Record the suggested Boleta.
3. Correct it to series `001`, number `60`.
4. Take it off.
5. Change the user back to Dueña Demo.

Expected:
- Step 2 shows `001-000050` on sale 1.
- Step 3 shows `001-000060` on sale 1.
- Step 4 leaves sale 1 with no Boleta.

### C9: Voiding an old sale does not bring the old book back

Rule: BR-41

1. Add 1 "Gaseosa Kola Real 3L" and record a Boleta typing series `002`, number `1`. Confirm. This
   is sale 7.
2. Void sale 3 in Ventas, with the reason "Prueba".
3. Add 1 "Gaseosa Kola Real 3L", open the checkout and record a Boleta without typing.
4. Change its number: type series `001`, number `46`, and confirm.
5. Leave the checkout and remove the product, so that no sale is recorded.

Expected:
- In step 3 the suggestion is `002-000002`.
- Step 4 is refused: the paper of a voided sale stays used.

### C10: A voided sale takes no Boleta

Rule: BR-41

1. Open sale 3, the voided one, in Ventas.

Expected:
- It is shown as voided.
- There is no way to record, correct or take off its Boleta.

### C11: The close adds up the sales with no Boleta

Rule: BR-43, BR-74, BR-103

1. Add 1 "Agua Cielo 625ml", not chilled (S/ 1.50), and confirm it with no Boleta. This is sale 8.
2. Open the close of the cash session.

Expected:
- Up to S/ 5.00: 2 sales, S/ 6.50 (sale 2 without its deposit, and sale 8).
- Over S/ 5.00: 1 sale, S/ 28.00 (sale 1).

### C12: The close does not wait for the single Boleta

Rule: BR-43, BR-74

1. Go on from C11: count S/ 1,526.50 and close, without recording the single Boleta.

Expected:
- The cash session is closed, with no variance: S/ 50.00 of float and S/ 1,476.50 of the sales that
  were not voided (28.00 + 7.00 + 6.00 + 700.00 + 728.00 + 6.00 + 1.50).
- The printed summary has the two lines of C11, with the same counts and amounts.
- It says `SIN ANOTAR` for the single Boleta.

## Not covered

- The real printer and the cash drawer: the tickets go to a file.
- What the tax authority accepts. BR-43 still has to be confirmed with the store's accountant.
- Recording the single Boleta at the close, and a Boleta on a sale of a closed session.

# QA cases: the store license

Rules: BR-128, with BR-10, BR-20, BR-21, BR-63, BR-83 and BR-113 (`docs/domain/02-business-rules.md`), ADR-0043, the flows
F1, F8 and F10 (`docs/product/03-operational-flows.md`) and the spec `docs/specs/store-license.md`.

**Nobody's real key, license or PC code is used.** The licenses are issued with a throwaway pair of keys, for the code
`TEST-TEST-TEST-TEST`, and the app runs on throwaway data, as the project's
[`verify` skill](../../.claude/skills/verify/SKILL.md) says. Never use the folder `licoreria-licencias` of the
developer here.

**Take every USB stick out of the PC first, and connect none until the window is closed.** Without `SEED` the app sees
the real sticks, and can copy the test database over the copies of one.

Run it between 05:00 and midnight: the tool counts from the calendar date and the app from the business day, which are the
same then. The app has to be closed: only one instance runs.

## Start

In PowerShell, from the repository's folder:

```powershell
$root = ($env:TEMP + '\license-' + (Get-Date -Format yyyyMMdd-HHmmss)) -replace '\\', '/'
New-Item -ItemType Directory -Force "$root/data", "$root/shots" | Out-Null
fvm dart run tool/license.dart keys --dir "$root/keys"
fvm dart run tool/license.dart keys --dir "$root/other"
```

Each `keys` prints a public key. Put the first one in `<public key>`, and run in another window with the same `$root`:

```powershell
fvm flutter run -d windows "--dart-define=VROOT=$root" "--dart-define=LICENSE_PC_CODE=TEST-TEST-TEST-TEST" "--dart-define=LICENSE_PUBLIC_KEY=<public key>" -t .claude/skills/verify/driver_main.dart
```

These two help in the first window. `Day 0` is today:

```powershell
function Issue { fvm dart run tool/license.dart issue --dir "$root/keys" --pc TEST-TEST-TEST-TEST @args }
function Day($n) { (Get-Date).AddDays($n).ToString('yyyy-MM-dd') }
```

`Issue` prints the license in its last line. To "load" one: open "Licencia" from the user menu, put it in "Pega aquí la
licencia" and press "Cargar licencia". The driver keeps the PC's settings in `$root/data`, so the license is
`$root/data/license.txt`.

The app starts on "Configuración inicial". Fill it in with "Licorería Demo", RUC 20000000001, "Av. Demo 123" and category
1; the administrator is "Dueña Demo", PIN 1234. Then, as Dueña Demo: add the assistant "Asistente Demo", PIN 5678; the
category "Demo"; the product "Galleta Demo 50g", code 9990000000165, at S/ 1.50; and the customer "Cliente Demo", with
"Puede llevar fiado" on and a prior debt of S/ 20.00. Open the cash session with S/ 50.00. None of this needs a license.

The cases run in order, and each one starts where the one before left the app.

### C1: With no license the cart is built and cannot be charged

Rule: BR-128, BR-20, F1

1. Open "Venta" with an empty cart. Take a screenshot.
2. Scan 9990000000165. Press F12. Press Enter with the search field empty. Take a screenshot.
3. Press "Ver licencia". Take a screenshot. Press "Copiar código", and paste what it copied in a text editor.
4. Go back to "Venta".

Expected:
- Step 1: the notice "Esta computadora no tiene licencia. Puedes armar la venta, pero para cobrar hay que cargar una.",
  as an error. "Cobrar" is off, and the line under it is the one of the empty cart, "Agrega un producto para cobrar.".
- Step 2: the cart has the product. The checkout does not open, and the line under "Cobrar" is "Carga la licencia para
  cobrar.".
- Step 3: "Licencia" says "Esta computadora no tiene licencia." and shows TEST-TEST-TEST-TEST under "Código de esta
  computadora". The cursor is in "Pega aquí la licencia". "Código copiado." shows, and that same code is pasted.
- Step 4: the cart still has the product.

### C2: What is not a good license is refused, and changes nothing

Rule: BR-128, ADR-0039, ADR-0043

1. In "Licencia", press "Cargar licencia" with the field empty.
2. Type `hola` and press Enter.
3. Issue a trial with `Issue --trial`, and load it without its last ten characters.
4. Load the same one, whole, with one letter in the middle of the last part, after the second `:`, changed
   for another letter.
5. Load one signed with the other key:
   `fvm dart run tool/license.dart issue --dir "$root/other" --pc TEST-TEST-TEST-TEST --trial`.
6. Load one of another PC: `fvm dart run tool/license.dart issue --dir "$root/keys" --pc ABCD-EFGH-JKLM-NPQR --trial`.
   Take a screenshot.

Expected:
- Step 1: "Pega la licencia." under the field.
- Step 2: "Eso no es una licencia completa. Copia todo el mensaje, desde LIC1 hasta el final."
- Step 3: that same text.
- Steps 4 and 5: "Esta licencia no es válida. Pide que te la envíen otra vez."
- Step 6: "Esta licencia es de otra computadora, con código ABCD-EFGH-JKLM-NPQR. Envía el código de esta."
- In each one the text stays in the field, the refusal goes away when it is changed, and the status is still "Esta
  computadora no tiene licencia.". There is no `license.txt`.

### C3: The trial turns "Cobrar" on, and the sale goes on where it was

Rule: BR-128, BR-21

1. Load the trial of C2, whole, with a line break in the middle and a space at each end. Take a screenshot.
2. Go back to "Venta". Take a screenshot. Charge the sale in cash.
3. Close the app and open it with the same command. Sign in and open "Licencia".

Expected:
- Step 1: "Licencia cargada. Vence el …" with the day three months from today, the field empty, and "Licencia activa.
  Vence el …" with that same day.
- Step 2: the cart still has the product, there is no notice of the license, and "Cobrar" is on. "Venta N° 1 registrada".
- Step 3: "Licencia activa. Vence el …" with the same day.

### C4: A renewal adds a year to the old date, and an earlier license does not replace it

Rule: BR-128

1. Issue one with `Issue --year` and load it.
2. Load the trial of C2 again. Take a screenshot.
3. Load the one of step 1 again.

Expected:
- Step 1: "Vence el …" is a year after the last day of the trial, not a year after today.
- Step 2: "Esta licencia es anterior a la que ya tienes. Se queda la actual.", and the status does not change.
- Step 3: it is accepted.

### C5: Each status says its text, and only the expired one stops the sale

Rule: BR-128

For each row, issue the license with `Issue --until (Day n)`, load it, take a screenshot of "Licencia", put a product in
the cart of "Venta" and take another one.

| n | "Licencia" | Notice of "Venta" | "Cobrar" |
|---|---|---|---|
| 16 | "Licencia activa. Vence el …" | None | On |
| 15 | "La licencia vence el …. Si cargas la renovación antes, no pierdes los días que quedan." | "La licencia vence el …. Pide la renovación. No pierdes los días que quedan.", as a warning | On |
| 0 | As 15, with today's date | "La licencia vence hoy. Pide la renovación. Puedes vender hasta el …", with the day 7 days from today | On |
| -1 | "La licencia venció el …. Puedes vender hasta el …." | "La licencia venció el …. Puedes vender hasta el …. Pide la renovación.", as a warning | On |
| -7 | As -1, and it can sell until today | As -1 | On |
| -8 | "La licencia venció el …. La computadora dice que hoy es …: si no es la fecha correcta, corrígela en Windows." | "La licencia venció el …. Para cobrar hay que cargar una nueva.", as an error | Off, with "Carga la licencia para cobrar." |

Expected:
- Each row as the table says. On loading, the ones of -1, -7 and -8 say "Licencia cargada, pero venció el …", and the others
  "Licencia cargada. Vence el …".
- With -7, a sale is recorded.

### C6: Expired, only the sale and the paid withdrawal stop

Rule: BR-128, BR-63, BR-83, F8

With the license of -8 days of C5 loaded:

1. As Dueña Demo, in "Catálogo", choose "Galleta Demo 50g" and "Registrar salida": "Salida externa", 1 unit, the reason
   "Prueba" and 1.50 in "Cobrado en efectivo (S/, opcional)". Press "Guardar". Take a screenshot.
2. Empty the amount and press "Guardar".
3. In "Clientes", "Cobrar fiado" to Cliente Demo: S/ 5.00 in cash.
4. In "Caja", record a withdrawal of S/ 2.00. In "Ventas", void sale 1.
5. Open "Reportes" and "Respaldo".

Expected:
- Step 1: "Falta una licencia vigente para anotar el cobro. Cárgala, o deja el monto vacío.", the dialog stays with what was
  typed, and neither the stock nor "Caja" changes.
- Step 2: "Salida registrada.", with one unit less.
- Steps 3 to 5: everything is recorded or opens as with a license.

### C7: The assistant sees the notice and loads the renewal

Rule: BR-128, BR-113

1. Switch user to Asistente Demo and open the user menu. Take a screenshot.
2. Load one issued with `Issue --until (Day 90)`.

Expected:
- Step 1: "Licencia" is in the menu; "Respaldo" and "Reportes" are not.
- Step 2: it is accepted, and "Venta" has no notice.

### C8: A clock that is behind stops the sale until it is right, with no restart

Rule: BR-128, BR-21, ADR-0043

The clock of the PC is not touched: the file is told that a day ten days from now was already left behind, which is what
the app sees when the clock is set back.

1. Put a product in the cart and press F12. With the checkout open, run this and press "Confirmar cobro" at once. Take a
   screenshot.

   ```powershell
   $file = "$root/data/license.txt"
   $whole = [IO.File]::ReadAllText($file)
   [IO.File]::WriteAllText($file, ($whole -split "`n")[0] + "`n" + (Day 10) + "`n")
   ```

2. Close the checkout. Take a screenshot. Open "Licencia" and take another one. Go back to "Venta".
3. Try C6's step 1 as Dueña Demo.
4. Run `[IO.File]::WriteAllText($file, $whole)` and wait in "Venta", with a product in the cart, for up to a minute.
   Press nothing.

Expected:
- Step 1: "La fecha de la computadora está atrasada. Corrígela en Windows para vender." in the checkout. No sale is
  recorded, and no receipt is queued.
- Step 2: the notice "La fecha de esta computadora está atrasada: dice …. Corrígela en Windows para cobrar.", with today's
  date, as an error. The line under "Cobrar" is "Corrige la fecha de la computadora para cobrar.", and the cart is as it was.
  "Licencia" says "La computadora dice que hoy es …, pero el programa ya se usó después de esa fecha. Corrígela en
  Windows. Si la fecha está bien, pide una licencia nueva."
- Step 3: "La fecha de la computadora está atrasada. Corrígela para anotar el cobro, o deja el monto vacío."
- Step 4: the notice goes away and "Cobrar" turns on by itself.

### C9: A file that cannot be read

Rule: BR-128

1. With the app open and selling, run `$lock = [IO.File]::Open($file, 'Open', 'Read', 'None')`. Wait a minute and record a
   sale.
2. Load any good license issued now.
3. Close the app, with the file still locked, and open it. Take a screenshot of "Venta" with a product in the cart, and of
   "Licencia".
4. Run `$lock.Close()` and wait a minute.

Expected:
- Step 1: nothing changes: the last status known stays, and the sale is recorded.
- Step 2: "No se pudo guardar la licencia. Vuelve a intentar.", and the text stays in the field.
- Step 3: the notice "No se pudo leer la licencia. Cierra el programa y vuelve a abrirlo.", as an error, and "No se pudo leer
  la licencia." under "Cobrar". "Licencia" says "No se pudo leer la licencia. Cierra el programa y vuelve a abrirlo. Si sigue
  igual, carga la licencia otra vez."
- Step 4: "Cobrar" turns on by itself.

### C10: The code of a real PC, and the demo

Rule: BR-128, ADR-0043

1. Close the app. Open it with the same command without `LICENSE_PC_CODE`. Open "Licencia". Close it, open it again the same
   way, and look again. **Keep no screenshot of it and write the code nowhere.**
2. Close the app. Open it with a new folder in `VROOT`, with `SEED=demo` and without the two values of the license. Sell
   something, and open "Licencia". Take a screenshot of "Venta" only.

Expected:
- Step 1: a code of four groups of four characters, with no 0, 1, I or O, the same both times. The license loaded before is of
  another code, so it says "Esta computadora no tiene licencia.".
- Step 2: no notice, and the sale is recorded. "Licencia" says "Esta es la versión de demostración: no necesita licencia.".

To finish, close the window and delete the `$root` folders, the throwaway keys with them.

## The rehearsal with the real installer

The owner does it after the merge and before the first installation, with the installer of `main` and the real key, on a PC
with no store data. It is the one check of a release build with the public key that is in the source.

1. Install, and do the first setup. "Licencia" says that there is none, and "Cobrar" is off.
2. Load one issued to another code: refused.
3. Load one with `--until` 8 days ago: expired, and "Cobrar" is off.
4. Load one with `--until` yesterday: in grace. Sell.
5. Load the `--trial`. Sell.
6. Set the PC's clock back a month: within a minute "Cobrar" is off, with the text of the wrong date. Set it right: it is on
   again within a minute.

## Not covered

- The PC's code that cannot be read ("No se pudo leer el código de esta computadora. Cierra el programa y vuelve a
  abrirlo."): Windows always has it. A bloc test and a widget test cover it.
- A disk that is full when the days are written: a unit test covers that the status is the same and the failure is logged.
- A clock that jumps ahead, one or three used days, and 00:30 with the cutoff at 05:00: unit tests with a fake clock.
- That a release build ignores the code and the key given at compile time, also with `SEED=demo`: a unit test of the four
  combinations. No case builds one.
- The license after an update and after uninstalling: `installer/test.ps1`, which CI runs.

# Thermal printer

## Hardware

Generic 3-inch thermal printer, unbranded OEM. Driver from `mhtclouding.com`.

| Parameter | Value |
|---|---|
| Method | Direct thermal |
| Resolution | 203 dpi |
| Paper width | 80 mm |
| **Effective print width** | **72 mm = 576 dots** |
| Speed | 150 mm/s |
| Interface | Standard USB (Bluetooth and LAN are optional, not present) |
| Power | DC 24V 1.5A |
| Paper detection | Photoelectric sensor |
| Head temperature | Thermistor |
| **Cash drawer** | RJ11 port present |

It also supports 40–80 mm adhesive label paper. **That detail is the source of the main risk**:
hybrid label/receipt printers sometimes speak TSPL instead of ESC/POS.

---

## OPEN RISK: ESC/POS or TSPL?

~~**Do not write the printing layer until this is confirmed.** If it is TSPL, everything changes.~~
Relaxed 2026-12-10 by the owner (see `docs/plan/status.md`, Decisions made): the sellers' listings
say the `MHT-L80G` speaks ESC/POS as well as TSPL (below), so the printing layer may be written now,
for ESC/POS, behind its domain contract with the `FakePrinter` (ADR-0028). **What still waits for
the self-test page on the unit:**
- the claim that the printing layer works on the store's printer — no PR may say so before then;
- the Windows datasource's final check, the PowerShell test below, run against the real printer;
- the cash drawer pulse and the cut, which only the unit can show.

If the self-test says the unit cannot be kept in ESC/POS, only the byte renderer changes; the
contract, the queue (ADR-0027) and the callers do not.

### Findings from the box and manual photos — 2026-12-09

Photos of the box and the user guide were sent on 2026-12-09, without the printer at hand.

**What they add:**
- **Model: `MHT-L80G`**, from the box label: "Thermal Printer, Interface: USB+BT, Width: 80mm,
  Cash Box Output: 24V 1A". The box says **USB+BT**, while the table above says Bluetooth is not
  present. The table is unchanged until the unit is checked.
- **The vendor's naming points to the label line.** On `mhtclouding.com`'s driver page (read
  2026-12-09), `L`-prefixed models are label machines: "L80E面单机驱动" (L80E label-machine driver),
  "L8001驱动" with file `80LabelSetup_…`, and "四寸面单机驱动 L1081". The receipt line is `P80A` /
  `P80I`, and there is a separate "小票驱动" (receipt driver). The `L80G` itself is not listed.
- **The manual describes a label-capable machine:**
  - The packing list includes label paper.
  - "Paper automatic correction function" and a "Correction paper" button sequence are label-gap
    calibration.
  - There is a "Scan and download the tag software" app.
- **It also has receipt hardware:** a cash box interface and a 24V drawer output.
- **"Switch printing mode"** is listed among the feed-button sequences. That is how 2-in-1
  receipt/label printers usually toggle between receipt mode (ESC/POS) and label mode (TSPL).
- **No autocutter is mentioned**, only a paper outlet. The `GS V` cut in the test below may do
  nothing; that is not a failure of the test.

**Reading (inference, not confirmation):** most likely a **2-in-1 printer with a mode switch**,
with TSPL in label mode and probably ESC/POS in receipt mode. The cash drawer output only makes
sense in receipt mode. The risk is now sharper, not smaller: the printer may be shipped, or left,
in label mode. The project needs to:
- confirm that receipt mode exists and speaks ESC/POS;
- learn how to switch to it;
- make sure it stays in that mode.

No search found a page naming the `MHT-L80G`'s command set.

### Findings online — 2026-12-10

A second search, by the exact model, found marketplace listings that **do** name the command set.
None is from the manufacturer, and they disagree on other specs (interfaces, speed), so these are
sellers' claims, not a datasheet:

- **Flipkart**, "Milestone MHT-L80G 80mm (3 inch) Thermal Printer": the description lists
  **"Print Command: TSPL/ESC/POS"**. The title calls it a label and barcode printer, and the box
  contents are "1 Label Printer, 1 Power Adaptor, 1 User manual, 1 Thermal Roll".
  <https://www.flipkart.com/milestone-mht-l80g-80mm-3-inch-thermal-printer-1-bluetooth-usb-lan-2025-latest-label-barcode/p/itmfb2dfb18e6283>
- **Alibaba**, two `MHT-L80G` listings; one gives the emulation as **"ESC/POS/TSC"** (TSC is the
  vendor behind TSPL). Most listings give 203 dpi, which matches the manual.
  <https://www.alibaba.com/product-detail/MHT-L80G-High-speed-Cheap-40mm_1600375915832.html>,
  <https://www.alibaba.com/product-detail/MHT-L80G-Mini-Shipping-Barcode-Label-1600866878487.html>
- **The vendor's own manuals** (`mhtclouding.com`, e.g. `P29LLabelPrinter.pdf`) are for other
  models. Nothing read there describes how to switch the command set on the `L80G`.

The manual's page 4 ("Operate description") lists the button sequences: print the self-test page
(hold the feed button while switching the power on, release at the buzzer), **switch printing
mode**, restore factory settings, paper correction, darkness up and down, pause, and DHCP. The photo
is too oblique to read the exact beep count of the mode switch with confidence, so it is not copied
here; read it from the paper manual.

**Reading, updated:** the "2-in-1 with a mode switch" inference of 2026-12-09 now has a seller's
statement behind it: the `MHT-L80G` speaks **both TSPL and ESC/POS**. The question is no longer
"can it do ESC/POS" but "which mode is it in, and does it stay there". That is what the self-test
page answers. **Not confirmed on the unit.**

**Who runs the test, and when:** the owner of the store cannot be asked to run it. The developer is
at the store from **2026-12-27** and will print the self-test page then, switching the mode if it
says label/TSPL.

**Still the deciding test:** the self-test page below. It usually prints the current mode and the
command set. If the self-test page says label/TSPL:
1. Run the "Switch printing mode" sequence.
2. Print the self-test page again.
3. Run the PowerShell test with the receipt driver ("小票驱动"), not a label driver.

### Verification without access to the PC (preferred)

Holding the feed button while powering the printer on prints a **self-test page**. That page
usually declares the firmware and the command mode. A photo is enough.

### Verification with the PC

1. Install the driver and share the printer under the name `TICKET`.
2. Save this as `test_escpos.bat` on a USB stick and run it:

```bat
@echo off
powershell -Command ^
  "$b = [byte[]](0x1B,0x40, 0x1B,0x61,0x01) + [Text.Encoding]::ASCII.GetBytes('PRUEBA ESC/POS') + [byte[]](0x0A,0x0A,0x0A,0x1D,0x56,0x00); [IO.File]::WriteAllBytes(\"$env:TEMP\t.bin\",$b)"
copy /b "%TEMP%\t.bin" "\\%COMPUTERNAME%\TICKET"
pause
```

**Expected result:** the text `PRUEBA ESC/POS` centered, and a paper cut.
**If it prints garbage or the literal bytes:** it is TSPL.

---

## Required ESC/POS commands

| Function | Bytes |
|---|---|
| Initialize | `1B 40` |
| Align left / center / right | `1B 61 00` / `01` / `02` |
| Bold on / off | `1B 45 01` / `1B 45 00` |
| Double height and width / normal | `1D 21 11` / `1D 21 00` |
| Font A (12×24) / Font B (9×17) | `1B 4D 00` / `1B 4D 01` |
| Feed n lines | `1B 64 n` |
| Full cut | `1D 56 00` |
| Open cash drawer | `1B 70 00 19 FA` |
| Printer status | `10 04 01` |

**Encoding:** these printers usually use CP437 or CP850. For accented characters and `ñ`, select
the code page with `1B 74 n` and test. If output is corrupted, the simplest way out is
transliterating to ASCII in the receipt renderer.

---

## Receipt layout

**48 columns** with Font A (576 dots ÷ 12). Font B would give 64, but is less legible for
customers.

> **The fixed text of this template stays in Spanish, deliberately.** The customer reads it at the
> counter; a developer does not. It is the one piece of user-facing output in the whole system, and
> translating it would be translating the product, not the code.
>
> The `<placeholders>`, by contrast, are **not text**: they are column names, and they follow the
> code. Each one below is a real column of `store`, `sales` or `sale_lines`.

```
================================================
              <trade_name>
          RUC: <ruc>  Tel: <phone>
              <address>
================================================
TICKET INTERNO Nro. 000123
14/08/2026 00:35       Dia operativo: 13/08/2026
------------------------------------------------
CANT DESCRIPCION                         IMPORTE
------------------------------------------------
  2  Pilsen 650ml Unidad                    8.00
     HELADA                                 2.00
  1  Pilsen 650ml Jaba x12                 45.00
DEPOSITOS
 12  Botella 650ml retornable Unidad       24.00
  1  Jaba plastica x12 Unidad               8.00
------------------------------------------------
                           SUBTOTAL        87.00
                              TOTAL     S/ 87.00
------------------------------------------------
Efectivo                               S/ 100.00
Vuelto                                  S/ 13.00
================================================
   ESTE DOCUMENTO NO ES COMPROBANTE DE PAGO
        Solicite su boleta si la requiere
================================================
              <receipt_footer>
```

Template rules:

- The "not a tax document" notice is **mandatory** (BR-40). Do not remove it or shrink it.
  `Solicite su boleta si la requiere` under it is printed only when the sale has no Boleta recorded
  (decided by the developer on 2026-12-12).
- The chilled surcharge is shown **indented under its product** as `HELADA`, so the customer
  understands where the amount comes from.
- **Returnable deposits are printed in a `DEPOSITOS` block of their own, after the merchandise**,
  one line per returnable as `sale_lines` stores it. Until 2026-12-11 this rule put each deposit
  indented under its product, as the example above once did; a deposit line is not linked to the
  product that charged it (one line per returnable type, BR-35), so the receipt cannot say which
  product it came from. Decided by the shopkeeper on 2026-12-11; see `docs/plan/status.md`.
- A line too long for its column wraps under itself; the amount stays on the first line, at the
  right edge. A line of the header or footer wider than 48 columns wraps at a word.
- If the sale recorded a Boleta from the book, add a line with its series and number
  (`Boleta: B001-000045`). The customer's DNI is never printed (BR-42).
- A sale with a part on the tab adds `Cliente: <name>` after that line, and `Fiado` with its amount
  among the payments. What the customer owes in all is never printed (BR-85).
- `DESCUENTO` is printed between the subtotal and the total only when the sale had one.
- The business day is printed when it differs from the calendar date (sales after midnight).
- `Efectivo` is **what the customer handed over**: the cash the sale kept plus the change, as in the
  example. `sale_payments.amount` holds only what the sale kept (INV-10), and printing that alone
  gave a receipt that did not add up (PR #12 review, B1).
- `Vuelto` is printed when there was change. A reprint says `*** REIMPRESION ***` under the header
  and prints no change: it is known only at checkout and never stored (BR-22). Its `Efectivo` is
  therefore what the sale kept.
- **The whole receipt is ASCII.** The printer's code page is not known until the unit is at hand
  (open question 1), so the renderer transliterates (`ñ` → `n`, `á` → `a`) and selects no code
  page; anything it cannot transliterate prints as `?`. `N°` became `Nro.` for the same reason.
  Revisit once the store's printer has been tested: if `ESC t` with CP850 prints accents cleanly,
  the transliteration can go.
- **The cash drawer opens before the receipt prints** (BR-94), on a sale with a cash payment and
  never on a reprint: she counts the change while the paper comes out. **Only the first attempt
  carries the pulse** (decided 2026-12-11): the queue takes it out of the stored bytes when an
  attempt fails, and out of everything still waiting when the app starts.

---

## Closing summary layout

What a close prints (BR-74, F6 step 6). It stays in the store: no store header and no "not a tax
document" notice. Example data:

```
================================================
                 CIERRE DE CAJA
================================================
Dia operativo: 12/12/2026
Abierta 12/12/2026 09:02                    Rosa
Cerrada 12/12/2026 23:10                    Luis
------------------------------------------------
Ventas: 18                           Anuladas: 1
Vendido                                   370.00
Depositos de envases                       13.00
TOTAL VENDIDO                          S/ 383.00
  Efectivo                                218.00
  Yape                                     90.00
  Plin                                      0.00
  Tarjeta                                  45.00
  Fiado                                    30.00
------------------------------------------------
COBROS DE FIADO                         S/ 35.00
  Efectivo                                 20.00
  Yape                                     15.00
------------------------------------------------
Monto inicial                             100.00
Ventas en efectivo                        250.00
Fiado cobrado en efectivo                  20.00
Anulaciones                               -32.00
Ingresos                                   20.00
  Sencillo del banco                       20.00
Salidas externas                           25.00
  Pedido de una vecina                     25.00
Retiros                                   -80.00
  Pago de hielo                           -50.00
  Pasaje                                  -30.00
Devolucion de envases                       0.00
ESPERADO                               S/ 303.00
CONTADO                                S/ 301.00
FALTAN                                   S/ 2.00
Nota: di vuelto de mas
------------------------------------------------
Sin boleta hasta S/ 5.00 (12)              38.00
  Boleta unica                        001-000051
Sin boleta, mas de S/ 5.00 (3)            120.00
================================================
```

Template rules:

- `Ventas`, `Vendido`, the deposits and the methods cover **completed sales only** (BR-102).
  `Ventas en efectivo` is the cash every sale brought in, the voided ones included, and
  `Anulaciones` takes theirs back: that is how the drawer moved, and why it differs from
  `Efectivo` above.
- The last line of the count is `FALTAN`, `SOBRAN` or `CUADRA`. The three amounts are the ones
  stored at the close, never computed again (BR-72).
- `TOTAL VENDIDO` includes what went on the tab, which is why it is not "cobrado" (BR-74). It read
  `TOTAL COBRADO` until 2026-12-12.
- `COBROS DE FIADO` prints only when a customer paid some of their tab, with the methods used and
  without the voided payments. `Fiado cobrado en efectivo` is the cash that came in, the voided
  ones included, as `Ventas en efectivo` is for the sales; `Anulaciones` takes theirs back too. It
  prints only when there was any.
- `Salidas externas` is the cash paid for goods handed to a third party (BR-63), with each one's
  reason under the total, as `Ingresos` and `Retiros` print theirs. Unlike them, it prints only
  when there was one.
- `Descuentos` prints after the deposits only when there was one. `Otros movimientos` prints after
  the refunds only when a movement has no line of its own, so the page always adds up to
  `ESPERADO`. No movement the app writes today needs it.
- A reason longer than its column wraps under itself, with the amount on its first line.
- A reprint says `*** REIMPRESION ***` under the title.
- It never carries the drawer pulse.
- The undocumented sales (BR-43) always print both lines, with deposits left out. `Boleta unica`
  prints when there are sales of up to S/ 5: its number, or `SIN ANOTAR`. The threshold is the one
  the close was made with, so a reprint shows the same split; a close from before schema v7 that has
  none stored reads the one in `parameters`.

---

## Implementation

**Path:** generate the ESC/POS bytes and send them raw to the Windows spooler via FFI:
`OpenPrinter` → `StartDocPrinter` (datatype `RAW`) → `WritePrinter` → `EndDocPrinter` →
`ClosePrinter`. With `package:win32` that is around 150 lines.

**Do not use the PDF path** from the `printing` package: it gives unpredictable margins at 80 mm.

**Architecture** (ADR-0028): the implementation lives in
`lib/features/printing/data/datasources/windows_printer_data_source.dart`, behind a contract in
`domain/`. A `FakePrinter` writes the bytes to a file, so development and testing work on any
operating system. It is `FilePrinterDataSource`: each print is a `.bin` with the raw bytes and a
readable `.txt` beside it, in `Documents\LicoreriaSystem\tickets\`. Off Windows it is the only
printer; in the demo build on Windows (`--dart-define=SEED=demo`) it is listed beside Windows' own,
as "Archivo (sin impresora)".

**Printer status** (BR-91): before writing, the datasource reads the spooler's `PRINTER_INFO_2`
status and refuses the job with a message she can act on — out of paper, cover open, off or
disconnected, paused in Windows — instead of leaving it in Windows' own queue.
`WindowsPrinterStatus` maps the bits, apart from the FFI. The status bits and the Win32 error code go
to the log with every failed attempt: read `app.log` first on 2026-12-27. **Unverified on the
store's unit:**
many USB receipt drivers report none of this to the spooler, and then a job is accepted and the
failure only shows on paper. Check on 2026-12-27.

**Choosing the printer** (F10 steps 2 and 3): the administrator's "Impresora" screen lists the
printers installed in Windows, keeps the one picked in `shared_preferences` (an app preference,
never domain data), and prints a test page with a 48-column ruler on it.

**Lifecycle:** open and close the handle **per operation**, with `try/finally`. A handle left open
all day dies if the USB is unplugged and never recovers. A job written only in part is dropped with
`AbortPrinter`, so a retry does not print after half a receipt. The calls run in an isolate of their
own: an unreachable network printer blocks them for seconds, and the window must not freeze.

**Queue** (ADR-0027): printing never blocks a sale. The receipt is rendered to bytes, stored in
`print_queue`, and a worker drains it with retries: three automatic attempts five seconds apart,
then `failed` until she presses "Reintentar" (decided 2026-12-11). The dark bar says nothing while
every receipt prints, and "N tickets sin imprimir · Reintentar" once one does not; the count opens
the queue, where each one says why and can be discarded. A voided sale's receipt leaves the queue
(BR-24).

---

## Operation

- **80 mm rolls**, not 58 mm.
- **Do not plug into the same outlet as the coolers.** The manual warns about sharing a socket with
  large motors; in a liquor store that produces intermittent printing that gets blamed on the
  software.
- Clean the head with isopropyl alcohol if printing comes out blurry.
- The cash drawer connects via RJ11 and opens with the command above, on cash payments only
  (BR-94).

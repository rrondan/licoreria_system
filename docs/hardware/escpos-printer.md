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

**Do not write the printing layer until this is confirmed.** If it is TSPL, everything changes.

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
TICKET INTERNO N° 000123
14/08/2026 20:35        Dia operativo: 14/08/2026
------------------------------------------------
CANT DESCRIPCION                          IMPORTE
------------------------------------------------
  2  Pilsen 650ml Unidad                     8.00
     HELADA                                  2.00
  1  Pilsen 650ml Jaba x12                  45.00
     Deposito botella x12                   24.00
     Deposito jaba x1                        8.00
------------------------------------------------
                              SUBTOTAL      87.00
                              TOTAL     S/  87.00
------------------------------------------------
Efectivo                              S/ 100.00
Vuelto                                S/  13.00
================================================
   ESTE DOCUMENTO NO ES COMPROBANTE DE PAGO
        Solicite su boleta si la requiere
================================================
              <receipt_footer>
```

Template rules:

- The "not a tax document" notice is **mandatory** (BR-40). Do not remove it or shrink it.
- Chilled surcharge lines and returnable deposit lines are shown **indented under their product**,
  so the customer understands where the amount comes from.
- If the sale recorded a Boleta from the book, add a line with its series and number.
- The business day is printed when it differs from the calendar date (sales after midnight).

---

## Implementation

**Path:** generate the ESC/POS bytes and send them raw to the Windows spooler via FFI:
`OpenPrinter` → `StartDocPrinter` (datatype `RAW`) → `WritePrinter` → `EndDocPrinter` →
`ClosePrinter`. With `package:win32` that is around 150 lines.

**Do not use the PDF path** from the `printing` package: it gives unpredictable margins at 80 mm.

**Architecture** (ADR-0028): the implementation lives in
`lib/features/printing/data/datasources/windows_printer_datasource.dart`, behind a contract in
`domain/`. A `FakePrinter` writes the bytes to a file, so development and testing work on any
operating system.

**Lifecycle:** open and close the handle **per operation**, with `try/finally`. A handle left open
all day dies if the USB is unplugged and never recovers.

**Queue** (ADR-0027): printing never blocks a sale. The receipt is rendered to bytes, stored in
`print_queue`, and a worker drains it with retries.

---

## Operation

- **80 mm rolls**, not 58 mm.
- **Do not plug into the same outlet as the coolers.** The manual warns about sharing a socket with
  large motors; in a liquor store that produces intermittent printing that gets blamed on the
  software.
- Clean the head with isopropyl alcohol if printing comes out blurry.
- The cash drawer connects via RJ11 and opens with the command above, on cash payments only
  (BR-94).

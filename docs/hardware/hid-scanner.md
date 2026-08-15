# Barcode scanner

## Hardware

**3nStar SC050**, handheld 1D scanner with a stand.

| Parameter | Value |
|---|---|
| Type | 1D (laser or imager depending on batch) |
| Default interface | **USB HID Keyboard** (keyboard wedge) |
| Other interfaces | RS232, RS485 — not used |
| Optimal distance | 6–20 cm |
| Angle | ±70° imager / ±20° laser |

**It does not read 2D or QR.** Irrelevant for this project: the barcodes being scanned are EAN-13
on bottles and ITF-14 on cardboard boxes.

Being HID, it **requires no driver and no native code**. Windows sees it as a keyboard that types
very fast.

---

## Initial configuration

Done by scanning configuration barcodes from the manufacturer's full manual. Three settings:

**1. Enter (CR) suffix.**
Usually enabled from the factory. It is what delimits the end of a scan. Confirm it.

**2. Enable ITF-14 / Interleaved 2 of 5, with a fixed length of 14.**
Disabled from the factory because ITF without a check digit produces dangerous partial reads. With
a fixed length of 14 the risk disappears and cardboard boxes become readable.

**3. Inter-character delay: 5–10 ms.**
Only if characters are dropped during testing. It is the most common defect and the hardest to
diagnose afterwards.

**Keyboard layout:** the scanner emits US scancodes. EAN-13 and ITF-14 are digits only, so with
Windows set to Spanish (Latin America) there is no problem. Only a concern if Code128 with letters
or hyphens is ever used.

---

## Detection in Flutter

**Do not use a `TextField` with autofocus.** It breaks the moment the shopkeeper clicks anything
else, and on the checkout screen focus is in another field.

Use a global keyboard listener on the sales screen, with a buffer and a timing heuristic (BR-92):

```
Accumulate characters in a buffer.
On Enter:
  - If the buffer has >= 8 characters
  - And the mean interval between keystrokes was < 50 ms
  → it is a scan. Process and clear.
  → otherwise it is human typing. Let the event through.
Timer of 100 ms without activity → clear the buffer.
```

The 50 ms threshold is empirical: a scanner types at 5–15 ms per character, a fast person at
80–150 ms. Adjust it if false negatives remain on the real PC.

---

## Edge cases to handle

| Case | Expected behavior |
|---|---|
| Barcode not in the catalog | Open quick add with the barcode filled in (BR-93) |
| Barcode matches more than one packaging | Data error: report it, do not pick the first (BR-04) |
| Same barcode scanned twice in a row | Increment the quantity of the existing line, do not create another |
| Scan while a dialog is open | The checkout dialog captures the scan only if it expects a barcode; otherwise it ignores it |
| Scan during initial catalog loading | Special mode: chained quick add without returning to the POS |
| Scanner unplugged | No event fires. She can keep searching by name (BR-08) |

---

## Testing without the hardware

The scanner is a keyboard, so a widget test can simulate scans by sending key events at the right
intervals. No fake and no abstraction are needed: the logic under test is the detection heuristic,
and that is pure Dart.

Write at least these tests:

- A valid 13-digit scan with 10 ms intervals produces a barcode
- Human typing of 13 digits with 120 ms intervals does **not** produce a barcode
- A scan interrupted halfway is discarded after the timeout
- A 4-digit code is not interpreted as a scan

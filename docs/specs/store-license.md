# Spec: a license for each PC, to sell

- **Status:** approved by Richard Rondán on 2026-12-25
- **Issue:** #93
- **Rules:** a new BR-128 (its text is below); BR-10, BR-11, BR-20, BR-21, BR-62, BR-63, BR-76, BR-83, BR-110,
  BR-113, BR-114, BR-119; a new ADR-0043; ADR-0001, ADR-0014, ADR-0021, ADR-0022, ADR-0028, ADR-0030, ADR-0031,
  ADR-0039
- **Read first:** `CLAUDE.md`, `REVIEW.md`, issue #93, BR-20, BR-63 and BR-76 in `docs/domain/02-business-rules.md`,
  `lib/features/sales/domain/usecases/record_sale_usecase.dart`,
  `lib/features/catalog/domain/usecases/record_stock_exit_usecase.dart`, `lib/features/backup/` (the closest feature:
  a screen in the user menu, and a contract with one implementation for Windows)

## Problem

Anyone with the installer can use the app in another store. The app needs a license that only the developer can
issue, for one PC and until a date, checked with no internet.

What it builds on:

- `RecordSaleUseCase` is the only way the app records a sale. `RecordStockExitUseCase` is the only way it records a
  "Salida externa", paid or not.
- `SaleReady.canCheckout` turns "Cobrar" off, and `SaleSummary` says why. `SaleBanner` is the notice across the top of
  Venta, with one action.
- `SellingStatus` (`lib/core/cash/selling_status.dart`) also decides whether a tab payment can be taken (BR-83). Paying
  a tab stays allowed with no license, so **the license is not a new case of `SellingStatus`**.
- `BusinessDay` (`lib/core/utils/business_day.dart`) and `readCutoffMinutes()` give the business day of a moment.
- `DemoSeed.isDemoBuild` says whether a build was compiled with `SEED=demo` or `SEED=history`.

**No schema change, and no data changes.** The app is not installed in any store yet (#52).

## The rule, as it will read

> **BR-128 — Selling needs a license for this PC.**
> The developer issues it. It names one PC and the last day it covers, and the app checks its signature with no
> internet. It is the one exception to "the system must never prevent a sale" (vision), accepted by the project owner
> on 2026-12-23.
> - **Days are business days** (BR-10), so a license never ends in the middle of a night of sales.
> - The app warns from 15 days before the last day. After it there are **7 days of grace** with everything working.
> - **With no license, or after the grace, two things are refused**: recording a sale, whatever it is paid with, and
>   money taken in a "Salida externa" (BR-63). Everything else works, taking a tab payment included.
> - A new installation has no license, and no trial starts by itself.
> - **Both roles may load a license.** The one issued last is the one that counts: an earlier one never replaces it.
> - **Renewing adds a year to the old date**, also during the grace. After the grace, the year counts from the day the
>   new license is issued.
> - **A clock set back does not make it last longer**: on a day that the app already left behind, it does not sell
>   until the clock is right.

## Requirements

### The license

| # | Requirement | Rule | Checked by |
|---|---|---|---|
| R1 | A license is one line of text: `LIC1:<payload>:<signature>`. The payload is standard Base64 of a UTF-8 JSON object with `pc` (the code of R4), `issuedAt` (seconds since the epoch, UTC) and `until` (`yyyy-MM-dd`, the last day covered). The signature is standard Base64 of the Ed25519 signature of the bytes of `LIC1:<payload>` as they are in the text. | BR-128 | unit test |
| R2 | It is valid when its signature matches **any** of the public keys compiled into the app, and its `pc` is this PC's code. The keys are constructor arguments of the verifier: the container passes the real ones, and tests pass their own. | BR-128, ADR-0043 | unit test: each key, neither key, one character of the payload changed, one of the signature changed |
| R3 | The app keeps the license in a file of its own, `license.txt`, in the folder of the PC's settings (`getApplicationSupportDirectory()`, `%APPDATA%\LicoreriaSystem\LicoreriaSystem` on Windows). It is written to a temporary file in that folder and then renamed over the old one. A failed write leaves the old file as it was. The file also holds the days of R10; if only the days cannot be read, they start as in R11. Checks and loads run one at a time, so a check never writes an old license over a new one. | BR-128 | unit test on a temporary folder: a failed write, damaged days, a load during a check |
| R4 | **The PC's code** is the first 80 bits of SHA-256 of `licoreria-system:` followed by Windows' `MachineGuid` (`HKLM\SOFTWARE\Microsoft\Cryptography`), trimmed and in lower case, written most significant bits first, 5 per character, as 16 characters of `ABCDEFGHJKLMNPQRSTUVWXYZ23456789` in four groups: `ABCD-EFGH-JKLM-NPQR`. The `MachineGuid` itself is never shown or logged. It is read behind a domain contract; anywhere but Windows, the implementation answers the fixed code `TEST-TEST-TEST-TEST`, which is only for development. | BR-128, ADR-0028 | unit test: `00000000-0000-0000-0000-000000000000` gives `7LP5-Z27Z-MDNL-NVEP`; QA |

### What each day allows

"Today" is the business day of now, with the store's cutoff, or 05:00 when there is no store yet. `until` is the last
day covered. The first row that applies is the status.

| # | Status | When | Sells |
|---|---|---|---|
| R5 | not required | a demo build that is not a release build (R16) | yes |
| R5 | unreadable | the file, the PC's code or the cutoff cannot be read, and no status was known since the app opened | no |
| R5 | none | there is no file, or what it holds is not valid by R2 | no |
| R5 | clock behind | today is before the last day left behind (R10) | no |
| R5 | active | today is more than 15 days before `until` | yes |
| R5 | expiring | from 15 days before `until` to `until`, both included | yes |
| R5 | grace | from 1 to 7 days after `until`, both included | yes |
| R5 | expired | 8 days or more after `until` | no |

R5 is checked by a unit test on each edge: 16, 15 and 0 days before, 1, 7 and 8 days after, and 00:30 with the cutoff
at 05:00.

| # | Requirement | Rule | Checked by |
|---|---|---|---|
| R6 | When reading fails and a status was already known since the app opened, that status stays, and the failure is logged. | BR-128 | unit test |
| R7 | The status is worked out again when someone starts watching it, every minute while the app is open, before each sale and each paid "Salida externa", and after a license is loaded. A change reaches Venta and "Licencia" by itself, so correcting the clock turns "Cobrar" on within a minute, with no restart. | BR-128, ADR-0022 | unit test with a fake clock that is corrected while Venta is open |
| R8 | `RecordSaleUseCase` refuses with `AppError.business`, code `BR-128`, when the status of that moment does not sell. Nothing is written and nothing is printed. It is checked after the user and the cart, and before the repository. | BR-128, BR-21 | unit test; test against a real database that no table changed |
| R9 | `RecordStockExitUseCase` refuses in the same way, only when an external withdrawal carries an amount. The whole exit is refused, as with no open session (BR-63). With the amount empty it is recorded. | BR-128, BR-63 | unit test; test against a real database |

### The clock

| # | Requirement | Rule | Checked by |
|---|---|---|---|
| R10 | With a valid license, the app keeps **the last day left behind** and up to two different later days on which it was used. On each check with today's date: if today is before the last day left behind, the status is "clock behind" and nothing is noted. Otherwise the noted days after today are dropped, because a wrong clock made them, and today is noted once, unless it is the last day left behind itself. When three days are noted, the earliest becomes the last day left behind. The file is written only when something changed. **If it cannot be written, the failure is logged, the days stay in memory, and the status is the same: it never stops a sale.** | BR-128 | unit test: normal use; back 1 day; back 10 used days; forward to 2030 and corrected the same day; forward for three used days and then corrected; today equal to the last day left behind; a full disk |
| R11 | Loading a license when no valid one is kept, or one issued later than the one kept, starts R10 again: the last day left behind is the day before the calendar date of `issuedAt` on this PC, and no day is noted. Loading the same license again keeps them. | BR-128 | unit test |

What this gives, which ADR-0043 records:

- A clock that jumps ahead by mistake may show "expired", with today's date on screen. Correcting it sells again within
  a minute, because one or two wrong days are never left behind.
- A clock set back, or lost with the PC's battery, stops the sale until the date is corrected, which she can do
  herself. Every sale made meanwhile would have gone to the wrong day (BR-10).
- A clock that was ahead for three used days or more, and is then corrected, needs a new license with the same `until`.
- **Not prevented:** setting the clock back again every single day, by the one or two days that R10 tolerates, or
  deleting the file by hand and setting the clock to the day of an old license. Both take work every day or knowledge
  of the file, and the first leaves every sale on one day in the reports.

### The screens

| # | Requirement | Rule | Checked by |
|---|---|---|---|
| R12 | **"Licencia"** is an entry of the user menu, after "Respaldo", for **both roles**. It opens `/license`, a child of `/`, after asking what that tab would drop, as the other entries do. It shows the status, the PC's code with "Copiar código", and the field to paste a license with "Cargar licencia". In a demo it shows the same, and loading works the same. | BR-128, BR-113 | widget tests of each status; router test for both roles; QA |
| R13 | Loading removes every space and line break of the text and checks, in this order: not empty; the form of R1; the signature; the PC; that it was not issued before the one kept, if that one is valid. A refusal is shown under the field, with the text still there, and changes nothing. An accepted one is kept, the field empties, and the notice says until when it covers. **An expired one is accepted**: the status says so. The one already kept is accepted again. If the kept file cannot be read, the last check is skipped and the new license replaces it. | BR-128, ADR-0039 | unit test per refusal; widget test |
| R14 | Venta shows one notice of the license, above the one of the cash session, when the status is not "active" or "not required". Its action, "Ver licencia", opens "Licencia" as R12 does, and the cart stays. It is a warning while it sells and an error while it does not. | BR-128 | widget test per status |
| R15 | While the status does not sell, or is not known yet, "Cobrar", F12 and Enter do not open the checkout, and the text under "Cobrar" says why. The order of the reasons is: empty cart, a line no longer sold, the license, the session. **The cart can still be built, and is not lost**: loading a license turns "Cobrar" on. If the grace ends with the checkout open, R8's refusal shows in the dialog, as any other. While the status is not known, the line under "Cobrar" is the one of today while the session has not been read. | BR-128, BR-20 | bloc and widget tests; QA |

An open cash session needs nothing new. The grace ends at the cutoff, so by then the session is of an earlier day and
is closed first anyway (BR-76). It is closed, and cash is taken out or put in, with no license.

Each screen in every state:

- **Loading:** "Cargando…" in "Licencia". Venta shows no license notice, and "Cobrar" is off.
- **The PC's code cannot be read:** its text takes the place of the status and of the code, and "Copiar código" and
  "Cargar licencia" are off.
- **Focus and keyboard:** the field takes the focus on opening, is one line and takes up to 1,000 characters. Enter
  loads. While it is loading, the button is off.
- **Coming back from another tab:** the text pasted stays. The notice of a load is taken away when the screen is left,
  as in "Respaldo". Leaving with a text pasted does not ask.

### The demo, the installer and the keys

| # | Requirement | Rule | Checked by |
|---|---|---|---|
| R16 | The check is off **only** in a build that is a demo build and is not a release build (`dart.vm.product` is false). `installer/licoreria.iss` packs only the release build, so no installer can have it off, not even one built with `SEED=demo`. | BR-128 | unit test of the four combinations, on a pure function |
| R17 | `tool/license.dart keys` creates the pair of keys. `--dir` chooses the folder, in both commands; the default is `licoreria-licencias` in the user's folder. It refuses a folder inside a git repository, and refuses to replace a key that exists. It writes `private.key` and prints the public key and the path. **No command ever prints the private key**, not even in an error. | issue #93 | unit test on temporary folders |
| R18 | `tool/license.dart issue --pc <code>` prints a license and adds a row to `issued.csv`, in the same folder: when it was issued, the PC's code, `until`, and `--note`. It takes exactly one of: `--trial`, `until` 3 months after today; `--year`, as R19; `--until <yyyy-MM-dd>`, for a PC that changed, a correction or a rehearsal. A code that is not in the form of R4 is refused, and so is a folder with no `private.key`. | issue #93 | unit test |
| R19 | `--year` adds 12 months to the `until` of the last row of that PC in `issued.csv` while today is not after its grace; after the grace, 12 months from today. With no row for that PC it is refused, and says to use `--until`. Months are calendar months, and a day that the month does not have becomes its last one (30 November + 3 months is 28 or 29 February). | issue #93 | unit test |
| R20 | The tool and the app share the code that writes and reads a license, so they cannot disagree. No key, license or `issued.csv` of a real PC is in the repository, a test, an image or a log. | issue #93 | unit test: a license issued by the tool's code is accepted by the app's verifier; review |
| R21 | **For testing**, a build that is not a release build takes two values at compile time: `--dart-define=LICENSE_PC_CODE=<code>` in place of the PC's, and `--dart-define=LICENSE_PUBLIC_KEY=<Base64>` in place of the real keys. **A release build ignores both**, by the same function as R16. With them, QA issues its own licenses with a throwaway key, and never needs the real one. | issue #93 | unit test of the function, release and not |

### Text on screen

Dates are `DayLabel.numeric` (`26/03/2027`). `{hoy}` is the calendar date, the one Windows shows.

**Venta**, lead in bold and then the rest:

| Status | Text | Under "Cobrar" |
|---|---|---|
| none | **Esta computadora no tiene licencia.** Puedes armar la venta, pero para cobrar hay que cargar una. | Carga la licencia para cobrar. |
| expiring | **La licencia vence el {fecha}.** Pide la renovación. No pierdes los días que quedan. | (as today) |
| expiring, last day | **La licencia vence hoy.** Pide la renovación. Puedes vender hasta el {fecha + 7}. | (as today) |
| grace | **La licencia venció el {fecha}.** Puedes vender hasta el {fecha + 7}. Pide la renovación. | (as today) |
| expired | **La licencia venció el {fecha}.** Para cobrar hay que cargar una nueva. | Carga la licencia para cobrar. |
| clock behind | **La fecha de esta computadora está atrasada: dice {hoy}.** Corrígela en Windows para cobrar. | Corrige la fecha de la computadora para cobrar. |
| unreadable | **No se pudo leer la licencia.** Cierra el programa y vuelve a abrirlo. | No se pudo leer la licencia. |

The action of the notice is "Ver licencia".

**"Licencia"** (user menu and title):

| Where | Text |
|---|---|
| Help | La licencia permite vender en esta computadora hasta una fecha. Sin ella, todo lo demás sigue funcionando. |
| none | Esta computadora no tiene licencia. |
| active | Licencia activa. Vence el {fecha}. |
| expiring | La licencia vence el {fecha}. Si cargas la renovación antes, no pierdes los días que quedan. |
| grace | La licencia venció el {fecha}. Puedes vender hasta el {fecha + 7}. |
| expired | La licencia venció el {fecha}. La computadora dice que hoy es {hoy}: si no es la fecha correcta, corrígela en Windows. |
| clock behind | La computadora dice que hoy es {hoy}, pero el programa ya se usó después de esa fecha. Corrígela en Windows. Si la fecha está bien, pide una licencia nueva. |
| unreadable | No se pudo leer la licencia. Cierra el programa y vuelve a abrirlo. Si sigue igual, carga la licencia otra vez. |
| not required | Esta es la versión de demostración: no necesita licencia. |
| Code | Código de esta computadora |
| Code, help | Envía este código a quien instaló el programa. Te responderá con la licencia. |
| Code unreadable | No se pudo leer el código de esta computadora. Cierra el programa y vuelve a abrirlo. |
| Button, and its answer | Copiar código · Código copiado. |
| Field | Pega aquí la licencia |
| Button | Cargar licencia |
| Accepted | Licencia cargada. Vence el {fecha}. |
| Accepted, expired | Licencia cargada, pero venció el {fecha}. |

Refusals, under the field:

| Case | Text |
|---|---|
| empty | Pega la licencia. |
| not the form of R1 | Eso no es una licencia completa. Copia todo el mensaje, desde LIC1 hasta el final. |
| signature | Esta licencia no es válida. Pide que te la envíen otra vez. |
| another PC | Esta licencia es de otra computadora, con código {código}. Envía el código de esta. |
| issued before | Esta licencia es anterior a la que ya tienes. Se queda la actual. |
| not saved | No se pudo guardar la licencia. Vuelve a intentar. |

Refusals of a command:

| Where | Status | Text |
|---|---|---|
| sale | none, expired | Falta una licencia vigente para vender. Cárgala en «Licencia», en el menú de tu nombre. |
| sale | clock behind | La fecha de la computadora está atrasada. Corrígela en Windows para vender. |
| sale | unreadable | No se pudo leer la licencia. Cierra el programa y vuelve a abrirlo. |
| paid "Salida externa" | none, expired | Falta una licencia vigente para anotar el cobro. Cárgala, o deja el monto vacío. |
| paid "Salida externa" | clock behind | La fecha de la computadora está atrasada. Corrígela para anotar el cobro, o deja el monto vacío. |
| paid "Salida externa" | unreadable | No se pudo leer la licencia. Deja el monto vacío, o vuelve a abrir el programa. |

## What happens when

| Case | Result |
|---|---|
| Update of the app, uninstalling it, factory reset, or restoring a backup on the same PC | The license stays: none of them touches the settings folder. |
| Windows is reinstalled or reset | The code changes and the file is gone. The developer issues one for the new code with the same `until`. |
| The PC is replaced, or a backup is restored on another | The same. The backup carries no license. |
| The disk is cloned to another PC | Both have the same code, and the license works on both. Accepted. |
| **The private key is lost** | A new pair. The next version of the app carries **both** public keys, so the licenses already loaded keep working. New ones work only from that version on. |
| **The private key is copied by someone** | A new pair. The next version carries **only** the new public key. Every PC needs that version and a new license; until it updates, it accepts the forged ones too. |

## Decisions

The owner's answers to what the rules did not decide. Write their content in the code and the documents, never their
numbers. P2 to P8 are of issue #93, on 2026-12-23; P9 to P12 are of 2026-12-25.

| # | Question | Decided | Why |
|---|---|---|---|
| P1 | What about a screen detail this spec does not decide (focus, a loading or error state, a heading, a label, a refresh, going back)? | It follows the closest screen of the app that has it, "Respaldo" first. With none, the builder chooses. Every screen choice this spec does not decide is listed as an assumption, which the owner checks in the build report. Unless it changes what a user can do, the data or a business rule: that is a question for the owner. | The owner answers what changes what a user can do, the data or a business rule, not every detail |
| P2 | What does a license cover? | One PC, until a date. A trial of 3 months first, then a year each time | Issue #93 |
| P3 | Does a trial start by itself? | No | Issue #93 |
| P4 | When does it warn, and what is the grace? | From 15 days before; 7 days after with everything working | Issue #93 |
| P5 | What stops with no license? | Selling, and money in a "Salida externa". Nothing else | Issue #93 |
| P6 | Does renewing early lose days? | No, the year is added to the old date | Issue #93 |
| P7 | May the vision's "never prevent a sale" have this exception? | Yes, with its rule and its ADR | Issue #93 |
| P8 | Can someone who builds the app from its source remove the check? | Yes, and that is accepted | Issue #93 |
| P9 | What identifies the PC? | Windows' `MachineGuid`. After Windows is reinstalled, the developer issues a license for the new code with the same `until` | Always there and simple to read. Some cheap PCs have the motherboard's identifier empty or repeated |
| P10 | What does a clock that is behind do? | It stops the sale until the date is corrected, and says so. What R10 does not prevent is accepted | She corrects it herself, and those sales would have gone to the wrong day |
| P11 | Who may load a license? | Both roles | Only one signed by the developer is accepted, so it does no harm, and the store is not stuck while the administrator is away |
| P12 | From when does a late renewal count? | From the old date during the 7 days of grace; from the day it is issued after them | The grace was used, so it is part of the year; days without selling are not |

## Differences from the designs

No design draws the license, and the design canvas is outside the repository (D39, #53). Nothing to mark as out of
date.

## Out of scope

- Payments inside the app, activation over the internet, hiding the source, and taking a license back (issue #93).
- Loading a license from a file: the text can travel in a message or in a `.txt` on a USB stick, and is pasted.
- A notice on the dark bar. With every notice at once there is almost no room left at 1366 px, and Venta is where the
  license matters.
- Telling a trial from a year on screen, and the license on a receipt or a report.
- A password on `private.key`. Whoever has the developer's folder has the key: it is kept as any other secret.

## Done when

1. Every requirement is met, and each one has a test that fails without it, or a QA case in
   `docs/qa/store-license.md`. The QA runs in the app without `SEED`, on throwaway data, with the test key and code of
   R21.
2. The project's checks pass: those of `REVIEW.md`, the format check of `.github/workflows/windows.yml`, and both
   workflows on the pull request.
3. **The owner created the real keys** on their own PC with `tool/license.dart keys`, copied the folder to a second safe
   place, and gave only the public key, which is in the source. A test checks that there is at least one key and that
   each is 32 bytes. The build stops and asks for it: no session creates or reads the real private key.
   This has to be done before the merge.
4. After the merge, and before the first installation, the owner rehearses with the real installer of `main` and the real
   key (issue #93). It does not hold up the merge. Install; no license, and "Cobrar" is off; load one of
   another code, refused; load one with `--until` 8 days ago, expired; one with yesterday, in grace, and sell; the
   trial, and sell. It needs no change of the clock. Then the clock back a month, with "Cobrar" off, and right
   again.
5. These documents say what changed:
   - `docs/domain/02-business-rules.md`: a section 18 with BR-128 as above, and BR-20, BR-63 and BR-114 name it where
     they speak of what stops a sale.
   - `docs/architecture/adr/0043-sign-a-license-per-pc-with-ed25519.md` and its row in the index: the signature and
     the package `cryptography`, the PC's code, the file, the clock and what it does not prevent, the exception to the
     vision, and what to do with a key lost or copied. Accepted by the owner before the merge.
   - `docs/product/01-vision-and-scope.md`: the exception, under "The system must never prevent a sale", with its date.
   - `docs/product/02-glossary.md` and `docs/product/lexicon.md`: *licencia* → `License`; *código de la computadora* →
     PC code, `pcCode`; *días de gracia* → grace period, `gracePeriod`. The municipal *licencia de funcionamiento* is
     another thing, and is not modelled.
   - `docs/product/03-operational-flows.md`: F1 and F8 name the refusal, and F10 says that the license is loaded
     after the printer, because a new installation cannot sell without it.
   - `docs/product/04-restoring-a-backup.md`: a new PC needs its own license, next to the printer.
   - `docs/product/05-installing.md`: loading the license after the first setup; what is kept on an update; **a PC
     installed before this version cannot sell after updating until a license is loaded**; how to create the keys and
     issue, renew and move a license; a key lost or copied.
   - `docs/manual/15-la-licencia.md`: new page, with the screenshot `licencia.png`, taken without `SEED`,
     with fictional data, the test key and the code `TEST-TEST-TEST-TEST` of R21. No real PC's code is published.
     `03-vender-y-cobrar.md`, `07-registrar-salidas.md` and `10-la-primera-vez.md` point to it.
   - `docs/qa/user-manual.md`: a task to find the PC's code and say what stops when the license ends.
   - `docs/qa/store-license.md`: new.
   - `installer/test.ps1`: a `license.txt` in the settings folder is still there after an update and after uninstalling.
     Its comment about that folder, and the one in `windows/runner/Runner.rc`, say that the license is lost too if the
     names change.
   - `docs/plan/status.md`: the feature, the decisions above with their date, and the checks run.

## Notes for whoever builds it

- **Where it lives.** A feature `license`, with the contract and the status in `lib/core/license/`: sales and catalog
  cannot import a feature. It is what `ReceiptPrinting` does (`lib/core/printing/receipt_printing.dart`).
- **`tool/license.dart` runs with `dart run`, with no Flutter.** What it shares with the app must import neither Flutter
  nor `path_provider`.
- **`cryptography` 2.9.0** (November 2025) resolves with today's `pubspec.lock` and adds only itself. Pin the exact
  version. Use `Ed25519()` and its public `verify`, not a hand-written one. `package:crypto` has no public key
  signatures.
- **Do not use `shared_preferences` for this.** On Windows it swallows a failed write and keeps the value in memory: the
  license would look loaded until the next start. It also rewrites its one file in place.
- **`RegGetValue`** is already in `package:win32`. The value is a `REG_SZ`. Do not write `MachineGuid` in an error's
  `context`: it goes to the log.
- **`HistorySeed` and several tests record sales through the datasource or the use case.** The check is in the use case,
  so the seed is not touched. The tests that build `RecordSaleUseCase`, `RecordStockExitUseCase` or `SaleBloc` take a
  fake that sells; list: `git grep -l "RecordSaleUseCase(\|RecordStockExitUseCase(\|SaleBloc(" test`.
- **`dart.vm.product`** is read with `bool.fromEnvironment`, with no Flutter. `flutter test` is never a release build, so
  R16 is a function of two booleans.
- **The `verify` driver** already sends `getApplicationSupportDirectory()` to its own folder, so a run without `SEED`
  starts with no license and never touches the installed app's.
- **`SaleBanner`** is reached with the mouse only (`ExcludeFocus`), so a scan never presses it.
- **R11 takes one day off the date of `issuedAt`** so that a developer's clock a few hours ahead does not make a
  new license read "clock behind".

## Changes


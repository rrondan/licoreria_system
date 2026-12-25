# Installing and updating

How to put the system on the store's PC, update it and take it off. The design is ADR-0031. To move to another
PC with the data, read `04-restoring-a-backup.md` too.

**Nothing here touches the data.** The sales, the products and the copies are in `Documentos\LicoreriaSystem`,
and neither the installer nor the uninstaller writes or deletes anything there.

## The installer

`instalar-licoreria-<version>.exe`, one file, with no internet needed. Take it on a USB stick. There are two ways
to get it:

- **From CI:** the artifact `licoreria-system-installer` of the last "Windows" run on `main`. It is kept 30 days.
- **On the development PC**, with Inno Setup 6: `powershell -ExecutionPolicy Bypass -File installer/build.ps1`.

Before building one for the store, raise `version` in `pubspec.yaml`: the installer takes its number from there.
Raise one of the three numbers before the `+`. What follows the `+` does not count: `0.9.0+1` and `0.9.0+2` are the
same version for the installer.

## Before the first installation

| Check | Why |
|---|---|
| Windows 10 or 11, 64 bits ("Configuración" → "Sistema" → "Información") | The installer refuses anything else. |
| **`Documentos` is not in OneDrive.** Open the folder's properties: the location must not say `OneDrive`. If it does, stop the backup of that folder in OneDrive's settings, and check the location again, **before opening the app** | The database would go to the internet, and syncing it while it is in use could damage it. |
| On Windows 11, "Control inteligente de aplicaciones" ("Seguridad de Windows" → "Control de aplicaciones y navegador") | If it is on, it can block the app, because it is not signed, with no way to let only this one through. Turning it off is for the owner of the PC to decide: Windows may not allow turning it on again. |
| The Windows user is the one the store works with every day | The app is installed for that user only, and the data is in that user's `Documentos`. |

## Installing

1. Open `instalar-licoreria-<version>.exe` from the stick.
2. If a blue window says **"Windows protegió su PC"**, press "Más información" and then "Ejecutar de todas
   formas". It shows because the installer is not signed. It is right to do this only with the file you brought.
3. Press "Instalar". It does not ask for an administrator's password.
4. Leave "Ejecutar Licorería" ticked and finish. The app opens on "Configuración inicial".
5. Choose the printer in "Impresora", and print a test.
6. Load the license in "Licencia", in the user menu. A new installation has none and cannot sell. See
   [The license](#the-license).

It leaves an icon on the desktop and another in the Start menu. Opening it twice only brings the open window to
the front.

## Updating

1. Make a copy first: "Respaldo" → "Copiar a USB".
2. **Close the app.** The installer asks for it if it is open, and never closes it by itself.
3. Open the new installer and press "Instalar". The data, the users, the chosen printer and the license stay as
   they were.
4. Open the app and check the products in "Catálogo" and the customers in "Clientes". "Ventas" shows the sales of
   the open cash session; with the session closed it shows none, and they are not lost.

**A PC installed before the version that brought the license cannot sell after updating, until one is loaded.** Have
the developer at hand to issue it, or do not update with customers waiting.

If the update changes the database, the app makes a copy of it before, in `backups`, with a name that starts with
`pre-v`.

**Never go back to an older version**: the database may have changed already, and the older app would not
understand it. The installer refuses it. If the newer one was uninstalled first, the older one does install, and the
app says "Esta versión de Licorería es más antigua que tus datos". Nothing was changed: install the newer one.

## The license

Selling needs a license for the PC (BR-128, ADR-0043). The developer issues it with `tool/license.dart`, run from the
repository's folder. It needs no internet: the code and the license travel in a message, or in a text file on a USB
stick.

### The keys, only once

`fvm dart run tool/license.dart keys` creates the pair in `licoreria-licencias`, in the user's folder; `--dir` chooses
another one, which cannot be inside a repository. It writes `private.key` and prints the public key, which goes in
`lib/core/license/license_public_keys.dart`.

**Whoever has `private.key` can issue licenses.** Never put it in a message, a repository or a store's PC. Copy the
whole folder to a second safe place, and again after issuing: `issued.csv`, next to the key, has every license issued,
and a renewal is counted from it.

### Issuing one

1. In the app, "Licencia" → "Copiar código".
2. On the developer's PC, one of these, with `--note <text>` to remember whose it is:

   | For | Command |
   |---|---|
   | The first one, 3 months from today | `fvm dart run tool/license.dart issue --pc <code> --trial` |
   | A renewal, one year | `fvm dart run tool/license.dart issue --pc <code> --year` |
   | A given last day | `fvm dart run tool/license.dart issue --pc <code> --until <yyyy-MM-dd>` |

3. Send the whole line that starts with `LIC1`. In the app it is pasted in "Licencia", and "Cargar licencia".

`--year` adds a year to the last day of the last license of that PC, also during its 7 days of grace, so renewing early
loses nothing. After the grace the year counts from today.

### Another PC, or Windows installed again

The code changes, and the old license is not good. Look up the last day of the old code in `issued.csv`, and issue one
for the new code with `--until` and that same day. An update, uninstalling the app, or restoring a backup on the same PC
does not lose the license.

### A date that is wrong

If the PC's date is behind, the app does not sell and says so. Correct it in Windows: it sells again within a minute. If
the date is right and it still says so, the PC was used for three days or more with a date ahead: issue a new license
with the same last day.

If the PC's date is ahead, the app may say that the license expired, with the date it reads. Correct it the same way.

### The private key is lost, or someone copied it

Create a new pair in another folder, and copy `issued.csv` to it if you still have it, because renewals are counted from
it.

**From then on, every `issue` needs `--dir <new folder>`.** Without it, the tool reads `licoreria-licencias`. If the old
key is still there, it signs with it and gives no warning, and an app that carries only the new public key refuses that
license. To go without `--dir`, give the old folder another name, and the new one the name `licoreria-licencias`.

Then:

| What happened | The next version of the app carries | The stores |
|---|---|---|
| It was lost | **Both** public keys | The licenses already loaded keep working. The new ones work only from that version on. |
| Someone copied it | **Only** the new public key | Every PC needs that version and a new license. Until it updates, it accepts the forged ones too. |

## If it does not open

The app opens a window that says so, and the reason is in `Documentos\LicoreriaSystem\logs\app.log`. If it keeps
failing, copy the whole `LicoreriaSystem` folder before trying anything else.

## Uninstalling

"Configuración" → "Aplicaciones" → "Aplicaciones instaladas" → "Licorería" → "Desinstalar". The program goes away
and the data and the license stay. Installing again finds it all there.

## How this is checked

`installer/test.ps1` installs, opens, updates, tries an older installer and uninstalls, and compares every file of
the data before and after, and that the license is still there. CI runs it on every pull request that changes more than
documents. It can also be run in Windows Sandbox. It refuses to run on a PC that has the app or its data.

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

It leaves an icon on the desktop and another in the Start menu. Opening it twice only brings the open window to
the front.

## Updating

1. Make a copy first: "Respaldo" → "Copiar a USB".
2. **Close the app.** The installer asks for it if it is open, and never closes it by itself.
3. Open the new installer and press "Instalar". The data, the users and the chosen printer stay as they were.
4. Open the app and check the products in "Catálogo" and the customers in "Clientes". "Ventas" shows the sales of
   the open cash session; with the session closed it shows none, and they are not lost.

If the update changes the database, the app makes a copy of it before, in `backups`, with a name that starts with
`pre-v`.

**Never go back to an older version**: the database may have changed already, and the older app would not
understand it. The installer refuses it. If the newer one was uninstalled first, the older one does install, and the
app says "Esta versión de Licorería es más antigua que tus datos". Nothing was changed: install the newer one.

## If it does not open

The app opens a window that says so, and the reason is in `Documentos\LicoreriaSystem\logs\app.log`. If it keeps
failing, copy the whole `LicoreriaSystem` folder before trying anything else.

## Uninstalling

"Configuración" → "Aplicaciones" → "Aplicaciones instaladas" → "Licorería" → "Desinstalar". The program goes away
and the data stays. Installing again finds it all there.

## How this is checked

`installer/test.ps1` installs, opens, updates, tries an older installer and uninstalls, and compares every file of
the data before and after. CI runs it on every pull request that changes more than documents. It can also be run in
Windows Sandbox. It refuses to run on a PC that has the app or its data.

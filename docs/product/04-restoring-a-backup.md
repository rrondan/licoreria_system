# Restoring a backup

How to put a copy back: after changing the PC or its disk, or if the database is damaged. The rules are BR-123
to BR-126 and the design is ADR-0041.

**Everything recorded after that copy is lost.** Use the newest one that works.

## Where the copies are

| Where | Folder |
|---|---|
| On the PC | `Documentos\LicoreriaSystem\backups` ("Respaldo" → "Abrir carpeta") |
| On the stick | `LicoreriaSystem\backups` |

Each file is a day: `licoreria-2026-12-10.sqlite`. The ones called `pre-v…` were made by the system before an
update, and are not the ones to use here.

**A file dated after today is not the newest.** It was made while the PC's clock was wrong: use the newest one
up to today.

## On a new PC

Do it **before using the app there**. With the stick connected, the new PC also copies to it, and its copies
would replace the old ones.

1. Install the system and open it once, so that it creates its folder. Do not fill in "Configuración
   inicial". Close it.
2. Follow the steps below from step 2.

## Steps

1. **Close the app.** If it is open, the copy would be mixed with what it is writing.
2. Open `Documentos\LicoreriaSystem`.
3. Create a **new** folder there called `anterior`, and **move** into it `licoreria.sqlite` and any other file
   whose name starts with `licoreria.sqlite`, such as `licoreria.sqlite-journal`. Do not delete them, and do not
   leave any behind: what is left would be mixed with the copy. If there is already an `anterior`, call the new
   one `anterior 2`, `anterior 3` and so on. **Never move them into one that has files**: they would replace
   what was there at first. Write down the name of the folder: it holds what the PC had before this restore.
4. **Copy** the chosen file from `backups`, or from the stick, into `Documentos\LicoreriaSystem`. Copy it; do
   not move it, so that the backup stays where it was.
5. Rename it to `licoreria.sqlite`.
6. **Take the stick out**, if it is connected. On opening, the app makes a copy and takes it to the stick: if the
   copy you chose was an old one, it could replace today's there.
7. Open the app and sign in with the same PIN as always.
8. Check the products in "Catálogo" and the customers in "Clientes". If the cash session was open when the copy
   was made, it is open again and "Ventas" shows its sales. If the copy was made with the session closed, "Ventas"
   shows no sales: they are not lost. Only when all is right, connect the stick again.

On a new PC the printer has to be chosen again in "Impresora": that setting belongs to the PC and is not in the
copy. **It also needs a license of its own to sell** (BR-128): the copy carries none, and the one of the old PC is
not good here. The developer issues one for the code in "Licencia", with the same last day
(`05-installing.md`, "The license"). On the same PC the license stays.

If the app does not open, or what it shows is wrong, close it and repeat from step 2 with the copy of the day
before, **with another new folder in step 3**. What was there at first is still in the first folder you created
this time, the one you wrote down. It is not always `anterior`: that one can be from an earlier restore.

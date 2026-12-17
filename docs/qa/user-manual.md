# QA: the user manual, tried by a person

The user manual (`docs/manual/`) is right when someone on their first day can work with it and nothing else. This is
how to open the app with demo data and give a person four tasks to try it. It checks the manual, not the app: the
rules have their own cases in this folder.

**Nobody's real data is touched.** The app runs from this repository with its documents folder moved to a new folder
under Windows' temporary files, as the [`verify` skill](../../.claude/skills/verify/SKILL.md) does. The store's
database is never opened. Never use `flutter run` without that skill's `driver_main.dart`, nor the installed app: both
open the database in `Documents\LicoreriaSystem`.

## Open it

Close the app if it is open: only one instance runs, and the command below would show that one. Then, in PowerShell,
from the repository's folder:

```powershell
$root = ($env:TEMP + '\manual-' + (Get-Date -Format yyyyMMdd-HHmmss)) -replace '\\', '/'
New-Item -ItemType Directory -Force "$root/data", "$root/shots" | Out-Null
fvm dart run tool/build_manual.dart
fvm flutter run -d windows --dart-define=SEED=demo "--dart-define=VROOT=$root" -t .claude/skills/verify/driver_main.dart
```

Every run starts from new demo data. Before handing it over, check that "¿Quién atiende?" offers only **Dueña Demo**
and **Asistente Demo**: any other name means that it is not the demo, so close it. To finish, close the window.

The second command prints the manual with Chrome or Edge, so one of them has to be installed. Give the person
`build/manual/manual.pdf`, printed or on another screen, and the sheet below. The users exist only in
the demo data:

| User | Role | PIN |
|---|---|---|
| Dueña Demo | Administrador | 1234 |
| Asistente Demo | Asistente | 5678 |

## The sheet for the person

It is in Spanish because the person reads it.

> Es tu primer día. Usa solo el manual y el programa. Si te pide abrir la caja, puedes tocar «Ahora no».
>
> **a.** Entra como Dueña Demo. Llegaron 4 six-packs de cerveza en lata a S/ 21.00 cada uno, con factura y de un
> proveedor que no está en la lista. Regístralo.
> *Papeles:* factura F001-000500, de "Bebidas del Norte Demo", sin RUC a la mano. La lata es Pilsen de 355 ml.
>
> **b.** Entra como Asistente Demo. Eres el asistente y llegó una caja de ron. Regístrala con ayuda del administrador.
> *Datos:* 12 botellas de ron Cartavio de 750 ml, S/ 264.00 la caja, sin documento.
>
> **c.** Entra como Dueña Demo. Llegó un producto que nunca se ha vendido en la tienda. Regístralo.
> *Datos:* 6 botellas sueltas de "Gaseosa Demo 2L", código 9990000000127, a S/ 4.00 cada una. Se venderá a S/ 6.00.
> Sin documento.
>
> **d.** Ya registraste una compra y pusiste mal la cantidad: en la tarea **a** llegaron solo 3 six-packs. ¿Qué haces?

## While they work

Do not help and do not name a button. Write down, for each task, whether they finished it, where they stopped, what
they looked for in the manual and what they had to guess.

## What each task should leave

| Task | On screen |
|---|---|
| a | "Compra registrada · S/ 84.00", "Proveedor: Bebidas del Norte Demo", and Cerveza Pilsen 355ml lata from 72 to 96 units. The six-pack is for sale only in the demo data, so they have to make it "Compra y venta" first. It warns that the six-pack sells under its cost. |
| b | "Compra registrada · S/ 264.00" and Ron Cartavio 750ml from 12 to 24 units. The catalog has no box of rum: only the administrator can add it, and changing user drops a half-written purchase. |
| c | "Gaseosa Demo 2L" in the catalog, and "Compra registrada · S/ 24.00" with it from 0 to 6 units. |
| d | The stock of Cerveza Pilsen 355ml lata at 90, set with "Contar". The purchase itself stays at 4 six-packs: it cannot be changed. |

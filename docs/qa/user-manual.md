# QA: the user manual, tried by a person

The user manual (`docs/manual/`) is right when someone on their first day can work with it and nothing else. This is
how to open the app with demo data and give a person the tasks below to try it. It checks the manual, not the app: the
rules have their own cases in this folder.

**Nobody's real data is touched.** The app runs from this repository with its documents folder moved to a new folder
under Windows' temporary files, as the [`verify` skill](../../.claude/skills/verify/SKILL.md) does. The store's
database is never opened. The first run also needs every USB stick taken out: see below. Never use `flutter run`
without that skill's `driver_main.dart`, nor the installed app: both open the database in
`Documents\LicoreriaSystem`.

## Open it

Close the app if it is open: only one instance runs, and the command below would show that one. Then, in PowerShell,
from the repository's folder:

```powershell
$root = ($env:TEMP + '\manual-' + (Get-Date -Format yyyyMMdd-HHmmss)) -replace '\\', '/'
New-Item -ItemType Directory -Force "$root/data/LicoreriaSystem/usb-simulado", "$root/shots" | Out-Null
fvm dart run tool/build_manual.dart
fvm flutter run -d windows --dart-define=SEED=demo "--dart-define=VROOT=$root" -t .claude/skills/verify/driver_main.dart
```

Every run starts from new demo data. The folder `usb-simulado` plays the USB stick of task **dd**: the demo never
writes to a real one. Before handing it over, check that "¿Quién atiende?" offers only **Dueña Demo**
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
>
> **e.** Entra como Asistente Demo. Abre la caja: en el cajón hay S/ 150.00 para dar vuelto.
>
> **f.** Un cliente compra una jaba de Cerveza Pilsen 650 ml helada. Trae las 12 botellas vacías y la jaba. Paga con
> un billete de S/ 100.00. Cóbrale. ¿Cuánto vuelto le das?
>
> **g.** Otro cliente compra 2 Gaseosas Inca Kola de 500 ml. Paga S/ 2.00 con Yape y el resto en efectivo. Cóbrale.
>
> **h.** El cliente de la tarea **g** se arrepiente y devuelve las gaseosas. Anula la venta. ¿Qué le devuelves?
>
> **i.** Sacaste S/ 20.00 del cajón para comprar hielo. Regístralo.
>
> **j.** Al cliente de la tarea **f** le diste la boleta 001-000050 del talonario, y no la anotaste al cobrar. Anótala.
>
> **k.** Termina el día: cierra la caja. En el cajón hay S/ 180.00.
>
> **l.** Entra como Dueña Demo. Contaste las Gaseosas Guaraná de 1.5 L de toda la tienda: hay 30. Corrige el stock.
>
> **m.** Al acomodar, se rompieron 2 botellas de Cerveza Cusqueña de 620 ml. Regístralo.
>
> **n.** Un vecino se llevó un paquete de 15 botellas de Agua Cielo de 625 ml para una fiesta, y te pagó S/ 18.00 en
> efectivo. Regístralo.
> *Si necesitas abrir la caja:* en el cajón hay S/ 150.00.
>
> **o.** Llegó un producto que la tienda nunca ha vendido. Va en una categoría nueva, "Pisco". Agrégalo y pon su stock.
> *Datos:* "Pisco Demo Quebranta 700ml", código 9990000000158, se venderá a S/ 35.00. Hay 6 botellas.
>
> **p.** La Gaseosa Kola Real de 3 L sube de S/ 6.00 a S/ 6.50 la unidad, y quieres que el programa avise cuando
> queden 6 o menos. Cámbialo.
>
> **q.** Entra como Asistente Demo. En una venta, un cliente trae un producto cuyo código no está en el catálogo:
> agrégalo a la venta, sin cobrar. Después entra como Dueña Demo y revisa ese producto: ponle stock mínimo 12.
> *Datos:* "Galleta Demo 50g", código 9990000000165, a S/ 1.50.
>
> **r.** Ya no vas a vender la Cerveza Pilsen de 305 ml. Haz que no salga más en la venta.
>
> **s.** Empiezas a dejar de vender el six-pack de la Cerveza Pilsen de 355 ml lata, y te arrepientes antes de guardar.
> Sal sin que cambie nada: el six-pack tiene que seguir a la venta.
>
> **t.** Entra como Asistente Demo. Un cliente pide 2 Gaseosas Inca Kola de 500 ml. Antes de cobrarle, presionas
> «Cambiar usuario» sin querer. Sigue con la venta como estaba.
>
> **u.** Entra como Dueña Demo. Si pregunta por la venta de la tarea **t**, descártala. Vas a empezar a fiarle a un
> vecino. Regístralo y anota lo que ya te debía.
> *Datos:* "Cliente Cuatro". Quieres que el programa avise cuando deba más de S/ 50.00. En el cuaderno de noviembre
> debe S/ 35.00.
>
> **v.** Entra como Asistente Demo. Cliente Cuatro se lleva al fiado un Ron Cartavio de 750 ml. Regístralo.
> *Si necesitas abrir la caja:* en el cajón hay S/ 150.00.
>
> **w.** Cliente Uno paga S/ 20.00 de lo que debe, con Yape. Regístralo. ¿Cuánto debe ahora?
>
> **x.** Registra que Cliente Dos pagó S/ 30.00 de su fiado en efectivo. Después te das cuenta de que quien te dio ese
> dinero fue Cliente Cuatro. Corrígelo.
>
> **y.** Entra como Dueña Demo. Cliente Dos no te paga: haz que no pueda llevar más al fiado. ¿Todavía puede pagar lo
> que debe?
>
> **z.** Entra como Dueña Demo. En «Catálogo» empiezas a agregar un producto nuevo y escribes su nombre, y sin querer
> presionas «Cambiar usuario». Sigue con el producto como estaba. Después, en «Carga masiva», escribe el nombre de otro
> y sal sin guardarlo.
>
> **aa.** Entra como Dueña Demo. Empieza a ayudarte otra persona, "Asistente Dos Demo". Créale su usuario, con el
> PIN 2468, y que pruebe entrar.
>
> **bb.** Entra como Dueña Demo. Asistente Demo olvidó su PIN: ponle 1111. Asistente Dos Demo ya no va a venir: haz
> que no pueda entrar.
>
> **cc.** Entra como Dueña Demo. Cambia el mensaje del final del ticket a "Gracias, vuelva pronto".
> *Datos:* si el programa no acepta el RUC, el tuyo es 20000000001.
>
> **dd.** Entra como Dueña Demo. La memoria USB ya está conectada: haz tu primera copia en ella.
>
> **ff.** Entra como Dueña Demo. Quieres saber cuánto vendiste hoy, cuánto ganaste y qué producto salió más.
>
> **gg.** Entra como Dueña Demo. Quieres saber cuánto de lo vendido hoy te pagaron en efectivo, qué venta se anuló y
> qué salió de la tienda sin venderse. Después guarda los reportes de hoy para verlos en Excel.
>
> **hh.** Entra como Asistente Demo. Quien instaló el programa te pide el código de la computadora para renovar la
> licencia: búscalo. Después di qué se deja de poder hacer cuando la licencia se termina, y qué se puede seguir haciendo.
>
> **ii.** Entra como Dueña Demo. Contaste la Cerveza Pilsen de 355 ml lata de toda la tienda: hay 14 six-packs y 3
> latas sueltas. Corrige el stock.

## While they work

Do not help and do not name a button. Write down, for each task, whether they finished it, where they stopped, what
they looked for in the manual and what they had to guess.

## The first run

The demo data already has a store and an administrator, so the first run needs an empty database.

**Take every USB stick out of the PC first, and connect none until the window is closed.** Without the demo flag the
app sees the real sticks, not `usb-simulado`, and it can copy the test database over the copies of a stick.

Then close the app, run the first two commands of "Open it" again and then the third without
`--dart-define=SEED=demo`. Then give the person this task:

> **ee.** Es la primera vez que se abre el programa en tu tienda. Prepáralo.
> *Datos:* "Licorería Demo", RUC 20000000001, "Av. Demo 123", categoría 1 del Nuevo RUS. Usa el nombre y el PIN que
> quieras.

## What each task should leave

| Task | On screen |
|---|---|
| a | "Compra registrada · S/ 84.00", "Proveedor: Bebidas del Norte Demo", and Cerveza Pilsen 355ml lata from 72 to 96 units. The six-pack is for sale only in the demo data, so they have to make it "Compra y venta" first. It warns that the six-pack sells under its cost. |
| b | "Compra registrada · S/ 264.00" and Ron Cartavio 750ml from 12 to 24 units. The catalog has no box of rum: only the administrator can add it, and changing user means discarding a half-written purchase. |
| c | "Gaseosa Demo 2L" in the catalog, and "Compra registrada · S/ 24.00" with it from 0 to 6 units. |
| d | The stock of Cerveza Pilsen 355ml lata at 90, set with "Contar". The dialog has a field for the six-pack too, since task a makes it "Compra y venta": 15 six-packs, or 90 loose units, are both right. The purchase itself stays at 4 six-packs: it cannot be changed. |
| e | "Caja abierta." and, on the dark bar, "Caja abierta · hoy". Caja says "Monto inicial S/ 150.00". |
| f | "Venta N° 1 registrada", "Vuelto S/ 50.00": the crate at S/ 45.00 and its chilled surcharge of S/ 5.00, with "Devuelve todo" and no deposit. Botella 650ml retornable goes from 240 to 252, Jaba plástica x12 from 20 to 21. |
| g | "Venta N° 2 registrada" and "Recibió S/ 5.00 · Mixto": S/ 2.00 by Yape and S/ 3.00 in cash. The checkout does not ask for a Boleta: it is not over S/ 5.00. |
| h | The void dialog says to give back "S/ 3.00 en efectivo, de la caja" and "S/ 2.00 por Yape, fuera del sistema". Then "Venta N° 2 anulada.", and sale 2 shows "Anulada" in Ventas. |
| i | "Movimiento registrado.", a withdrawal of S/ 20.00 with its reason, and "Monto esperado S/ 180.00". |
| j | "Boleta 001-000050 anotada en la venta N° 1.", from Ventas. It is the first Boleta of the demo data, so the series and the number are typed, not suggested. |
| k | "Diferencia: Cuadra", with no "Ventas sin boleta" in the dialog: sale 1 has its Boleta and sale 2 is voided. Then "Caja cerrada.". |
| l | "Contar stock" with "Diferencia: +22", then "Stock de Gaseosa Guaraná 1.5L: 30 unidades.". It loses "Bajo el mínimo" and leaves "Por reponer". |
| m | A "Merma" of 2 units with its reason, then "Salida registrada. Stock de Cerveza Cusqueña 620ml retornable: 46 unidades.". |
| n | A "Salida externa" of 15 units, not 1 pack. With the cash closed (after task k, or after "Ahora no" at sign-in) both ways are right: opening the cash first, or seeing "No hay una caja abierta para anotar el cobro. Ábrela, o deja el monto vacío." and then opening it from Caja. Then "Salida registrada. Stock de Agua Cielo 625ml: 45 unidades. Entraron S/ 18.00 a la caja.", and Caja shows "Salidas externas S/ 18.00". |
| o | "Categoría guardada." with "Pisco · 0 productos" in Categorías, then "Producto agregado." with the pisco in "Pisco", "Sin stock". Counting it says "Diferencia: +6" and "Stock de Pisco Demo Quebranta 700ml: 6 unidades.". |
| p | "Producto guardado.", and the detail shows "Unidad × 1 · S/ 6.50" and "Stock mínimo 6 unidades". The price is changed by opening the "Unidad" row, then "Guardar presentación" and "Guardar". |
| q | As the assistant: "No encontramos el código 9990000000165.", "Darlo de alta", then "Producto agregado." with the cookie in the cart. As the administrator: "Por revisar · 1", the cookie in the category the assistant chose (quick add starts with none, and saving without one says "Elige una categoría."), then "Producto guardado." and "Por revisar · 0", with "Stock mínimo 12 unidades". The task does not ask for its category, but the manual tells the administrator to check it: leaving it where it is and creating one for it are both right. |
| r | The product shows "Inactivo", with only "Editar" and "Reactivar". In Venta, "Pilsen 305" finds nothing. |
| s | In "Editar producto", the "Six-pack" row opened, "Presentación activa" switched off and "Guardar presentación" pressed. Leaving by the back arrow shows "¿Salir sin guardar? Se pierden los cambios de este producto.", and "Salir sin guardar" goes back to the catalog with the six-pack still in the detail and on sale. Leaving without having pressed "Guardar presentación" asks nothing, and is right too. Added with D45.3 (2026-12-18). |
| t | "¿Descartar esta venta? Se pierde su línea.", and after "Volver" the cart still has the 2 gaseosas and "Asistente Demo" is still at the top right. Added with D47 (2026-12-19). |
| u | "Datos de Cliente Cuatro guardados.", then "Deuda anterior de S/ 35.00 anotada a Cliente Cuatro.". The detail shows "Debe S/ 35.00" and "Límite S/ 50.00", and the movement its note. It needs no open cash. |
| v | At checkout, "Con esta venta deberá S/ 63.00" and "Pasa su límite de S/ 50.00. Puedes fiarle igual.". Then "Venta N° … registrada" and "Fiado: S/ 28.00". Clientes shows "Debe S/ 63.00" and "Pasó su límite". The checkout says that a Boleta corresponds; recording one or not are both right. |
| w | "Pago de S/ 20.00 de Cliente Uno registrado." and "Debe S/ 25.00", with "Pago · Yape" in the movements. The expected cash does not change. |
| x | The S/ 30.00 payment of Cliente Dos voided with a reason, "Movimiento anulado.", and Cliente Dos owing S/ 120.00 again. Then the same payment in cash from Cliente Cuatro, who owes S/ 33.00. The void dialog says to give nothing back when the payment was only recorded wrong: the money is Cliente Cuatro's and stays in the drawer. The expected cash ends S/ 30.00 above where it was before the task. |
| y | In "Editar cliente", "Puede llevar fiado" off. The detail says "No tiene fiado permitido: puede pagar lo que debe, pero no llevar más.", and Cliente Dos still owes S/ 120.00. The list goes on saying "Pasó su límite", not "Sin fiado" (D52). The answer is yes: "Cobrar fiado" is still there. |
| z | "¿Salir sin guardar? Se pierde este producto." after "Cambiar usuario", and after "Volver" the name is still written and the owner still signed in. In "Carga masiva", "¿Salir de la carga masiva?" on "Salir", and "Salir" there goes back to the catalog with nothing saved. Added with D50.1 and D50.2 (2026-12-20). |
| aa | "Asistente agregado.", and "Asistente Dos Demo" at the top right with "Asistente" after signing in with 2468. |
| bb | "PIN cambiado." for Asistente Demo, who then signs in with 1111. Asistente Dos Demo shows "Inactivo" in "Usuarios" and is not in "¿Quién atiende?". |
| cc | "Datos guardados.". The demo's RUC, all zeros, is refused first with "Ese RUC no es válido. Revisa cada número.", so the given one is typed. |
| dd | "Copia guardada en usb-simulado (…). Ya puedes retirarla." and today's date in "Última copia en USB". |
| ff | In "Reportes", "Día" and "Resumen". With tasks b, f, g, h and v done that day and no other sale: "Vendido S/ 78.00", "Ventas 2", "Ganancia bruta S/ 6.00", "Margen 21%", "Por frío S/ 5.00", "Depósitos cobrados S/ 0.00" and "S/ 50.00 vendidos sin costo conocido no entran en la ganancia.". In "Productos", "Cerveza Pilsen 650ml retornable" heads "Más vendidos" with 12 units. |
| gg | In "Reportes", "Día". With tasks f, g, h, m, n and v done that day and no other sale or exit: "Pagos y horas" shows "Efectivo S/ 50.00", "Fiado S/ 28.00" and "Total S/ 78.00". "Anuladas y salidas" shows sale 2, S/ 5.00, with its reason and who voided it; a "Merma" of 2 units and a "Salida externa" of 15, both "Sin costo"; and "Cobrado en efectivo S/ 18.00". Then "Exportar CSV" and "Se guardó en …": nine files in `data/LicoreriaSystem/reports`, inside the folder of the run. Added 2026-12-21. |
| hh | "Licencia", from the user menu: "Esta es la versión de demostración: no necesita licencia." and, under "Código de esta computadora", four groups of four characters. "Copiar código" answers "Código copiado.". The answer: 7 days after the last one, charging a sale and noting what was paid for a "Salida externa" stop, and everything else goes on. The code is of the PC it runs on: do not write it down in the results. Added 2026-12-25. |
| ii | In "Contar stock", 14 in "Six-pack (6 u.)" and 3 in "Unidades sueltas": "Total: 87 unidades". Then "Stock de Cerveza Pilsen 355ml lata: 87 unidades.". The six-pack has its field because task a makes it "Compra y venta". Added 2026-12-29. |
| ee | The three steps, a recovery code written on paper before "Ya lo anoté", and the screen "Impresora" with the person's name and "Administrador" at the top right. |

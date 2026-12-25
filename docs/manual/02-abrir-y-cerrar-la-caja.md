# Abrir y cerrar la caja

La caja lleva la cuenta del efectivo del cajón durante el día. Ábrela al empezar, anota cada vez que sacas o pones dinero, y ciérrala al terminar, contando lo que hay en el cajón.

> **Sin caja abierta no se puede cobrar.** Puedes armar una venta, pero para cobrarla primero abre la caja.

## Abrir la caja

**Quién puede:** el administrador y el asistente.

### Pasos

1. Entra con tu nombre y tu PIN. Si no hay caja abierta, sale «Abrir caja».
2. Cuenta el efectivo que dejas en el cajón para dar vuelto.
3. Escríbelo en «Monto inicial (S/)», por ejemplo 150.00.
4. Presiona «Abrir caja».

![El cuadro para abrir la caja, con el monto inicial escrito.](images/abrir-caja.png)

Si todavía no vas a vender, presiona «Ahora no». Puedes usar el resto del programa y abrir la caja después: abre «Caja», en la barra de arriba, y presiona «Abrir caja».

### Qué debes ver al final

El mensaje «Caja abierta.» y, en la barra de arriba, «Caja abierta · hoy».

### Qué no se puede deshacer

- El monto inicial no se cambia después. Si escribiste de menos, registra la diferencia como [ingreso](#registrar-un-retiro-o-un-ingreso). Si escribiste de más, como retiro. En el «Motivo», explica que corriges el monto inicial. Hazlo solo mientras esa caja siga abierta y la barra de arriba diga «Caja abierta · hoy»: después ya no se corrige, como explica [Registrar un retiro o un ingreso](#registrar-un-retiro-o-un-ingreso).

## Registrar un retiro o un ingreso

Un retiro es dinero que sacas del cajón: para pagar al proveedor, el hielo o el almuerzo. Un ingreso es dinero que pones: por ejemplo, sencillo para dar vuelto.

**Quién puede:** el administrador y el asistente.

### Pasos

1. Abre «Caja», en la barra de arriba.
2. Presiona «Retiro» si sacas dinero, o «Ingreso» si pones.
3. Escribe el «Monto (S/)».
4. Escribe el «Motivo», por ejemplo «Pago del hielo». Es obligatorio.
5. Presiona «Guardar».

![La caja abierta: el monto inicial, lo que entró y salió, el monto esperado y los movimientos del día.](images/caja-abierta.png)

> **Si sale «Según el sistema hay … en caja. ¿Retirar … igual?»**, el programa espera menos dinero en el cajón del que quieres sacar. Revisa el monto. Si está bien, presiona «Retirar igual»: la diferencia saldrá al cerrar la caja.

### Qué debes ver al final

El mensaje «Movimiento registrado.». En «Movimientos» sale una fila con la hora, el motivo y tu nombre, y «Monto esperado» cambia.

### Qué no se puede deshacer

- Un retiro o un ingreso registrado no se puede borrar ni cambiar. Si te equivocaste, registra el contrario por el mismo monto y explica en el «Motivo» qué corriges.
- Un monto mal escrito, también el inicial, se corrige solo mientras esa caja siga abierta y la barra de arriba diga «Caja abierta · hoy». Si ya se cerró, no lo corrijas en la caja siguiente: la diferencia ya quedó en ese cierre, y la caja siguiente saldría con una diferencia falsa. Si sigue abierta pero es de un día anterior, tampoco se corrige: ciérrala y explica la diferencia en «Nota (opcional)».

## Cerrar la caja

Al terminar el día, cuentas el efectivo del cajón y el programa lo compara con lo que espera.

**Quién puede:** el administrador y el asistente.

### Pasos

1. Abre «Caja» y presiona «Cerrar caja».
2. Revisa la izquierda: «Monto inicial», «Ventas en efectivo», «Ingresos», «Retiros» y, al final, «Monto esperado», que es lo que debería haber en el cajón. Otras filas salen solo cuando tienen un monto, como «Anulaciones», «Cobros de fiado» y «Salidas externas»: si no ves una, es que no hubo. Una venta anulada sigue contada en «Ventas en efectivo»: lo que devolviste se resta en «Anulaciones».
3. Cuenta todo el efectivo del cajón y escribe el total en «Monto contado (S/)».
4. Mira «Diferencia», que sale cuando escribes el monto. Si dice «Cuadra», el cajón tiene lo esperado. Un monto con signo menos es lo que falta.
5. Si hay diferencia y sabes por qué, escríbelo en «Nota (opcional)».
6. Si quedaron ventas sin boleta, salen a la derecha: revisa [las ventas sin boleta](#las-ventas-sin-boleta-al-cerrar). Si no sale nada a la derecha, todas las ventas tienen su boleta.
7. Presiona «Cerrar caja».
8. Si no cuadra, sale «Faltan …» o «Sobran …», con lo esperado y lo contado. Cuenta otra vez. Si el conteo está bien, presiona «Cerrar igual».

![El cierre de caja: lo esperado, lo contado, la diferencia y las ventas sin boleta.](images/cerrar-caja.png)

### Qué debes ver al final

El mensaje «Caja cerrada.», y en «Caja», «Caja cerrada». La impresora saca el cierre de caja: lo vendido, cada forma de pago, los retiros e ingresos con sus motivos, lo esperado y lo contado. Guárdalo.

### Qué no se puede deshacer

- Una caja cerrada no se vuelve a abrir. Para seguir vendiendo, abre una nueva.
- El programa no corrige la diferencia: la guarda tal como quedó, con tu nota.

## Las ventas sin boleta al cerrar

Cada venta de más de S/ 5.00 lleva su boleta. Los S/ 5.00 cuentan lo vendido, sin los depósitos de los envases. Las ventas de hasta S/ 5.00 que no la llevaron se juntan en una sola boleta del día, la boleta única. El programa no imprime boletas: las llenas en el talonario y anotas su número.

**Quién puede:** quien cierra la caja.

### Pasos

1. En «Cerrar caja», mira «Ventas sin boleta», a la derecha.
2. «Hasta S/ 5.00» dice cuántas ventas pequeñas no llevaron boleta y cuánto suman. Llena una boleta del talonario por ese total.
3. Marca «Ya llené la boleta única por …». Sale la boleta que sigue, por ejemplo «Boleta 001-000048»: revisa que el talonario tenga ese número. Si no, presiona «Cambiar número» y copia la serie y el número del talonario.
4. Si sale «De más de S/ 5.00», son ventas a las que les correspondía una boleta cada una. Si la diste y no la anotaste, presiona «Cancelar» y anótala en «Ventas», como explica el capítulo «Anular una venta y anotar boletas». Después vuelve a cerrar.

### Qué debes ver al final

En el cierre impreso, «Boleta única» con su número. Si no marcaste la casilla, dice «SIN ANOTAR».

### Qué no se puede deshacer

- Después de cerrar, ya no se puede anotar la boleta única ni la boleta de una venta de esa caja.

## Problemas comunes

### Sale «Caja de ayer» o «Caja del …»

Alguien no cerró la caja de un día anterior. Mientras siga abierta, no se puede vender, anular ni registrar retiros o ingresos. El día de ventas no termina a la medianoche: termina a la hora de corte de la tienda, que suele ser las 5 de la mañana. El administrador la ve en «Datos de la tienda», en «El día de ventas empieza a las». Una venta a la 1 de la mañana cuenta en el día anterior.

**Quién puede:** el administrador y el asistente.

1. Al entrar, sale «Caja de un día anterior». Presiona «Ir a cerrar». Si presionaste «Ahora no», abre «Caja».
2. Sigue los pasos de [Cerrar la caja](#cerrar-la-caja), con el efectivo que hay ahora en el cajón.
3. Abre la caja de hoy, como en [Abrir la caja](#abrir-la-caja).

**Al final:** en la barra de arriba sale «Caja abierta · hoy».

### En la venta sale «No hay caja abierta.»

Puedes seguir armando la venta, pero no cobrarla.

**Quién puede:** el administrador y el asistente.

1. Presiona «Ir a caja». El carrito no se pierde.
2. Presiona «Abrir caja» y sigue los pasos de [Abrir la caja](#abrir-la-caja).
3. Vuelve a «Venta» y cobra.

**Al final:** el aviso desaparece y «Cobrar» funciona.

### El cierre no se imprimió

**Quién puede:** el administrador y el asistente.

1. Revisa el papel y el cable de la impresora.
2. Si en la barra de arriba sale «… tickets sin imprimir», el cierre está en esa cola: presiona «Reintentar», como explica el capítulo «Vender y cobrar», en «El ticket no salió».
3. Si no sale ese aviso, abre «Caja» y presiona «Reimprimir último cierre». Solo aparece mientras no hay otra caja abierta.

**Al final:** sale «Cierre enviado a imprimir.» y la impresora lo saca.

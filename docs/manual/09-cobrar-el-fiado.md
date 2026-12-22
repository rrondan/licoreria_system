# Cobrar el fiado

Cuando un cliente paga todo o una parte de lo que debe, se registra en «Clientes». No es una venta: no lleva productos y no cambia el stock. Para venderle al fiado, mira el capítulo «Vender y cobrar».

> **Antes de empezar:** abre la caja, como explica el capítulo «Abrir y cerrar la caja». Sin la caja de hoy abierta no se puede cobrar un fiado, ni siquiera con Yape.

## Cobrar un fiado

**Quién puede:** el administrador y el asistente.

### Pasos

1. Abre «Clientes», en la barra de arriba.
2. Escribe el nombre en «Buscar por nombre» y elige al cliente. Revisa a la derecha que sea él, y cuánto «Debe».
3. Presiona «Cobrar fiado». Arriba dice a quién le cobras.
4. Escribe en «Monto (S/)» cuánto paga. Si paga todo, presiona «Todo: …».
5. En «¿Cómo paga?», elige «Efectivo», «Yape», «Plin» o «Tarjeta». Empieza en «Efectivo».
6. Si paga en efectivo, guarda el efectivo en el cajón. Si paga de otra forma, confirma que el pago llegó.
7. Presiona «Registrar pago».

![Cobrar fiado a Cliente Uno: debe S/ 45.00 y paga S/ 20.00 con Yape.](images/cobrar-fiado.png)

### Qué debes ver al final

«Pago de … de … registrado.», y «Debe» baja por ese monto, o dice «No debe nada». En «Movimientos» sale el pago, con la forma de pago y tu nombre. Si fue en efectivo, en «Caja» sube «Cobros de fiado».

Este pago no imprime ticket. Si el cliente quiere comprobarlo, muéstrale sus «Movimientos».

### Qué no se puede deshacer

- Un pago registrado no se cambia. Si te equivocaste, [anúlalo](#anular-un-pago-mal-registrado) el mismo día, antes de cerrar la caja.
- El pago baja lo que debe en total: no se elige qué venta está pagando.

## Anular un pago mal registrado

Se anula cuando te equivocaste de cliente, de monto o de forma de pago. Después se registra el correcto.

**Quién puede:** el asistente anula solo los pagos que él cobró. El administrador anula cualquiera. En los dos casos, solo mientras siga abierta la caja de ese mismo día.

El día no termina a la medianoche: termina a la hora de corte de la tienda, que suele ser las 5 de la mañana (el administrador la ve en «Datos de la tienda», en «El día de ventas empieza a las»). A las 12:20 de la noche, un pago de las 11:30 todavía es «de hoy» y se puede anular.

### Pasos

1. En «Clientes», elige al cliente que tiene el pago equivocado.
2. En «Movimientos», busca el pago y presiona «Anular», debajo de su monto.
3. Lee cómo queda la cuenta, por ejemplo «Cliente Dos pasa a deber S/ 120.00.»
4. Lee «Si el cliente quiere su dinero, devuélvele …». Devuelve el dinero solo si el cliente te pagó y quiere su dinero de vuelta. Si solo lo registraste mal, por ejemplo a otro cliente, no devuelvas nada: lo registras bien en el último paso.
5. Escribe el «Motivo», por ejemplo «Me equivoqué de cliente». Es obligatorio.
6. Presiona «Anular».
7. Si alguien sí pagó, registra el pago correcto, como en [Cobrar un fiado](#cobrar-un-fiado), a nombre de quien pagó.

![Anular un pago de S/ 30.00 en efectivo de Cliente Dos: dice cuánto pasa a deber, cuánto devolver si quiere su dinero, y que no se devuelve nada si te equivocaste de cliente.](images/anular-pago.png)

> **Si sale «Según el sistema hay … en caja. ¿Devolver … igual?»**, el programa espera menos efectivo en el cajón del que sale con la anulación. Revisa el monto. Si está bien, presiona «Anular igual». Si de verdad le devolviste el dinero, la diferencia saldrá al cerrar la caja. Si solo lo registraste mal, por ejemplo a otro cliente, también es «Anular igual»: al registrar el pago correcto en efectivo, el monto vuelve a la caja y no queda ninguna diferencia.

### Qué debes ver al final

«Movimiento anulado.» El cliente vuelve a deber ese monto, y el pago queda en sus movimientos, tachado, con quién lo anuló y el motivo. Si fue en efectivo, en «Caja» sale una «Anulación» por ese monto.

### Qué no se puede deshacer

- Un pago anulado no se recupera. Si fue un error, regístralo otra vez.
- Cuando la caja se cierra, o cuando ya es de un día anterior, sus pagos no se anulan. Mira [Un pago está mal y la caja ya se cerró](#un-pago-está-mal-y-la-caja-ya-se-cerró).

## Problemas comunes

### Sale «No hay caja abierta. Ábrela para cobrar el fiado.»

«Cobrar fiado» no se puede presionar hasta abrir la caja.

**Quién puede:** el administrador y el asistente.

1. Abre «Caja» y presiona «Abrir caja», como explica el capítulo «Abrir y cerrar la caja».
2. Vuelve a «Clientes» y cobra.

**Al final:** «Cobrar fiado» se puede presionar.

### Sale «La caja abierta es de un día anterior. Ciérrala y abre la de hoy para cobrar el fiado.»

Alguien no cerró la caja de otro día. Un pago de fiado de esa caja ya no se puede anular, aunque siga abierta. Si hay uno mal, sigue [Un pago está mal y la caja ya se cerró](#un-pago-está-mal-y-la-caja-ya-se-cerró).

**Quién puede:** el administrador y el asistente.

1. Cierra esa caja y abre la de hoy, como explica el capítulo «Abrir y cerrar la caja».
2. Vuelve a «Clientes» y cobra.

**Al final:** el aviso desaparece y «Cobrar fiado» se puede presionar.

### Sale «Solo debe …: no se puede cobrar más.»

Escribiste más de lo que debe. No se puede cobrar por adelantado. Escribe hasta lo que debe, o presiona «Todo: …», y dale su vuelto.

### No sale el botón «Cobrar fiado»

El cliente no debe nada. Revisa que hayas elegido al cliente correcto.

### No sale «Anular» en un movimiento

- Si dice «Venta N° …», se quita anulando la venta en «Ventas», como explica el capítulo «Anular una venta y anotar boletas».
- Si es un pago que cobró otra persona, el asistente no puede anularlo: pídeselo al administrador, el mismo día, antes de cerrar la caja.
- Si es una «Deuda anterior», solo la anula el administrador.
- Si es un pago de una caja que ya se cerró, no se puede anular. Mira [Un pago está mal y la caja ya se cerró](#un-pago-está-mal-y-la-caja-ya-se-cerró).
- Si dice «Anulado por …», ya está anulado.
- Si dice «Este pago es de un día anterior y ya no se puede anular.», no se anula, tampoco después de cerrar esa caja. Mira [Un pago está mal y la caja ya se cerró](#un-pago-está-mal-y-la-caja-ya-se-cerró).

### Un pago está mal y la caja ya se cerró

Un pago solo se anula mientras siga abierta la caja de ese mismo día. Si esa caja ya se cerró, o sigue abierta desde un día anterior, ya no se anula, y el programa todavía no tiene otra forma de corregirlo. Por eso, revisa los pagos de fiado cada día, antes de cerrar la caja.

1. Apunta en un papel el cliente, el monto, la fecha y cuál es el error.
2. Avísale al administrador.

### El cliente tiene dinero «A su favor» y lo pide en efectivo

Pasa cuando se anula una venta o una deuda que ya había pagado. Ese dinero le queda para su próxima compra al fiado: al cobrarla, el programa lo descuenta solo. El programa todavía no registra que se lo devuelvas en efectivo: consulta al administrador.

Si sale «No tiene fiado permitido: no puede usar lo que tiene a su favor.», el administrador tiene que permitirle el fiado otra vez, en «Editar».

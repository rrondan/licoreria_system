# Registrar clientes

«Clientes» lista a quienes les fías: cuánto debe cada uno, cuál es su límite y todo lo que llevó y pagó. Para fiarle a alguien, primero se le registra aquí.

> **Solo se registra a quien le fías.** Para vender y cobrar en el momento no hace falta registrar al cliente.

## Ver la cuenta de un cliente

**Quién puede:** el administrador y el asistente.

### Pasos

1. Abre «Clientes», en la barra de arriba. Debajo del título sale cuántos clientes hay y cuánto deben entre todos.
2. Escribe parte del nombre en «Buscar por nombre», o haz clic en el cliente. Con las flechas ↑ y ↓ pasas de uno a otro.
3. Mira a la derecha lo que debe, su límite y sus «Movimientos», con el más reciente arriba.

![Clientes, con Cliente Uno elegido: lo que debe, su límite y sus movimientos.](images/clientes.png)

### Qué dice cada marca

- **«Debe»**: lo que le falta pagar. Es un solo monto, no una lista de ventas por cobrar.
- **«No debe nada»**: está al día.
- **«A su favor»**: tiene dinero en la tienda, que se usa en su próxima compra al fiado. Pasa cuando se anula algo que ya había pagado.
- **«Pasó su límite»**: debe más de lo que el administrador le puso como límite. El programa avisa, pero deja fiarle.
- **«Sin fiado»**: no puede llevar más al fiado. Si debe algo, todavía puede pagarlo. Si además pasó su límite, la lista solo dice «Pasó su límite»: haz clic en él y mira a la derecha si puede llevar fiado.

### Qué dice cada movimiento

- **«Venta N° …»**: lo que llevó al fiado en esa venta.
- **«Deuda anterior»**: lo que ya debía antes de usar el programa, con la nota de dónde viene.
- **«Pago · …»**: lo que pagó y cómo, por ejemplo «Pago · Yape». Sale en verde y con signo menos.
- **«Anulado por …»**: un movimiento que se anuló, con el motivo. Su monto sale tachado y ya no cuenta.

Cada uno dice la fecha, la hora y quién lo registró.

### Qué debes ver al final

El cliente elegido en la lista, con su cuenta a la derecha.

## Registrar un cliente

**Quién puede:** el administrador.

### Pasos

1. En «Clientes», busca el nombre antes: un cliente repetido no se puede borrar.
2. Presiona «Nuevo cliente».
3. Escribe el «Nombre». Si ya hay otro con el mismo nombre, agrégale algo que los distinga.
4. Si quieres, escribe el «Teléfono (opcional)». Al fiar sale al lado del nombre. En «Nota (opcional)» puedes escribir algo para reconocerlo.
5. Deja activado «Puede llevar fiado».
6. En «Límite de fiado (S/, opcional)», escribe desde qué monto quieres que el programa avise, por ejemplo 50.00. Si lo dejas vacío o en 0, no tiene límite y el programa no avisa nunca.
7. Presiona «Guardar».

![Nuevo cliente: el nombre, la nota, el fiado permitido y un límite de S/ 50.00.](images/nuevo-cliente.png)

### Qué debes ver al final

«Datos de … guardados.», y el cliente elegido en la lista, con «No debe nada».

### Qué hacer después

Si ya te debía algo de antes, [anota su deuda](#pasar-las-deudas-del-cuaderno).

### Qué no se puede deshacer

- Un cliente no se puede borrar. Si tiene un error, corrígelo con [Editar](#cambiar-los-datos-o-el-límite). Si ya no le fías, [quítale el fiado](#dejar-de-fiarle-a-un-cliente).

## Pasar las deudas del cuaderno

Lo que un cliente ya debía antes de usar el programa se anota una vez. No hace falta abrir la caja: anotarlo no cambia el efectivo ni el stock.

**Quién puede:** el administrador.

### Pasos

1. Suma en el cuaderno todo lo que debe el cliente. Basta con un solo monto.
2. En «Clientes», elige al cliente. Si no está, [regístralo](#registrar-un-cliente) antes.
3. Presiona «Anotar deuda anterior».
4. Escribe el «Monto (S/)».
5. En «De dónde viene», escribe de dónde sale la deuda, por ejemplo «Cuaderno, noviembre». Es obligatorio.
6. Presiona «Guardar».
7. Marca esa deuda en el cuaderno, para no anotarla dos veces.

![Deuda anterior de Cliente Cuatro: S/ 35.00, del cuaderno.](images/deuda-anterior.png)

### Qué debes ver al final

«Deuda anterior de … anotada a …». A la derecha, «Debe» sube por ese monto, y en «Movimientos» sale «Deuda anterior» con tu nota.

### Si la anotaste mal

1. En los «Movimientos» del cliente, busca esa «Deuda anterior» y presiona «Anular», debajo de su monto.
2. Lee cómo queda su cuenta y escribe el «Motivo», por ejemplo «Monto equivocado». Es obligatorio.
3. Presiona «Anular». Sale «Movimiento anulado.»
4. Anótala otra vez con el monto correcto.

### Qué no se puede deshacer

- Una deuda anulada no se recupera, pero puedes anotarla otra vez. La anulada queda en sus movimientos, tachada.
- Si anulas una deuda que el cliente ya había pagado, lo que pagó queda «A su favor».

> **No anotes aquí lo que se lleva hoy.** Eso es una venta al fiado, como explica el capítulo «Vender y cobrar»: así también baja el stock.

## Cambiar los datos o el límite

**Quién puede:** el administrador.

### Pasos

1. En «Clientes», elige al cliente y presiona «Editar».
2. Cambia lo que haga falta: el nombre, el teléfono, la nota o el límite.
3. Presiona «Guardar».

### Qué debes ver al final

«Datos de … guardados.», y los datos nuevos a la derecha. Lo que debe no cambia.

## Dejar de fiarle a un cliente

El cliente sigue en la lista y puede pagar lo que debe, pero ya no sale al vender al fiado.

**Quién puede:** el administrador.

### Pasos

1. En «Clientes», elige al cliente y presiona «Editar».
2. Desactiva «Puede llevar fiado». El límite se esconde, pero no se pierde.
3. Presiona «Guardar».

### Qué debes ver al final

Si debe algo, a la derecha sale «No tiene fiado permitido: puede pagar lo que debe, pero no llevar más.» Si no debe nada, «No tiene fiado permitido.» En la lista sale «Sin fiado», o «Pasó su límite» si debe más de su límite.

### Qué hacer después

Para volver a fiarle, presiona «Editar» y activa «Puede llevar fiado».

## Problemas comunes

### No salen los botones «Nuevo cliente», «Editar» ni «Anotar deuda anterior»

Eres el asistente. Puedes ver las cuentas, vender al fiado y cobrar, pero los clientes los registra y los cambia el administrador. Para que entre, haz clic en tu nombre, arriba a la derecha, y presiona «Cambiar usuario».

### «Anotar deuda anterior» no se puede presionar

El cliente no tiene fiado permitido. Debajo de lo que debe, el programa te dice que se lo permitas en «Editar».

**Quién puede:** el administrador.

1. Presiona «Editar», activa «Puede llevar fiado» y presiona «Guardar».
2. Anota la deuda.
3. Si no quieres fiarle más, desactiva «Puede llevar fiado» otra vez.

**Al final:** la deuda sale en sus movimientos.

### El cliente no sale al vender al fiado

No está registrado o no tiene fiado permitido.

**Quién puede:** el administrador.

1. Búscalo en «Clientes».
2. Si no está, [regístralo](#registrar-un-cliente). Si está, presiona «Editar», activa «Puede llevar fiado» y presiona «Guardar».

**Al final:** sale en «¿A quién le fías?», al cobrar.

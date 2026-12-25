# Vender y cobrar

La venta se hace con el lector y el teclado, sin mouse: escaneas, escribes, presionas Enter. El programa guarda la venta, imprime el ticket y descuenta el stock.

> **Antes de empezar:** abre la caja, como explica el capítulo «Abrir y cerrar la caja». Sin caja abierta puedes armar la venta, pero no cobrarla.

## Hacer una venta

**Quién puede:** el administrador y el asistente.

### Pasos

1. Abre «Venta», en la barra de arriba. El cursor ya está en «Código o nombre».
2. Escanea el producto. Se agrega una unidad. Si escaneas el mismo producto otra vez, sube la cantidad de esa línea.
3. Si no tienes lector o el código no se lee, escribe parte del nombre. Sale una lista con una fila por cada presentación, por ejemplo la unidad y la jaba; la presentación por defecto va primero. «… und» es el stock, siempre en unidades. Elige con las flechas ↑ y ↓ y presiona Enter.
4. Para vender varias de una vez, antes del código o del nombre escribe la cantidad y un asterisco. Por ejemplo, 6, asterisco y el código vende 6.
5. Repite con cada producto. Si el cliente lleva cerveza en botella retornable o en jaba, mira [Envases retornables](#envases-retornables).
6. Revisa «Total a cobrar», a la derecha.
7. Presiona F12, o Enter con «Código o nombre» vacío, y [cobra](#cobrar).

![Una venta armada: una jaba helada con sus envases, dos latas y un ron. La jaba está elegida y debajo salen sus teclas.](images/venta-armada.png)

### Qué debes ver al final

Cada producto en una línea, con su cantidad, precio y subtotal, y el total a la derecha.

### Qué no se puede deshacer

- Si usas «Cambiar usuario» o cierras el programa con productos en el carrito, te pregunta antes: «¿Descartar esta venta?». «Volver» deja el carrito como estaba, y «Descartar» lo pierde. Si solo abres otra pestaña, te espera.

## Cambiar una línea

La última línea que agregaste queda elegida: tiene un borde y, debajo, sus teclas. Para elegir otra, usa ↑ y ↓. Esc la suelta.

**Quién puede:** el administrador y el asistente.

### Teclas

- **+ y −** suben o bajan la cantidad. **F3** abre «Cantidad» para escribirla.
- **F2** pone la línea «Helada» y suma el recargo de frío. F2 otra vez la quita. Solo sale en productos que se venden helados.
- **F4** abre «Envases que trae», en productos con envase retornable.
- **Supr** quita la línea.
- **F1** muestra todas las teclas de la venta.

### Qué debes ver al final

Una línea helada dice «Helada +S/ …» con el recargo. El total cambia con cada tecla.

## Envases retornables

La cerveza en botella retornable o en jaba lleva envases. Si el cliente no los trae, paga un depósito por cada uno. Si trae los vacíos, no paga depósito por ellos.

**Quién puede:** el administrador y el asistente.

### Pasos

1. Agrega la cerveza. Debajo de su línea sale cada envase, por ejemplo «trae 0 de 12» y «12 depósitos · S/ 24.00». Así se cobra si el cliente no trae vacíos.
2. Si trae vacíos, con la línea elegida presiona F4. Sale «Envases que trae».
3. Hay una fila por cada envase: la botella y la jaba. El orden puede cambiar, así que lee el nombre de cada fila. En cada una, escribe cuántos trae. Con ↑ y ↓ pasas de una fila a otra.
4. Si trae todos, presiona «Trae todos». Si no trae ninguno, «No trae ninguno».
5. Presiona Enter, «Aceptar».

![Envases que trae: 8 de las 12 botellas, que dejan 4 depósitos, y la jaba.](images/envases-que-trae.png)

### Qué debes ver al final

Debajo de la línea, «trae 8 de 12» y «4 depósitos · S/ 8.00», o «Devuelve todo» si trajo todos. A la derecha, cada depósito cobrado sale como una línea «Depósito …».

### Qué no se puede deshacer

- No puede devolver más envases de los que lleva: «de 12» es el máximo. Si trae vacíos sin comprar nada, el programa todavía no lo registra.

## Cobrar

**Quién puede:** el administrador y el asistente.

### Pasos

1. Presiona F12. Sale «Cobrar», con el total.
2. Elige cómo paga: F5 «Efectivo», F6 «Yape», F7 «Plin», F8 «Tarjeta», F9 «Mixto» o F3 «Fiado». Empieza en «Efectivo».
3. En efectivo, escribe en «Recibido» cuánto te dio el cliente, o presiona el botón del billete, por ejemplo «S/ 100.00». «Vuelto» dice cuánto le devuelves. Si paga exacto, déjalo vacío o presiona «Exacto».
4. Con Yape, Plin o tarjeta, el cuadro dice «Cobra … con Yape.» o con el que elegiste. Confirma cuando veas el pago.
5. Si la venta es de más de S/ 5.00, sale «Venta de más de S/ 5.00: corresponde darle boleta al cliente.» Los S/ 5.00 cuentan lo vendido, sin los depósitos de los envases: una botella de S/ 4.00 que se lleva sin devolver el vacío suma S/ 6.00, y no la pide. Mira [Anotar la boleta al cobrar](#anotar-la-boleta-al-cobrar).
6. Presiona Enter, «Confirmar cobro».

![El cobro en efectivo: recibió S/ 100.00 y el vuelto es S/ 7.00.](images/cobrar.png)

### Qué debes ver al final

«Venta N° … registrada», con el vuelto y cómo pagó. Sale el ticket y, si pagó en efectivo, se abre el cajón. El carrito queda vacío, listo para el siguiente cliente.

### Qué no se puede deshacer

- Una venta registrada no se cambia. Si hubo un error, se anula y se vuelve a hacer, como explica el capítulo «Anular una venta y anotar boletas».
- Antes de confirmar, «Volver» o Esc cierra el cobro sin guardar. El carrito sigue igual.

## Pago mixto

Cuando el cliente paga una parte de una forma y otra parte de otra, por ejemplo S/ 10.00 con Yape y el resto en efectivo.

**Quién puede:** el administrador y el asistente.

### Pasos

1. En «Cobrar», presiona F9, «Mixto».
2. Escribe cada monto en su casilla: «Efectivo», «Yape», «Plin», «Tarjeta» o «Fiado». El cursor empieza en «Efectivo», y Tab pasa a la siguiente casilla. Por ejemplo, para S/ 10.00 con Yape y el resto en efectivo, presiona Tab, escribe 10.00 en «Yape», vuelve a «Efectivo» con un clic, o con Tab hasta que dé la vuelta, y escribe lo que falta.
3. «Falta asignar» dice cuánto falta. El botón «Poner lo que falta en …» lo completa en la casilla donde está el cursor: mira su nombre antes de presionarlo.
4. Cuando los montos suman el total, sale «Completo». Presiona Enter, «Confirmar cobro».

### Qué debes ver al final

«Venta N° … registrada» y «Recibió … · Mixto».

### Qué no se puede deshacer

- En «Mixto» no hay vuelto: los montos tienen que sumar justo el total. Si te pasas, sale «Te pasaste por …»: baja un monto.

## Venta al fiado

El cliente se lleva lo que compra y lo paga después. Solo se puede fiar a un cliente que el administrador registró con fiado, en «Clientes», como explica el capítulo «Registrar clientes».

**Quién puede:** el administrador y el asistente.

### Pasos

1. En «Cobrar», presiona F3, «Fiado».
2. En «¿A quién le fías?», escribe el nombre del cliente. Elige con ↑ y ↓ y presiona Enter.
3. Revisa «Debe …», lo que ya debía, y «Con esta venta deberá …».
4. Si sale «Pasa su límite de …. Puedes fiarle igual.», decide si le fías. Si no, presiona «Volver» y cobra de otra forma.
5. Si sale «Venta de más de S/ 5.00: corresponde darle boleta al cliente.», la venta al fiado también lleva su boleta: mira [Anotar la boleta al cobrar](#anotar-la-boleta-al-cobrar).
6. Presiona Enter, «Confirmar cobro».

### Qué debes ver al final

«Venta N° … registrada» y «Fiado: S/ …». El cliente debe ese monto en «Clientes». Cuando lo pague, regístralo como explica el capítulo «Cobrar el fiado».

### Qué no se puede deshacer

- Si el cliente no sale en la lista, no tiene fiado. Solo el administrador puede darle fiado.

## Anotar la boleta al cobrar

El programa no imprime boletas. Si el cliente lleva boleta, la llenas en el talonario y anotas su número en la venta. El ticket que sale de la impresora no es una boleta.

**Quién puede:** el administrador y el asistente.

### Pasos

1. Llena la boleta del talonario.
2. En «Cobrar», presiona F4, «Anotar boleta».
3. La primera vez, escribe la «Serie» y el «Número» como vienen impresos en el talonario. Las casillas vacías muestran un ejemplo en gris: escribe igual. Las siguientes veces, el programa propone la que sigue, por ejemplo «Boleta 001-000047»: revisa que el talonario tenga ese número. Si no, presiona «Cambiar número» o «Cambiar número o DNI» y copia la serie y el número del talonario.
4. Si la venta es de más de S/ 700.00, escribe el «DNI del cliente», de 8 números. Si es menor, es opcional.
5. Presiona Enter, «Confirmar cobro».

### Qué debes ver al final

La venta registrada. En «Ventas», su detalle dice «Boleta 001-000047».

### Qué no se puede deshacer

- Si sale «La boleta … ya está anotada en la venta N° …», ese número ya se usó. Revisa el talonario y corrige el número.
- Para no anotarla, presiona F4 otra vez, «Quitar boleta». Si la anotaste mal, se corrige en «Ventas» mientras la caja siga abierta.

## Problemas comunes

### Sale «Carga la licencia para cobrar.»

Esta computadora no tiene licencia, o la que tenía ya venció. Puedes armar la venta, pero no cobrarla.

**Quién puede:** el administrador y el asistente.

1. Presiona «Ver licencia», en el aviso de arriba. La venta te espera.
2. Carga la licencia, como explica el capítulo «La licencia».
3. Vuelve a «Venta» y cobra.

**Al final:** «Cobrar» vuelve a funcionar, con los mismos productos.

Si sale «Corrige la fecha de la computadora para cobrar.», el mismo capítulo dice qué hacer.

### El código no está en el catálogo

Sale «No encontramos el código …. Puede ser un producto nuevo.» Puede ser nuevo, o estar en el catálogo sin ese código. Búscalo antes de crearlo: un producto repetido no se puede borrar.

**Quién puede:** el administrador y el asistente.

1. Borra el código con Esc y escribe el nombre del producto. Si sale en la lista, agrégalo y sigue con la venta. Avísale al administrador que el código no lo encontró.
2. Si no sale, escanéalo otra vez y presiona Enter, o presiona «Darlo de alta». Sale «Alta rápida», con el código ya escrito.
3. Escribe el «Nombre», elige la «Categoría» y escribe el «Precio». Marca «Permite frío» si se vende helado. Ninguna categoría viene elegida, y sin una no se guarda: sale «Elige una categoría.». Si ninguna le va, elige la más parecida: el administrador la corrige al revisar el producto.
4. Presiona «Guardar».

**Al final:** sale «Producto agregado.» y el producto está en la venta. El administrador completa después sus presentaciones y su stock en «Catálogo».

### Sale «Sin stock · se vende igual» o «Quedan …»

El programa tiene anotadas menos unidades de las que vendes. La venta no se frena.

**Quién puede:** el administrador y el asistente.

1. Vende igual.
2. Avísale al administrador. Si sale «Stock − … · revisa el inventario», el stock anotado ya es negativo y hay que contarlo.

**Al final:** la venta se registra como siempre.

### Sale «Ya no se vende · quítalo»

El administrador desactivó ese producto mientras armabas la venta.

**Quién puede:** el administrador y el asistente.

1. Elige la línea con ↑ y ↓ y presiona Supr.
2. Cobra el resto.

**Al final:** «Cobrar» vuelve a funcionar.

### Sale «El precio de … acaba de cambiar»

El administrador cambió el precio mientras cobrabas. Revisa el total, avísale al cliente si cambió y vuelve a cobrar.

### Sale «El código … está en más de un producto»

Dos productos tienen el mismo código. Busca el producto por su nombre y avísale al administrador para que lo corrija.

### El ticket no salió

La venta ya está registrada aunque el ticket no salga. En la barra de arriba sale «1 ticket sin imprimir · Reintentar».

**Quién puede:** el administrador y el asistente. Solo el administrador elige la impresora: hace clic en su nombre, arriba a la derecha, y abre «Impresora».

1. Revisa el papel y el cable de la impresora.
2. Presiona «Reintentar», en la barra de arriba.
3. Si sigue sin salir, haz clic en «… tickets sin imprimir». Sale la lista, con la razón de cada uno. Presiona «Reintentar todos».
4. Si un ticket ya no hace falta, presiona «Descartar» en su fila.

**Al final:** el aviso desaparece de la barra. Si un ticket se imprime después, el cajón no se vuelve a abrir.

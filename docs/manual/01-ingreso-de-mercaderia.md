# Ingreso de mercadería

Cuando llega mercadería, regístrala en «Compras». El programa suma lo que llegó al stock y calcula cuánto te cuesta cada unidad.

> **Antes de empezar:** ten a la mano el documento del proveedor y una unidad de cada producto que llegó.

## Registrar una compra

**Quién puede:** el administrador. El asistente, con [el PIN del administrador](#si-eres-el-asistente-pedir-el-pin).

### Pasos

1. Abre «Compras», en la barra de arriba. Verás «Nueva compra».
2. En «Documento», elige «Factura», «Boleta» o «Guía de remisión», y escribe su «Número». Si no te dieron ninguno, deja «Sin documento».
3. En «Proveedor», elige quién te vendió. Si no está en la lista, mira [Elegir o registrar el proveedor](#elegir-o-registrar-el-proveedor).
4. Escanea una unidad del primer producto. Si no tienes lector, escribe el código y presiona Enter. También puedes escribir el nombre y hacer clic en el producto de la lista.
5. En «Empaque», elige cómo llegó. Por ejemplo, «Six-pack (6 u.)» trae 6 unidades.
6. En «Empaques», escribe cuántos llegaron. Cuenta empaques, no unidades: si llegaron 4 six-packs, escribe 4. Presiona Enter.
7. En «Costo por empaque», escribe cuánto pagaste por cada uno, por ejemplo 21.00. Si fue gratis, escribe 0.00. Presiona Enter para seguir con el siguiente producto.
8. Repite los pasos 4 a 7 con cada producto. Si agregaste uno por error, presiona «Quitar» en su línea.
9. Si llegó algo que trae envases retornables, como cerveza en jaba, debajo de los productos sale «Envases entregados al proveedor», con una fila por cada envase. «Llegaron» dice cuántos trae lo que llegó, y «Entregados» ya tiene ese mismo número.
10. Si le entregaste al proveedor otra cantidad de vacíos, escribe cuántos en «Entregados» y presiona Enter para pasar al siguiente. Si no le entregaste ninguno, presiona «No entregué ninguno». Para volver a todos, presiona «Entregué todos». No puedes entregar más de los que llegaron.
11. Compara el «Total» con el documento del proveedor. Si no coinciden, revisa los empaques y los costos. Los envases no cambian el total.
12. Presiona «Registrar compra».

![La compra lista para registrar: documento, proveedor, dos productos, los envases entregados y el total.](images/compra-completa.png)

> **Si sale «Hay … en la tienda. Quedará en …»** debajo de un envase, el programa tenía anotados menos vacíos de los que entregas. Revisa el número: si está bien, registra igual. El aviso no te impide registrar la compra.

### Qué debes ver al final

«Compra registrada» y el total de la compra. Debajo sale el [resumen](#revisar-el-resumen).

### Qué no se puede deshacer

- Una compra registrada no se puede cambiar ni borrar.
- Si te equivocaste en la cantidad, el administrador corrige el stock en «Catálogo»: elige el producto, presiona «Contar» y escribe todo lo que hay en la tienda, en empaques y unidades sueltas o solo en unidades, según los campos que salgan. El costo no se corrige ahí.
- Si presionas «Descartar compra» y confirmas con «Descartar», la compra se pierde.
- Si usas «Cambiar usuario» o cierras el programa con una compra a medias, te pregunta antes: «¿Descartar esta compra?». «Volver» la deja como estaba, y «Descartar» la pierde. Si solo abres otra pestaña, te espera.

> **El dinero va aparte:** registrar una compra no saca dinero de la caja. Si pagaste con dinero del cajón, anótalo en «Caja» con «Retiro».

## Elegir o registrar el proveedor

**Quién puede:** los dos pueden elegir un proveedor de la lista. Solo el administrador puede registrar uno nuevo o corregirlo.

### Elegir uno de la lista

1. En la compra, abre la lista «Proveedor».
2. Elige a quien te vendió. Si no sabes quién es, deja «Sin proveedor»: igual puedes registrar la compra.

### Registrar uno nuevo

1. En la compra, presiona «Nuevo proveedor», al lado de la lista.
2. Escribe el «Nombre». Es lo único obligatorio.
3. Si los tienes, escribe el «RUC (opcional)», el «Teléfono (opcional)» y una «Nota (opcional)».
4. Presiona «Guardar».

### Corregir uno que ya existe

1. En la compra, presiona «Proveedores», arriba a la derecha.
2. Busca al proveedor y presiona «Editar» en su fila.
3. Corrige el dato y presiona «Guardar».
4. Vuelve a la compra con la flecha de arriba a la izquierda. La compra sigue como la dejaste.

### Qué debes ver al final

El mensaje «Proveedor … guardado.», con su nombre. Si lo registraste desde la compra, ya queda elegido.

### Qué no se puede deshacer

- Un proveedor no se puede borrar, pero sí corregir con «Editar».
- A una compra ya registrada no se le puede poner ni cambiar el proveedor.

## Si eres el asistente: pedir el PIN

**Quién puede:** el asistente, con el administrador al lado. El PIN lo escribe el administrador; nunca lo pidas para escribirlo tú.

### Pasos

1. Abre «Compras». Verás un cuadro que pide el PIN del administrador, con su nombre.
2. El administrador escribe su PIN.
3. Presionen «Autorizar».
4. Sigue los pasos de [Registrar una compra](#registrar-una-compra).

![El cuadro donde el administrador escribe su PIN. Lleva el nombre del administrador de tu tienda.](images/pin-del-administrador.png)

### Qué debes ver al final

La compra vacía, con «Autorizada por» y el nombre del administrador junto a «Nueva compra».

### Qué debes saber

- El PIN vale para una sola compra. Al terminarla o descartarla, hay que pedirlo otra vez.
- Si sale «PIN incorrecto. Vuelve a intentar.», el administrador lo escribe de nuevo.
- Después de varios errores seguidos, el programa pide esperar y dice cuánto. Pasado ese tiempo, prueben otra vez.

## Revisar el resumen

**Quién puede:** quien registró la compra, apenas la registra.

### Pasos

1. Revisa el total, al lado de «Compra registrada».
2. Revisa cada producto. «72 → 96 unidades» quiere decir que había 72 y ahora hay 96.
3. Mira el costo por unidad: el primer monto es el de antes y el segundo es el de ahora. Casi siempre, el de ahora es un promedio entre lo que había y lo que llegó. Si antes decía S/ 0.00, el programa no tenía un costo anotado y toma el de esta compra.
4. Si sale «Se venden bajo el costo:», anota esos productos y mira [El precio está por debajo del costo](#el-precio-está-por-debajo-del-costo).
5. Si entregaste envases, debajo de los productos sale «Envases entregados». «Botella 650ml retornable: 80 → 20 vacíos» quiere decir que había 80 vacíos en la tienda y, después de entregar 60, quedan 20.
6. Presiona «Nueva compra» para terminar.

![El resumen: el total, el proveedor, cada producto y lo que se vende bajo el costo.](images/resumen-de-la-compra.png)

### Qué debes ver al final

Una compra vacía. Si eres el asistente, verás otra vez el cuadro que pide el PIN.

### Qué no se puede deshacer

Al presionar «Nueva compra», el resumen se cierra y no se puede volver a abrir. Revísalo antes.

## Problemas comunes

> **Si eres el asistente** y falta un producto o un empaque, solo el administrador puede agregarlo. No uses «Cambiar usuario» a media compra: para cambiar hay que descartarla. Registra lo demás y deja ese producto aparte. Después, el administrador entra con su usuario, agrega lo que falta y registra ese producto en otra compra. Para cambiar de usuario, haz clic en tu nombre, arriba a la derecha.

### El código no está en el catálogo

Sale «El código … no está en el catálogo. Dalo de alta en Catálogo y vuelve a escanearlo.» Puede ser nuevo, o estar en el catálogo sin ese código. Búscalo antes de crearlo: un producto repetido no se puede borrar.

**Quién puede:** los dos lo buscan. Solo el administrador lo reactiva, lo crea o le pone el código.

1. En la misma compra, borra el código y escribe el nombre del producto.
2. Si sale en la lista, haz clic en él y sigue con la compra. Después, el administrador le pone el «Código de barras», con los pasos de [El empaque no está en la lista](#el-empaque-no-está-en-la-lista).
3. Si no sale, abre «Catálogo», presiona «Todas» y busca ahí una palabra de su nombre. Si dice «Inactivo», elígelo, presiona «Reactivar» y vuelve al paso 1.
4. Si tampoco sale ahí, es nuevo: borra la búsqueda y presiona «Nuevo producto».
5. Llena «Código escaneado», «Nombre», «Categoría» y «Precio», y presiona «Guardar».
6. Si llegó en caja o paquete, agrega ese empaque como se explica en [El empaque no está en la lista](#el-empaque-no-está-en-la-lista).
7. Vuelve a «Compras» y escanea el producto otra vez.

**Al final:** el producto aparece como una línea más de la compra.

### Elegiste un empaque equivocado

Se nota porque «Unidades» no es lo que llegó, o porque sale «… Se vende bajo el costo.» Solo se puede arreglar antes de registrar la compra.

**Quién puede:** quien está escribiendo la compra.

1. En la línea del producto, abre «Empaque» y elige el correcto. Lo que ya escribiste no se borra.
2. Revisa «Unidades», «Costo por unidad» y «Subtotal».

**Al final:** «Unidades» dice cuántas unidades llegaron.

### El empaque no está en la lista

Pasa cuando el empaque no existe en el catálogo, o cuando está marcado solo para vender. Si el producto no tiene ninguno para comprar, sale «… no tiene un empaque de compra. Agrégalo en Catálogo.»

**Quién puede:** solo el administrador. Si eres el asistente, mira el recuadro de [Problemas comunes](#problemas-comunes). En «Catálogo», los empaques se llaman «Presentaciones».

1. Sin cerrar la compra, abre «Catálogo», elige el producto y presiona «Editar».
2. Si el empaque ya está en «Presentaciones», haz clic en él. Si no está, presiona «Agregar presentación» y escribe su «Nombre» y, en «Factor (unidades base)», cuántas unidades trae.
3. En «Tipo», elige «Compra y venta». Si nunca lo vendes entero, elige «Solo compra».
4. Si es nuevo y también lo vendes así, escribe su «Precio».
5. Presiona «Guardar presentación» y después «Guardar», arriba a la derecha.
6. Vuelve a «Compras».

**Al final:** el empaque ya sale en la lista «Empaque» de ese producto.

![Un empaque en «Catálogo», con «Compra y venta» elegido en «Tipo».](images/editar-presentacion.png)

### El precio está por debajo del costo

Sale un aviso como «Six-pack: precio S/ 20.00, costo S/ 21.00. Se vende bajo el costo.» Quiere decir que pierdes dinero con cada venta. El aviso no te impide registrar la compra.

**Quién puede:** los dos pueden revisar la compra. Solo el administrador puede cambiar precios.

1. Revisa el empaque y el costo. Si uno está mal, el aviso también puede salir.
2. Si están bien, registra la compra. Si eres el asistente, avisa al administrador.
3. El administrador abre «Catálogo», elige el producto y presiona «Editar».
4. Hace clic en la presentación del aviso y escribe el nuevo «Precio».
5. Presiona «Guardar presentación» y después «Guardar».

**Al final:** sale «Producto guardado.» y la presentación muestra el precio nuevo.

### Qué no se puede deshacer

Un producto creado no se puede borrar. Si tiene un error, el administrador lo corrige con «Editar». Si ya no lo vendes, usa «Desactivar».

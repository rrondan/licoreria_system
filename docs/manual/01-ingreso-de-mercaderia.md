# Ingreso de mercadería

Cuando llega mercadería, regístrala en «Compras». El programa suma lo que llegó al stock y calcula cuánto te cuesta cada unidad.

La administradora registra compras directamente. La asistente también puede, pero cada compra necesita el PIN de la administradora.

> **Antes de empezar:** ten a la mano el documento del proveedor y una unidad de cada producto que llegó.

## Registrar una compra

**Quién puede:** la administradora. La asistente, con [el PIN de la administradora](#si-eres-la-asistente-pedir-el-pin).

### Pasos

1. Abre «Compras», en la barra de arriba. Verás «Nueva compra».
2. En «Documento», elige «Factura», «Boleta» o «Guía de remisión», y escribe su «Número». Si no te dieron ninguno, deja «Sin documento».
3. En «Proveedor», elige quién te vendió. Si no está en la lista, mira [Elegir o registrar el proveedor](#elegir-o-registrar-el-proveedor).
4. Escanea una unidad del primer producto. Si no tienes lector, escribe el código y presiona Enter. También puedes escribir el nombre y hacer clic en el producto de la lista.
5. En «Empaque», elige cómo llegó. Por ejemplo, «Six-pack (6 u.)» trae 6 unidades.
6. En «Empaques», escribe cuántos llegaron. Cuenta empaques, no unidades: si llegaron 4 six-packs, escribe 4. Presiona Enter.
7. En «Costo por empaque», escribe cuánto pagaste por cada uno, por ejemplo 21.00. Si fue gratis, escribe 0.00. Presiona Enter para seguir con el siguiente producto.
8. Repite los pasos 4 a 7 con cada producto. Si agregaste uno por error, presiona «Quitar» en su línea.
9. Compara el «Total» con el documento del proveedor. Si no coinciden, revisa los empaques y los costos.
10. Presiona «Registrar compra».

![La compra lista para registrar: documento, proveedor, dos productos y el total.](images/compra-completa.png)

### Qué debes ver al final

«Compra registrada» y el total de la compra. Debajo sale el [resumen](#revisar-el-resumen).

### Qué no se puede deshacer

- Una compra registrada no se puede cambiar ni borrar. Por eso, compara el total antes de registrarla.
- Si te equivocaste en la cantidad, la administradora puede corregir el stock en «Catálogo» con «Contar». El costo no se corrige ahí.
- Si presionas «Descartar compra» y confirmas con «Descartar», la compra se pierde.
- Si usas «Cambiar usuario» o cierras el programa con una compra a medias, se pierde sin aviso. Si solo abres otra pestaña, la compra te espera.

> **El dinero va aparte:** registrar una compra no saca dinero de la caja. Si pagaste con dinero del cajón, anótalo en «Caja» con «Retiro».

## Elegir o registrar el proveedor

**Quién puede:** las dos pueden elegir un proveedor de la lista. Solo la administradora puede registrar uno nuevo o corregirlo.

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

## Si eres la asistente: pedir el PIN

**Quién puede:** la asistente, con la administradora al lado. El PIN lo escribe la administradora; nunca lo pidas para escribirlo tú.

### Pasos

1. Abre «Compras». Verás un cuadro que pide el PIN de la administradora, con su nombre.
2. La administradora escribe su PIN.
3. Presionen «Autorizar».
4. Sigue los pasos de [Registrar una compra](#registrar-una-compra).

![El cuadro donde la administradora escribe su PIN. Lleva el nombre de la administradora de tu tienda.](images/pin-de-la-administradora.png)

### Qué debes ver al final

La compra vacía, con «Autorizada por» y el nombre de la administradora junto a «Nueva compra».

### Qué debes saber

- El PIN vale para una sola compra. Al terminarla o descartarla, hay que pedirlo otra vez.
- Si sale «PIN incorrecto. Vuelve a intentar.», la administradora lo escribe de nuevo.
- Después de varios errores seguidos, el programa pide esperar y dice cuánto. Pasado ese tiempo, prueben otra vez.

### Qué no se puede deshacer

Lo mismo que en cualquier compra: una vez registrada, no se puede cambiar ni borrar.

## Revisar el resumen

**Quién puede:** quien registró la compra, apenas la registra.

### Pasos

1. Revisa el total, al lado de «Compra registrada».
2. Revisa cada producto. «72 → 96 unidades» quiere decir que había 72 y ahora hay 96.
3. Mira el costo por unidad: el primer monto es el de antes y el segundo es el de ahora. Casi siempre, el de ahora es un promedio entre lo que había y lo que llegó. Si antes decía S/ 0.00, el programa no tenía un costo anotado y toma el de esta compra.
4. Si sale «Se venden bajo el costo:», anota esos productos y mira [El precio está por debajo del costo](#el-precio-está-por-debajo-del-costo).
5. Presiona «Nueva compra» para terminar.

![El resumen: el total, el proveedor, cada producto y lo que se vende bajo el costo.](images/resumen-de-la-compra.png)

### Qué debes ver al final

Una compra vacía. Si eres la asistente, verás otra vez el cuadro que pide el PIN.

### Qué no se puede deshacer

Al presionar «Nueva compra», el resumen se cierra y no se puede volver a abrir. Revísalo antes.

## Problemas comunes

### El código no está en el catálogo

Sale «El código … no está en el catálogo. Dalo de alta en Catálogo y vuelve a escanearlo.» El producto es nuevo y hay que crearlo.

**Quién puede:** solo la administradora.

1. Sin cerrar la compra, abre «Catálogo» y presiona «Nuevo producto».
2. Llena «Código escaneado», «Nombre», «Categoría» y «Precio», y presiona «Guardar».
3. Si llegó en caja o paquete, agrega ese empaque como se explica en [El empaque no está en la lista](#el-empaque-no-está-en-la-lista).
4. Vuelve a «Compras» y escanea el producto otra vez.

**Al final:** el producto aparece como una línea más de la compra.

> **Si eres la asistente:** no uses «Cambiar usuario» a media compra, porque la pierdes. Registra lo demás y deja ese producto aparte. Después, la administradora lo crea y lo registra en otra compra.

### Elegiste un empaque equivocado

Se nota porque «Unidades» no es lo que llegó, o porque sale un aviso de costo muy alto. Solo se puede arreglar antes de registrar la compra.

**Quién puede:** quien está escribiendo la compra.

1. En la línea del producto, abre «Empaque» y elige el correcto. Lo que ya escribiste no se borra.
2. Revisa «Unidades», «Costo por unidad» y «Subtotal».

**Al final:** «Unidades» dice cuántas unidades llegaron.

### El empaque no está en la lista

Pasa cuando el empaque no existe en el catálogo, o cuando está marcado solo para vender. Si el producto no tiene ninguno para comprar, sale «… no tiene un empaque de compra. Agrégalo en Catálogo.»

**Quién puede:** solo la administradora. En «Catálogo», los empaques se llaman «Presentaciones».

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

**Quién puede:** las dos pueden revisar la compra. Solo la administradora puede cambiar precios.

1. Revisa el empaque y el costo. Si uno está mal, el aviso también puede salir.
2. Si están bien, registra la compra.
3. Si eres la asistente, avisa a la administradora.
4. La administradora abre «Catálogo», elige el producto y presiona «Editar».
5. Hace clic en la presentación del aviso, escribe el nuevo «Precio» y presiona «Guardar presentación».
6. Presiona «Guardar», arriba a la derecha.

**Al final:** sale «Producto guardado.» y la presentación muestra el precio nuevo.

### Qué no se puede deshacer

Un producto creado no se puede borrar. Si tiene un error, la administradora lo corrige con «Editar». Si ya no lo vendes, usa «Desactivar».

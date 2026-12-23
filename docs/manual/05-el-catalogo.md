# El catálogo

El catálogo es la lista de todo lo que vendes: cada producto con su precio, sus presentaciones y su stock. Los dos usuarios lo pueden consultar. Solo el administrador lo cambia.

> **El stock se cuenta siempre en unidades.** Una jaba o un six-pack es una forma de vender o comprar esas unidades: una jaba de 12 que entra suma 12 al stock.

## Buscar un producto

**Quién puede:** el administrador y el asistente.

### Pasos

1. Abre «Catálogo», en la barra de arriba.
2. Escribe parte del nombre en «Buscar por nombre o escanear código». La lista se acorta mientras escribes.
3. Si tienes el producto en la mano, escanea su código. El programa lo elige y dice «Producto encontrado por código.». Si escribes el código a mano, presiona Enter.
4. Para ver solo una parte, presiona uno de los botones de debajo: una categoría, «Por reponer», «Por revisar» o «Inactivos». «Todas» vuelve a la lista entera. El número de cada botón dice cuántos productos tiene.
5. Haz clic en el producto. A la derecha sale su detalle: el «Stock», el «Stock mínimo» y cada presentación con su precio y su código.

![El catálogo, con la cerveza Pilsen de 650 ml elegida: su stock, su stock mínimo y sus dos presentaciones.](images/catalogo.png)

### Qué dice cada marca

- **«Sin stock»**: no queda ninguna unidad.
- **«Bajo el mínimo»**: el stock llegó a su stock mínimo o está debajo. Hay que pedir más.
- **«Stock negativo»**: se vendió o salió más de lo que el programa tenía anotado. Casi siempre es mercadería que entró sin registrarse: cuenta el producto, como explica el capítulo «Contar el stock».
- **«Inactivo»**: ya no se vende. No sale en la venta ni en la compra.
- **«Por revisar»**: lo agregó el asistente en una venta y el administrador todavía no lo revisó.
- **«Envase»**: es una botella o una jaba vacía, que se cobra como depósito.
- **«Permite frío»**: se vende también helado. «Helada +S/ 1.00» es lo que se suma por venderlo helado.

«Por reponer» lista los productos activos con «Sin stock», «Bajo el mínimo» o «Stock negativo».

### Qué debes ver al final

El producto elegido en la lista, con su detalle a la derecha. El asistente solo ve: no tiene botones para cambiar nada.

### Qué hacer después

Si el stock no es el que hay en la tienda, el administrador lo corrige con «Contar», como explica el capítulo «Contar el stock».

## Agregar un producto nuevo

**Quién puede:** el administrador. El asistente puede agregar uno solo en medio de una venta, como explica el capítulo «Vender y cobrar», y el administrador lo [revisa después](#revisar-los-productos-por-revisar).

### Pasos

1. Busca el producto antes, con su nombre y con su código. Presiona «Todas» primero: con otro botón elegido, la búsqueda por nombre solo mira esa parte. Un producto repetido no se puede borrar. Si sale con «Inactivo», no lo crees: elígelo y presiona «Reactivar».
2. Mira si su categoría está entre los botones de debajo del buscador. Si no está, o todavía no hay ninguna, [créala](#crear-o-renombrar-una-categoría) ahora: si sales de «Alta rápida» para crearla, pierdes lo que escribiste.
3. Presiona «Nuevo producto». Sale «Alta rápida».
4. En «Código escaneado», escanea el código del producto. Si no tiene, déjalo vacío.
5. Escribe el «Nombre», con la marca y el tamaño, por ejemplo «Gaseosa Inca Kola 1L».
6. En «Categoría», haz clic en la suya. Ninguna viene elegida, y sin una no se guarda: sale «Elige una categoría.».
7. Escribe el «Precio» de una unidad.
8. Si también se vende helado, activa «Permite frío».
9. Presiona «Guardar».

### Qué debes ver al final

«Producto agregado.», y el producto elegido en la lista, con «Sin stock» y una sola presentación, «Unidad».

### Qué hacer después

- Para ponerle el stock, cuéntalo con «Contar», como explica el capítulo «Contar el stock», o regístralo en una compra.
- Si se vende o se compra en jaba, en caja o en paquete, [agrégale esa presentación](#agregar-o-cambiar-una-presentación).
- Si se vende helado, ponle el recargo en su presentación.

### Qué no se puede deshacer

- Un producto creado no se puede borrar. Si tiene un error, corrígelo con [Editar](#cambiar-un-producto). Si ya no lo vendes, [desactívalo](#desactivar-o-reactivar-un-producto).

> **Si escaneas en el buscador un código que no está**, sale «Ningún producto tiene el código …» con el botón «Nuevo producto», que abre «Alta rápida» con el código ya escrito.

> **Si sales de «Alta rápida» con algo escrito** —con la flecha de atrás, con «Cancelar», con «Cambiar usuario», con otra opción del menú de tu nombre, si presionas otra vez «Catálogo» arriba o si cierras el programa—, sale «¿Salir sin guardar? Se pierde este producto.». «Volver» te deja seguir, y «Salir sin guardar» lo descarta. Si no escribiste nada, sales sin preguntas.

## Cambiar un producto

Aquí se cambia el nombre, la categoría, el stock mínimo y las presentaciones con sus precios.

**Quién puede:** el administrador.

### Pasos

1. Elige el producto y presiona «Editar». Sale «Editar producto».
2. Cambia el «Nombre» o la «Categoría» si hace falta.
3. En «Stock mínimo (en unidades)», escribe con cuántas unidades quieres que salga «Bajo el mínimo». Con 0, nunca sale «Bajo el mínimo».
4. «Es un envase» va activado solo en botellas o jabas vacías que se cobran como depósito, nunca en la bebida que viene en ellas.
5. Para cambiar un precio o un código, haz clic en la fila de su presentación, como explica [Agregar o cambiar una presentación](#agregar-o-cambiar-una-presentación).
6. Presiona «Guardar», arriba a la derecha.

![Editar producto: el nombre, la categoría, el stock mínimo, las presentaciones con sus precios y los envases que incluye cada una.](images/editar-producto.png)

### Qué debes ver al final

«Producto guardado.», y el detalle del producto con lo que cambiaste.

### Qué no se puede deshacer

- **Nada de lo que cambias en «Editar producto» queda guardado hasta que presionas «Guardar»**: tampoco lo que guardaste con «Guardar presentación», ni activar o desactivar una presentación. Si sales antes, sale «¿Salir sin guardar? Se pierden los cambios de este producto.». «Volver» te deja seguir donde estabas, y «Salir sin guardar» deja el producto como estaba.
- Te lo pregunta con la flecha de atrás, si presionas otra vez «Catálogo» arriba, con «Cambiar usuario» y las otras opciones del menú de tu nombre, con el aviso del respaldo, y si cierras el programa, también con una presentación a medio escribir. Si solo abres otra pestaña, el producto te espera como lo dejaste.
- Un precio nuevo vale para las ventas de ahora en adelante. Las ventas pasadas guardan el precio que tenían.

## Agregar o cambiar una presentación

Una presentación es una forma de vender o comprar el producto: «Unidad», «Six-pack», «Jaba x12». Cada una tiene su precio y puede tener su código.

**Quién puede:** el administrador.

### Pasos

1. Elige el producto y presiona «Editar».
2. Para una nueva, presiona «Agregar presentación». Para cambiar una, haz clic en su fila de «Presentaciones».
3. Escribe el «Nombre», por ejemplo «Six-pack».
4. En «Factor (unidades base)», escribe cuántas unidades trae: 6 en un six-pack, 12 en una jaba. El de «Unidad» siempre es 1 y no se cambia.
5. Si el empaque tiene su propio código, escanéalo en «Código de barras».
6. En «Tipo», elige «Solo venta», «Solo compra» o «Compra y venta». Una presentación que solo llega del proveedor y nunca se vende entera es «Solo compra».
7. Si se vende, escribe su «Precio». Si se vende helada, escribe el «Recargo por frío».
8. «Presentación por defecto» es la que se vende cuando eliges el producto por su nombre. Hay una sola, casi siempre «Unidad»: no la cambies sin motivo.
9. Presiona «Guardar presentación», y después «Guardar», arriba a la derecha.

### Qué debes ver al final

«Producto guardado.», y la presentación en el detalle del producto, con su precio.

### Qué no se puede deshacer

- Una presentación no se borra. Si ya no la usas, desactiva «Presentación activa» y presiona «Guardar presentación», y después «Guardar»: deja de ofrecerse y su historial se conserva.
- Si desactivas la presentación por defecto, en ese momento la tabla pasa el punto de la columna «Por defecto» a otra: la activa de menos unidades. Si prefieres otra, abre su fila y marca «Presentación por defecto» antes de «Guardar». Volver a activar una presentación no la hace otra vez la de por defecto.
- «Unidad», la presentación base, siempre está activa.

## Los envases de una presentación

En la cerveza retornable, cada presentación lleva sus envases: la botella suelta lleva 1 botella, y la jaba lleva 12 botellas y 1 jaba. Así la venta cobra el depósito de los envases que el cliente no trae.

**Quién puede:** el administrador.

### Pasos

1. Elige la cerveza y presiona «Editar». Abajo sale «Envases que incluye», con una fila por presentación.
2. En la fila de la presentación, presiona «Agregar envase». Se abre la presentación.
3. Debajo de «Envases que incluye», presiona «Agregar envase». En «Envase», elige la botella o la jaba, y en «Cantidad», cuántos lleva.
4. Para quitar uno, presiona el círculo con la raya, al lado de su cantidad.
5. Presiona «Guardar presentación», y después «Guardar».

### Qué debes ver al final

En «Envases que incluye», cada envase con su cantidad, por ejemplo «Botella 650ml retornable × 12».

### Qué no se puede deshacer

- En «Envase» solo salen los productos que tienen activado «Es un envase». Si la botella no sale, créala como un producto más, con «Es un envase» activado y su depósito como precio.

## Revisar los productos por revisar

Cuando el asistente agrega un producto en medio de una venta, el producto queda marcado «Por revisar». El administrador revisa que el nombre, la categoría y el precio estén bien. Para entrar como administrador, haz clic en tu nombre, arriba a la derecha, y presiona «Cambiar usuario».

**Quién puede:** el administrador.

### Pasos

1. En «Catálogo», presiona «Por revisar». Si dice «Por revisar · 0», no hay ninguno.
2. Elige el producto y presiona «Editar».
3. Corrige lo que esté mal y completa lo que falte: la categoría, el stock mínimo, las presentaciones. Mira sobre todo la «Categoría»: el asistente no puede crear categorías, así que el producto puede venir en una que solo se le parece. Si falta la suya, [créala](#crear-o-renombrar-una-categoría) antes.
4. Presiona «Guardar». Aunque no cambies nada, guardar le quita la marca.

### Qué debes ver al final

«Producto guardado.», y el producto ya no está en «Por revisar».

## Desactivar o reactivar un producto

Desactiva lo que ya no vendes. No se borra: deja de salir en la venta y en la compra, y su historial se conserva.

**Quién puede:** el administrador.

### Pasos

1. Elige el producto y presiona «Desactivar». Se desactiva al instante, sin preguntar.
2. Para volver a venderlo, presiona «Inactivos», elige el producto y presiona «Reactivar».

### Qué debes ver al final

Al desactivar, el producto dice «Inactivo» y solo le quedan los botones «Editar» y «Reactivar». Al reactivar, vuelve a tener «Contar», «Registrar salida» y «Desactivar».

### Qué no se puede deshacer

- Un producto inactivo no se cuenta ni tiene salidas. Reactívalo primero.

## Crear o renombrar una categoría

Las categorías agrupan los productos: Cerveza, Gaseosa, Agua.

**Quién puede:** el administrador.

### Pasos

1. En «Catálogo», presiona «Categorías».
2. Para una nueva, escribe su nombre en «Nueva categoría» y presiona «Guardar».
3. Para cambiar un nombre, presiona «Renombrar» en su fila, escribe el nuevo y presiona «Guardar».
4. Para cambiar el orden, arrastra la categoría de los puntos de su izquierda. Ese es el orden de los botones del catálogo y de «Alta rápida».
5. Vuelve al catálogo con la flecha de arriba a la izquierda.

### Qué debes ver al final

«Categoría guardada.», y la categoría en la lista, con cuántos productos tiene.

### Qué no se puede deshacer

- Una categoría no se puede borrar. Si sobra, renómbrala para usarla en otra cosa.

## Cargar muchos productos seguidos

«Carga masiva» sirve para el primer día o cuando llegan muchos productos nuevos: agregas uno tras otro sin volver al catálogo.

**Quién puede:** el administrador.

### Pasos

1. En «Catálogo», presiona «Carga masiva». Sale «Producto 1».
2. Llena el producto como en [Agregar un producto nuevo](#agregar-un-producto-nuevo), y presiona «Guardar y seguir».
3. Sale el siguiente. La categoría y «Permite frío» vienen del anterior, con la marca «Heredado»: revísalos.
4. A la derecha, en «Agregados en esta sesión», sale cada producto guardado, el último arriba. Si el último está mal, presiona «Deshacer último»: el producto se desactiva y pasa a «Inactivos». Si vuelves a escanear su código, el programa lo reactiva tal como estaba, sin lo que escribiste: corrígelo después con [Editar](#cambiar-un-producto).
5. Cuando termines, presiona «Salir». Si dejaste un producto a medias, te pregunta antes de perderlo: «¿Salir de la carga masiva?». Lo mismo pasa con la flecha de atrás, con «Cambiar usuario», con el menú de tu nombre, si presionas otra vez «Catálogo» arriba y si cierras el programa. Los productos que ya guardaste se quedan.

### Qué debes ver al final

Arriba dice cuántos productos agregaste, y en «Catálogo» están todos, con «Sin stock».

### Qué hacer después

Ponles el stock con «Contar», como explica el capítulo «Contar el stock».

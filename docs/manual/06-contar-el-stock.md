# Contar el stock

Contar es poner en el programa las unidades que hay de verdad en la tienda. Se usa el primer día, para poner el stock de cada producto, y después cada vez que el stock del programa no coincide con lo que ves.

> **Cuenta todo lo que hay del producto:** en el mostrador, en la refrigeradora y en el almacén. El stock se guarda en unidades: una jaba llena de 12 botellas son 12 unidades. Si el producto tiene campos para sus empaques, escribe cuántos hay y el programa hace la cuenta.

## Contar un producto

**Quién puede:** el administrador.

### Pasos

1. Abre «Catálogo» y elige el producto: escanea su código o busca su nombre.
2. Cuenta lo que hay en toda la tienda. Si hay empaques completos, como cajas o six-packs, cuéntalos aparte de las unidades sueltas.
3. Presiona «Contar». Sale «Contar stock», con el producto y su «Stock actual». Si sale solo «Unidades contadas», escribe ahí el total de unidades y sigue con el paso 6.
4. Si sale un campo por cada empaque, como «Six-pack (6 u.)», escribe cuántos empaques completos hay de cada uno, y en «Unidades sueltas», las que están fuera de un empaque completo. Si de algo no hay, puedes dejar su campo vacío. Enter pasa al campo siguiente, y en «Unidades sueltas» guarda.
5. Revisa el «Total». 14 six-packs y 3 latas sueltas son «Total: 87 unidades».
6. Mira la «Diferencia». «Diferencia: +22» quiere decir que hay 22 unidades más de las que el programa tenía. «Diferencia: -5», que faltan 5. «Sin diferencia», que coincide.
7. Presiona «Guardar».

![Contar stock: había 8 gaseosas anotadas, se contaron 30 y la diferencia es +22.](images/contar-stock.png)

![Contar stock por empaques: 14 six-packs y 3 latas sueltas son 87 unidades.](images/contar-en-empaques.png)

### Qué debes ver al final

«Stock de …: … unidades.», con el número que contaste, en el detalle del producto y en la lista. Si no había diferencia, sale «Sin diferencia: … sigue con … unidades.» y no se anota nada.

### Qué no se puede deshacer

- Un conteo guardado no se borra. Si contaste mal, cuenta otra vez y guarda el número correcto.
- Contar no cambia el costo del producto.

## Poner el stock del primer día

Cuando empiezas a usar el programa, o cuando agregas un producto nuevo, su stock está en 0. El primer conteo de cada producto es su stock inicial.

**Quién puede:** el administrador.

### Pasos

1. En «Catálogo», presiona «Por reponer». Ahí están los productos «Sin stock».
2. Cuenta uno, como en [Contar un producto](#contar-un-producto).
3. Al guardar, el producto sale de «Por reponer», si su stock pasa su stock mínimo.
4. Sigue con el siguiente, hasta que no quede ninguno que tengas en la tienda.

### Qué debes ver al final

En «Por reponer», solo los productos que de verdad faltan.

## Problemas comunes

### Un producto dice «Stock negativo»

Se vendió o salió más de lo que el programa tenía anotado. Casi siempre es mercadería que llegó y no se registró como compra.

**Quién puede:** el administrador.

1. Si sabes qué compra faltó, regístrala en «Compras», como explica el capítulo «Ingreso de mercadería». La compra suma el stock y guarda el costo.
2. Si no, cuenta el producto, como en [Contar un producto](#contar-un-producto).

**Al final:** el stock ya no es negativo y la marca desaparece.

### Se registró una compra con una cantidad equivocada

Una compra no se corrige. Cuenta el producto: escribe lo que hay de verdad en la tienda, no la diferencia.

**Quién puede:** el administrador.

**Al final:** el stock del producto es el que contaste. El costo no cambia: si el costo de la compra estaba mal, no se corrige aquí.

### No sale el botón «Contar»

- Si eres el asistente, no puedes contar: avisa al administrador.
- Si el producto dice «Inactivo», no se cuenta. El administrador presiona «Reactivar» y después «Contar».

### No sale el campo de un empaque

«Contar stock» solo muestra los empaques en los que llega la mercadería. Uno que en «Catálogo» está como «Solo venta», o que está inactivo, no sale.

**Quién puede:** el administrador.

1. Si solo lo vendes así, como 3 cigarros, déjalo como está y cuenta esas unidades en los campos que salen.
2. Si también te llega así, presiona «Cancelar» y después «Editar», y haz clic en el empaque, en «Presentaciones».
3. En «Tipo», elige «Compra y venta». Si está inactivo, prende «Presentación activa».
4. Presiona «Guardar presentación» y después «Guardar», arriba a la derecha.
5. Vuelve a presionar «Contar».

**Al final:** el empaque tiene su campo en «Contar stock», y también sale al registrar una compra.

### Sale «Escribe cuánto hay. Si no hay nada, escribe 0.»

Todos los campos están vacíos. Escribe cuánto hay en alguno. Si no hay nada del producto, escribe 0 en cualquiera.

### Sale «El total pasa de 99,999 unidades. Revisa lo que escribiste.»

La suma de los empaques y las unidades sueltas es demasiado grande. Casi siempre es un número de más, o unidades escritas en el campo de un empaque. Corrígelo y presiona «Guardar» otra vez.

### Sale «Escribe cuántas unidades hay, de 0 a 99,999.»

«Unidades contadas» está vacío o tiene un número muy grande. Escribe las unidades, sin puntos ni comas. Si no hay ninguna, escribe 0.

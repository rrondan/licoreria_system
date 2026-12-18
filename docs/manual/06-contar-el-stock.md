# Contar el stock

Contar es poner en el programa las unidades que hay de verdad en la tienda. Se usa el primer día, para poner el stock de cada producto, y después cada vez que el stock del programa no coincide con lo que ves.

> **Cuenta unidades, nunca jabas ni cajas.** Una jaba llena de 12 botellas son 12 unidades. Cuenta todo lo que hay del producto: en el mostrador, en la refrigeradora y en el almacén.

## Contar un producto

**Quién puede:** el administrador.

### Pasos

1. Abre «Catálogo» y elige el producto: escanea su código o busca su nombre.
2. Cuenta las unidades que hay en toda la tienda.
3. Presiona «Contar». Sale «Contar stock», con el producto y su «Stock actual».
4. Escribe el total en «Unidades contadas».
5. Mira la «Diferencia». «Diferencia: +22» quiere decir que hay 22 unidades más de las que el programa tenía. «Diferencia: -5», que faltan 5. «Sin diferencia», que coincide.
6. Presiona «Guardar».

![Contar stock: había 8 gaseosas anotadas, se contaron 30 y la diferencia es +22.](images/contar-stock.png)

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

Una compra no se corrige. Cuenta el producto: escribe cuántas unidades hay de verdad en la tienda, no la diferencia.

**Quién puede:** el administrador.

**Al final:** el stock del producto es el que contaste. El costo no cambia: si el costo de la compra estaba mal, no se corrige aquí.

### No sale el botón «Contar»

- Si eres el asistente, no puedes contar: avisa al administrador.
- Si el producto dice «Inactivo», no se cuenta. El administrador presiona «Reactivar» y después «Contar».

### Sale «Escribe cuántas unidades hay, de 0 a 99,999.»

«Unidades contadas» está vacío o tiene un número muy grande. Escribe las unidades, sin puntos ni comas. Si no hay ninguna, escribe 0.

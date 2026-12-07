# 09. Funciones de negocio y operación transaccional

Archivos: `migrations/007_funciones.sql` y `seed/03_demo_funciones_transaccion.sql`. Parte A (Integrante 1).

## fn_total_orden (lenguaje SQL)

- **Qué hace:** recibe `p_id_orden` y devuelve la suma de `cantidad * precio_unitario_aplicado` de `detalle_orden_repuesto`. Si la orden no tiene líneas (o no existe) devuelve 0 gracias a `coalesce`.
- **Por qué existe:** el total de una orden no se guarda en ninguna tabla (sería un dato derivado y rompería la normalización). La función da un único punto de cálculo reutilizable.
- **Decisión técnica:** usa `precio_unitario_aplicado` (el precio congelado al momento del uso) y no `repuesto.precio_unitario`, para que un cambio de precio del catálogo no altere órdenes antiguas. Está marcada `stable` porque solo lee datos.

## fn_registrar_uso_repuesto (PL/pgSQL)

Recibe `p_id_orden`, `p_id_repuesto` y `p_cantidad`, y en orden:

1. Valida que la cantidad sea mayor que cero.
2. Valida que la orden exista.
3. Lee `stock_actual` y `precio_unitario` del repuesto con `for update`, que bloquea la fila y evita que dos sesiones gasten el mismo stock a la vez.
4. Lanza excepción si el repuesto no existe o si `stock_actual < p_cantidad`.
5. Inserta la línea en `detalle_orden_repuesto` congelando el `precio_unitario` actual en `precio_unitario_aplicado`.
6. Descuenta `p_cantidad` de `stock_actual`.

**Por qué existe:** la regla "no se usa un repuesto que no hay" y "el stock baja cuando se usa" debe vivir en el servidor y no depender de cada aplicación. El `check` de `repuesto` ya impide stock negativo, pero la función da un mensaje claro y evita llegar a ese error.

**Límite conocido:** `detalle_orden_repuesto` tiene llave primaria `(id_orden, id_repuesto)`, así que usar dos veces el mismo repuesto en la misma orden falla por llave duplicada. Es una decisión del diseño de la Entrega 2.

## Demo transaccional (03_demo_funciones_transaccion.sql)

Usa los repuestos 281 a 284, que la semilla nunca usa en órdenes. El script fija su stock (50, 50, 50 y 2) para que el resultado sea predecible.

**Corrida 1 (commit).** `begin`, se crea una orden (vehículo 1, mecánico 1), se registran 3 repuestos (281 x2, 282 x1, 283 x3), se consulta `fn_total_orden` y `commit`. Resultado: la orden queda con 3 líneas y el stock baja a 48, 49 y 47.

**Corrida 2 (rollback).** `begin`, se crea otra orden, se registra el repuesto 281 (correcto) y luego el 284 por 5 unidades cuando solo hay 2. La función lanza `stock insuficiente del repuesto 284: disponible 2, solicitado 5`. Se ejecuta `rollback` y las dos consultas finales muestran:

- `ordenes_iguales = true`: la orden no quedó creada.
- `stock_igual = true` en los cuatro repuestos: ni siquiera el 281, que sí había alcanzado, quedó descontado.

> **En pgAdmin 4:** el script se detiene en el error de la corrida 2. Selecciona desde `rollback;` hasta el final y ejecuta solo esa selección (F5). Los números de `id_orden` pueden saltar porque la secuencia no se revierte; es normal.

## Qué pasaría sin transacción

Sin `begin`/`commit`, cada instrucción se confirma sola. En la corrida 2 quedaría la orden creada, el repuesto 281 ya descontado y una línea registrada, sin que el servicio se haya completado: stock que no corresponde a ningún trabajo real y una orden a medias. Con la transacción, o todo el trabajo queda registrado o no queda nada.

## Relación con la normalización

**Dato derivado y anomalía de modificación.** `orden_servicio` no tiene columna `total`. Si existiera, sería un dato derivado de las líneas de `detalle_orden_repuesto` y quedaría guardado dos veces. Al cambiar, agregar o borrar una línea habría que actualizar también el total, y si se olvida la base queda con datos contradictorios. Esa es la anomalía de modificación. Por eso el total se calcula con `fn_total_orden` cada vez que se necesita, igual que `v_compra_total` y `v_garantia_vigencia`.

**Dependencia de la clave completa y 2FN.** La llave primaria de `detalle_orden_repuesto` es `(id_orden, id_repuesto)`. `cantidad` y `precio_unitario_aplicado` dependen de la llave completa, porque son la cantidad y el precio de ese repuesto en esa orden, no de solo una de las dos columnas. No hay dependencia parcial, así que la tabla cumple 2FN.

**Por qué se guarda `precio_unitario_aplicado`.** No es redundancia: es un dato histórico, el precio del momento en que se usó el repuesto. Si el precio del catálogo cambia, las órdenes antiguas conservan su total. Se comprueba con la segunda parte de `seed/03b_demo_normalizacion_parte_a.sql`: se sube el precio dentro de una transacción, el total de la orden no cambia y se hace `rollback`.

Los temas de cierre X+, 1FN, 3FN y BCNF por tabla los desarrolla la Parte C en `06_normalizacion.md`.

## Factura con mano de obra (migración 010)

Hasta la migración 009 el esquema solo guardaba repuestos, así que `fn_total_orden` es el total de repuestos. Para obtener el valor de la factura de un taller real se agregó la mano de obra del mecánico, sin modificar las migraciones 001 a 006.

- **`orden_servicio.mano_de_obra`:** columna nueva `numeric(10,2) not null default 0` con `check (mano_de_obra >= 0)`. Las órdenes existentes quedan en 0.
- **`fn_registrar_mano_de_obra(p_id_orden, p_valor)`:** valida que el valor no sea negativo y que la orden exista, bloquea la fila con `for update` y guarda el valor. Si la orden ya fue entregada, rechaza el cambio porque la factura ya está cerrada.
- **`fn_total_factura(p_id_orden)`:** devuelve `mano_de_obra + fn_total_orden(p_id_orden)`. `fn_total_orden` se conserva sin cambios y sigue siendo el total de repuestos.
- **Permisos:** se revoca la ejecución a `public` y se otorga a `rol_aplicacion`, igual que en la migración 009.

La mano de obra se guarda como columna y no se calcula, porque es un dato que el mecánico decide y no se deriva de otras tablas. El total de la factura sí se calcula, para no guardar un dato derivado. Demo: `seed/03c_demo_factura_mano_de_obra.sql`; su última instrucción provoca el error de valor negativo a propósito.

**Impacto en el equipo:** `v_analisis_ordenes` (Parte C) calcula su total solo con repuestos; la Parte C decide si lo conserva así o suma `mano_de_obra`. La Parte D debe agregar la columna al diccionario, al esquema y al diagrama.

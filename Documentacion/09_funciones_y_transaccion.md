# 09. Funciones de negocio y operación transaccional

Archivos: `migrations/007_funciones.sql`, `migrations/012_procedimientos.sql`, `seed/03_demo_funciones_transaccion.sql`, `seed/06_demo_transacciones.sql` y `seed/07_demo_procedimientos.sql`. Parte A (Integrante 1).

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

## Procedimientos (migración 012)

Una **función** devuelve un valor y se llama dentro de un `select`. Un **procedimiento** no devuelve nada: hace un trabajo completo del negocio y se ejecuta con `call`. Creamos tres procedimientos. Los tres siguen las mismas reglas:

- Antes de hacer algo, **comprueban que exista** lo que reciben (orden, vehículo, mecánico, proveedor, repuesto).
- Si algo está mal, fallan con `raise exception` y un mensaje claro que dice qué falló y con qué dato.
- Todos los parámetros empiezan por `p_` y las variables por `v_`, así que **ningún parámetro se llama como una columna**. Si un parámetro se llamara `id_orden`, en `where id_orden = id_orden` PostgreSQL no sabría cuál es cuál.
- No hacen `commit` ni `rollback` por dentro. Así se pueden usar dentro de una transacción más grande, como en el guion de la siguiente sección.
- Solo `rol_aplicacion` los puede ejecutar. Se le quitó el permiso a `public`, igual que con las funciones de la migración 009.

### `pr_cambiar_estado_orden(p_id_orden, p_estado_nuevo)`

Mueve una orden por el flujo `recibido → en_reparacion → listo → entregado`.

1. Revisa que el estado nuevo sea uno de los cuatro válidos.
2. Busca la orden con `for update` (la bloquea mientras dura la transacción). Si no existe, falla.
3. Si la orden ya está `entregado`, falla: una orden entregada no cambia más.
4. Si el estado nuevo es igual al actual o va hacia atrás (por ejemplo de `listo` a `en_reparacion`), falla. Sí se permite avanzar más de un paso.
5. Actualiza el estado. Si el nuevo estado es `entregado`, pone la fecha de entrega; si no, la deja vacía. Así se cumple el `check` `ck_orden_entrega_coherente`.

Al actualizar `estado`, se dispara `trg_orden_historial` y queda la fila en el historial. Este procedimiento sirve para mostrar en la sustentación un disparador actuando.

### `pr_agendar_cita(p_id_vehiculo, p_id_mecanico, p_fecha, p_hora_inicio, p_hora_fin, p_motivo)`

Agenda una cita.

1. Revisa que el vehículo exista.
2. Revisa que el mecánico exista y esté activo.
3. Revisa que el mecánico pueda atender ese tipo de vehículo: uno de `bicicletas` no atiende motos y uno de `motos` no atiende bicicletas. Los de `ambos` atienden todo.
4. Revisa que la fecha y las horas no vengan vacías y que la hora de fin sea después de la de inicio.
5. Inserta la cita. Si se cruza con otra del mismo mecánico, la rechaza el disparador `trg_cita_sin_solape`.

### `pr_registrar_compra(p_id_proveedor, p_id_repuesto, p_cantidad, p_costo_unitario)`

Registra la compra de un repuesto que ya llegó al taller.

1. Revisa que la cantidad sea mayor que cero y que el costo no sea negativo.
2. Revisa que el proveedor exista y esté activo.
3. Revisa que el repuesto exista y lo bloquea con `for update`.
4. Crea la compra con estado `recibida`, su línea en `detalle_compra` y suma la cantidad al stock.

Las tres escrituras van juntas: si una falla, la sentencia `call` completa se deshace y no queda una compra sin su línea ni stock sumado sin compra.

### Procedimientos fallando (`07_demo_procedimientos.sql`)

Cada `call` de este guion falla a propósito. Resultados obtenidos al ejecutarlo sobre una base reconstruida desde cero:

| Llamada | Mensaje |
|---|---|
| `pr_cambiar_estado_orden(999999, 'listo')` | la orden 999999 no existe |
| `pr_cambiar_estado_orden(1, 'cancelado')` | el estado cancelado no es valido; use recibido, en_reparacion, listo o entregado |
| `pr_cambiar_estado_orden(1, 'listo')` | la orden 1 ya fue entregada y no puede cambiar de estado |
| `pr_agendar_cita(999999, 1, ...)` | el vehiculo 999999 no existe |
| `pr_agendar_cita(1753, 8, ...)` | el mecanico 8 esta inactivo y no puede recibir citas |
| `pr_agendar_cita(1753, 4, ...)` | el mecanico 4 es de bicicletas, no puede atender un vehiculo de tipo moto |
| `pr_agendar_cita(1753, 2, ..., '10:00', '09:00', ...)` | la hora de fin (09:00:00) debe ser posterior a la hora de inicio (10:00:00) |
| `pr_registrar_compra(999999, 290, 5, 1000)` | el proveedor 999999 no existe |
| `pr_registrar_compra(1, 999999, 5, 1000)` | el repuesto 999999 no existe |
| `pr_registrar_compra(1, 290, 0, 1000)` | la cantidad comprada debe ser mayor que cero (recibido: 0) |

El último bloque, dentro de `begin` ... `rollback`, crea una orden, la pasa a `listo` (el historial registra `recibido → listo`) e intenta devolverla a `en_reparacion`. Falla con: "la orden ... esta en estado listo y no puede pasar a en_reparacion". El `rollback` deshace todo.

> **En pgAdmin 4:** el Query Tool se detiene en el primer error. Para la demostración, selecciona un `call` y ejecuta solo esa línea (F5). Con `psql` el guion corre completo y muestra todos los errores.

## Guion de tres transacciones (`06_demo_transacciones.sql`)

El guion empieza borrando las citas de prueba del mecánico 1 en las fechas 2030-02-04 y 2030-02-05, para poder correrlo varias veces. Las tres transacciones usan los procedimientos de la migración 012.

| Transacción | Qué hace | Cómo termina | Qué queda |
|---|---|---|---|
| 1 | Crea una orden, la pasa a `en_reparacion` y registra una compra de 10 unidades del repuesto 290 | `commit` | Todo: la orden en `en_reparacion`, una fila de historial `recibido → en_reparacion` y el stock del 290 sube 10 |
| 2 | Agenda una cita el 2030-02-04 y pasa la orden de la transacción 1 a `listo` | `rollback` | Nada: la cita no existe, la orden sigue en `en_reparacion` y el historial sigue con 1 fila |
| 3 | Registra una compra de 5 unidades del repuesto 291, crea el `savepoint sp_citas`, agenda una cita de 08:00 a 09:00 y luego otra de 08:30 a 09:30 que se cruza | `rollback to savepoint sp_citas`, agenda otra cita de 09:00 a 10:00 y `commit` | La compra (el stock del 291 sube 5) y solo la cita de 09:00 a 10:00 |

**Resultados obtenidos** sobre una base reconstruida desde cero: el stock del repuesto 290 pasó de 44 a 54; dentro de la transacción 2 se veían 1 cita y el estado `listo`, y después del `rollback` 0 citas y el estado `en_reparacion`; el stock del 291 pasó de 51 a 56 y el 2030-02-05 quedó una sola cita, la de 09:00 a 10:00. Al correr el guion por segunda vez el resultado fue el mismo.

### Qué deshace el `rollback to savepoint`

`rollback to savepoint sp_citas` deshace **todo lo que se hizo después del savepoint**, no solo la sentencia que falló. Por eso en la transacción 3 también se deshizo la cita de 08:00 a 09:00, aunque esa sí había entrado bien. Lo que se hizo **antes** del savepoint (la compra del 291) se conserva, y la transacción sigue abierta para continuar y hacer `commit`.

### Qué pasa si una sentencia falla dentro de una transacción

En PostgreSQL, cuando una sentencia falla dentro de `begin`, la transacción queda **abortada**: cualquier otra sentencia se rechaza hasta que se cierre o se vuelva a un savepoint. En el guion se ve en la consulta que va justo después del error. Lo que respondió PostgreSQL fue:

> transacción abortada, las órdenes serán ignoradas hasta el fin de bloque de transacción

Desde ahí hay dos salidas:

- `rollback`: se pierde toda la transacción.
- `rollback to savepoint`: se pierde solo lo hecho después del savepoint, y se puede seguir.

Si en ese estado se escribe `commit`, PostgreSQL no confirma nada: hace `rollback`. **Comprobado:** dentro de `begin` registramos una compra del repuesto 292 (bien) y luego otra con cantidad 0 (falla). Al escribir `commit`, PostgreSQL respondió `ROLLBACK` y no quedó ninguna de las dos compras.

> **En pgAdmin 4:** el Query Tool se detiene en el error de la transacción 3. Selecciona desde `rollback to savepoint sp_citas;` hasta el final y ejecuta esa selección (F5). Con `psql` el guion corre completo.

### Dos usuarios a la vez

- **Inventario:** `fn_registrar_uso_repuesto`, `pr_registrar_compra` y `pr_cambiar_estado_orden` leen la fila con `for update`. Si dos usuarios tocan el mismo repuesto o la misma orden al mismo tiempo, el segundo espera a que el primero termine. Así se evita la **actualización perdida**, que es cuando los dos leen el mismo stock y uno borra el cambio del otro. Esto funciona incluso con `read committed`, el nivel por defecto. **Comprobado con dos sesiones:** la sesión 1 registró una compra de 10 unidades del repuesto 293 y esperó 3 segundos antes del `commit`; mientras tanto, la sesión 2 registró otra de 5 unidades del mismo repuesto. La sesión 2 quedó esperando unos 2 segundos, hasta que la 1 confirmó, y el stock pasó de 21 a 36: se sumaron las 15 unidades y no se perdió ninguna.
- **Citas:** el caso de dos citas cruzadas agendadas al mismo tiempo, que se evita con `serializable`, está explicado y probado en `10_triggers.md`, sección 8.


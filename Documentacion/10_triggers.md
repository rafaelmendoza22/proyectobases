# 10. Triggers — AutoRueda Taller Técnico

Archivos de esta parte: `migrations/008_triggers.sql` y `seed/04_demo_triggers.sql`. Parte B.

## 1. Objetivo

Hasta la Parte A, dos reglas de negocio dependían de que la aplicación las respetara al hacer `INSERT`/`UPDATE`: que un mecánico no tenga dos citas cruzadas, y que cada cambio de estado de una orden quede registrado en su historial. Los triggers mueven esas dos reglas al servidor: se cumplen sin importar qué aplicación, script o usuario haga el cambio directamente sobre la base.

No se crea ningún trigger de descuento de inventario (eso ya lo hace `fn_registrar_uso_repuesto`, de la Parte A, y no se toca aquí) ni se registra historial en `INSERT` de órdenes, solo en los `UPDATE` que cambian el estado.

## 2. `trg_cita_sin_solape` / `fn_validar_cita_sin_solape`

- **Evento:** `before insert or update on cita`, por fila.
- **Qué hace:** antes de guardar la fila, busca si el mismo `id_mecanico` ya tiene otra cita (`id_cita` distinto) el mismo `fecha` cuyo horario se cruce con el de la fila nueva. Si encuentra una, lanza `raise exception` con el mecánico, la fecha y el horario en conflicto, y la fila no se guarda.

### Regla de validación de citas

- El cruce se evalúa con comparación estricta: `new.hora_inicio < hora_fin and new.hora_fin > hora_inicio`. Con `<`/`>` (no `<=`/`>=`) una cita que empieza justo cuando otra termina **no** se considera cruzada: las citas consecutivas quedan permitidas.
- Se compara solo contra citas del **mismo mecánico** y la **misma fecha**; una cita con otro mecánico en el mismo horario no se valida contra esta regla y se permite.
- `id_cita <> new.id_cita` excluye la propia fila. Esto funciona igual en `INSERT` y en `UPDATE`: como `id_cita` es `generated always as identity`, Postgres ya le asignó su valor antes de que corra el trigger `before insert`, así que `new.id_cita` nunca coincide por accidente con otra cita existente.
- **Alcance:** la validación es por mecánico, no por vehículo. Dos mecánicos distintos podrían atender el mismo vehículo a la misma hora; esta regla no lo impide porque no fue parte de lo pedido.

## 3. `trg_orden_historial` / `fn_registrar_historial`

- **Evento:** `after update of estado on orden_servicio`, por fila. No se ejecuta en `INSERT` ni cuando el `UPDATE` no toca la columna `estado`.

### Registro del historial de estados

- Si `new.estado` es distinto de `old.estado`, inserta una fila en `historial_estado` con `id_orden`, `id_mecanico` (el de la orden en el momento del `UPDATE`), `estado_anterior` (`old.estado`) y `estado_nuevo` (`new.estado`). `fecha_cambio` toma su valor por defecto (`current_timestamp`).
- Si `new.estado` es igual a `old.estado`, no inserta nada. Esto es necesario porque `update of estado` se dispara en cualquier `UPDATE` que incluya `estado` en el `SET`, aunque el valor no cambie (por ejemplo `update orden_servicio set estado = estado`); sin este control se intentaría insertar una fila con `estado_anterior = estado_nuevo`, que además violaría el `check` `ck_historial_cambio_real` de `historial_estado`.
- **Límite conocido:** si un mismo `UPDATE` cambia `estado` y `id_mecanico` a la vez, el historial queda con el `id_mecanico` **nuevo**, no con el que atendía la orden antes del cambio. El trigger no distingue ese caso porque no se pidió hacerlo.

## 4. Cómo ejecutar las pruebas de demostración

`seed/04_demo_triggers.sql` no usa comandos exclusivos de `psql` (solo SQL estándar), por lo que se puede ejecutar completo desde el Query Tool de pgAdmin 4. Dos cosas a tener en cuenta:

1. **Requiere que `migrations/008_triggers.sql` ya esté aplicado** (ejecutado y confirmado, no solo probado dentro de una transacción) en la base donde se corra la demo; si los triggers no existen, las pruebas 1 y 4 no fallarán cuando deberían.
2. El script entero está envuelto en `begin;` ... `rollback;`, con un `savepoint` por caso. No deja ningún cambio permanente: ni las citas de prueba (usan la fecha `2030-01-15`, fuera del rango real de la semilla, para no cruzarse con citas reales) ni los cambios de estado de las órdenes 1 y 2 quedan guardados.

## 5. Resultados esperados

| Caso | Qué prueba | Resultado esperado |
|---|---|---|
| 1 | Cita solapada, mismo mecánico | `raise exception` capturado; aviso "cita solapada ... rechazada correctamente" |
| 2 | Cita consecutiva (empieza cuando termina la anterior), mismo mecánico | Se inserta sin error |
| 3 | Mismo horario, mecánico distinto | Se inserta sin error |
| 4 | `UPDATE` que mueve una cita hacia un horario ya ocupado por otra cita del mismo mecánico | `raise exception` capturado; aviso "update ... rechazado correctamente" |
| 5 | `UPDATE` de `estado` en la orden 1 (de `entregado` a `listo`) | El conteo de `historial_estado` para esa orden sube en exactamente 1; la última fila queda con `estado_anterior = entregado` y `estado_nuevo = listo` |
| 6 | `UPDATE` de la orden 2 fijando el mismo `estado` que ya tenía | El conteo de `historial_estado` para esa orden no cambia |

Los conteos exactos "antes" de los casos 5 y 6 dependen de cuántos cambios de estado tenga ya cada orden en la semilla cargada (en las pruebas realizadas sobre `seed/01_semilla.sql` ambas partían de 3); lo que debe verificarse es que el caso 5 suma exactamente una fila y el caso 6 no suma ninguna, no un número absoluto fijo.

## 6. Justificación de cada disparador

| | `trg_cita_sin_solape` | `trg_orden_historial` |
|---|---|---|
| Momento | `before` | `after` |
| Evento | `insert or update` sobre `cita` | `update of estado` sobre `orden_servicio` |
| Nivel | por fila (`for each row`) | por fila (`for each row`) |
| ¿Se aplaza? | No (un `before` no se puede aplazar) | No |

### Por qué `before` y por qué `after`

- **`trg_cita_sin_solape` es `before`** porque su trabajo es **impedir** que la fila se guarde. Corre antes de escribir la cita, así que si encuentra un cruce lanza `raise exception` y la fila nunca llega a la tabla. Si fuera `after`, la cita ya estaría escrita y habría que deshacerla.
- **`trg_orden_historial` es `after`** porque es una **bitácora**: debe registrar un cambio que ya ocurrió. Si corriera antes y otra regla rechazara el `update` (por ejemplo un `check` de `orden_servicio`), quedaría en el historial un cambio que nunca pasó. Corriendo después, solo se registra lo que de verdad se guardó.

### Por qué por fila y no por sentencia

- Un trigger por sentencia corre una sola vez por `insert`/`update`, aunque la sentencia toque muchas filas, y no tiene `new` ni `old` de cada fila.
- `trg_cita_sin_solape` necesita `new.id_mecanico`, `new.fecha`, `new.hora_inicio` y `new.hora_fin` de **cada** cita para compararla con las demás; por eso es por fila.
- `trg_orden_historial` necesita `old.estado` y `new.estado` de **cada** orden para escribir una fila de historial por orden; por eso es por fila.

### Por qué no se aplazan

- En PostgreSQL solo se pueden aplazar (`deferrable initially deferred`) los `constraint trigger`, que son `after ... for each row`. Un `before` nunca se aplaza, así que `trg_cita_sin_solape` se revisa en el momento.
- **Citas:** conviene revisarlas en el momento: el error sale en la sentencia que lo causa y no al final de la transacción, cuando ya no es claro qué falló. Aplazarlo solo serviría para intercambiar dos citas con un único `update` (ver caso B abajo); ese caso es raro y se resuelve en tres pasos, por eso no vale la pena.
- **Historial:** no hay nada que esperar. La fila de historial se escribe en la misma transacción que el `update`; si la transacción se deshace con `rollback`, el historial también se deshace. Aplazarlo no cambiaría el resultado.

## 7. Pruebas adicionales

Se ejecutaron sobre la base de trabajo dentro de `begin` ... `rollback`, sin dejar cambios.

| Caso | Qué se hizo | Resultado obtenido |
|---|---|---|
| A | Un solo `insert` con dos citas del mismo mecánico que se cruzan (08:00–09:00 y 08:30–09:30) | Error del trigger en la segunda fila; la sentencia completa se deshace y no queda ninguna de las dos citas |
| B | Intercambiar dos citas (08:00 ↔ 10:00) con un único `update` | Rechazado: el trigger revisa fila por fila y, al mover la primera, todavía ve a la otra en ese horario |
| C | El mismo intercambio en tres pasos (una cita pasa por un horario libre, 12:00) | Aceptado; las citas quedan intercambiadas |
| D | Un `update` que cambia el estado de las órdenes 1, 2 y 3 a la vez | El historial de esas órdenes pasa de 9 a 12 filas: una por orden, porque el trigger es por fila |

## 8. Límite con dos usuarios a la vez

`trg_cita_sin_solape` busca cruces entre las citas **ya visibles** para la transacción. Con el nivel por defecto (`read committed`), si dos usuarios agendan al mismo mecánico en horarios que se cruzan exactamente al mismo tiempo, ninguno ve la cita del otro porque aún no está confirmada, y las dos podrían guardarse. Esta anomalía se llama *write skew* (sesgo de escritura). La evita el nivel `serializable`: PostgreSQL detecta el conflicto y aborta una de las dos transacciones, que se debe reintentar. En el taller, con una sola persona agendando a la vez, el riesgo es bajo, pero se documenta como límite conocido.

**Prueba con dos sesiones simultáneas.** La sesión 1 inserta una cita del mecánico 1 de 08:00 a 09:00 y espera 3 segundos antes de confirmar; mientras tanto, la sesión 2 inserta otra del mismo mecánico de 08:30 a 09:30 y confirma. Las citas de prueba se borraron al terminar.

| Nivel de aislamiento | Resultado | Citas guardadas |
|---|---|---|
| `read committed` (por defecto) | Las dos sesiones confirman sin error | 2 (se cruzan: ocurre la anomalía) |
| `serializable` | La sesión 1 falla al confirmar: "no se pudo serializar el acceso debido a dependencias read/write entre transacciones" | 1 |

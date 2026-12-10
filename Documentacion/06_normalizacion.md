# 06. Auditoría de Normalización — AutoRueda Taller Técnico

## 1. Método

Para cada tabla se hace lo siguiente:
1. Se identifican la clave primaria y las claves candidatas.
2. Se listan las **dependencias funcionales (DF)** relevantes del dominio.
3. Se calcula el **cierre X+** de cada determinante (sección 4) para comprobar si es superclave.
4. Se verifica:
   - **1FN:** todos los atributos son atómicos y no hay grupos repetidos.
   - **2FN:** ningún atributo no clave depende de solo una parte de una clave compuesta.
   - **3FN:** no hay dependencias transitivas (un atributo no clave que determina a otro no clave).
   - **BCNF:** todo determinante de una DF es una superclave.
5. Si algo no se cumple, se corrige o se **documenta la excepción** con su justificación.

**1FN en todo el esquema:** todos los atributos son atómicos. `direccion` y `condiciones` se tratan como texto único de negocio, sin partes que se consulten por separado. No hay atributos multivaluados ni grupos repetidos. Los M:N se resolvieron con tablas intermedias.

## 2. Auditoría tabla por tabla

### CLIENTE
Clave: `id_cliente`.
- DF: `id_cliente → nombre, telefono, email, direccion`.
- **3FN:** `nombre`, `telefono`, `email` y `direccion` dependen solo de `id_cliente`. Ninguno determina a otro: por ejemplo, el teléfono no determina la dirección, porque una familia puede compartir teléfono. No hay dependencias transitivas.
- **Resultado: BCNF.** El único determinante es la clave. El teléfono no es único (puede repetirse en una familia), por eso no es clave candidata.

### VEHICULO
Clave: `id_vehiculo`. Clave candidata: `placa_o_serie` (`UNIQUE`).
- DF: `id_vehiculo → marca, modelo, anio, tipo, placa_o_serie, id_cliente`.
- DF: `placa_o_serie → id_vehiculo` (y, por transitividad, todos los demás atributos).
- **3FN:** todos los atributos dependen de la clave. La DF `placa_o_serie → ...` no es transitiva porque `placa_o_serie` es clave candidata. `id_cliente` no determina la marca ni el modelo, porque un cliente puede tener varios vehículos.
- **Resultado: BCNF.** Ambos determinantes son claves.
- **Nota (`tipo`):** coincide con el subtipo en el que aparece el `id_vehiculo`. Es una redundancia deliberada: el discriminador de la especialización disjunta. Se protege con `CHECK (tipo IN ('bicicleta','moto'))`.

### BICICLETA y MOTOCICLETA (subtipos de VEHICULO)
Clave: `id_vehiculo` (PK y FK a `VEHICULO`, heredada del supertipo).
- DF BICICLETA: `id_vehiculo → tipo, tipo_bicicleta, num_cambios, tipo_frenos`.
- DF MOTOCICLETA: `id_vehiculo → tipo, cilindraje, num_motor, tipo_combustible`.
- **3FN:** cada atributo depende solo de `id_vehiculo` y ninguno determina a otro (por ejemplo, el cilindraje no determina el combustible, ni el tipo de bicicleta determina el número de cambios).
- **Resultado: BCNF.** Cada subtipo guarda solo los atributos que no comparten. Esto evita una tabla única con muchas columnas nulas, que mezclaría atributos que solo aplican a un tipo.
- **Nota (`tipo`):** repite el discriminador de `VEHICULO` para poder declarar la FK compuesta `(id_vehiculo, tipo)`. Como `id_vehiculo` ya determina `tipo`, la columna no genera una dependencia nueva: es una redundancia deliberada que sirve para impedir que un vehículo sea bicicleta y moto a la vez.

### MECANICO
Clave: `id_mecanico`.
- DF: `id_mecanico → nombre, especialidad, telefono, activo`.
- **3FN:** `nombre`, `especialidad`, `telefono` y `activo` dependen solo de `id_mecanico`. La especialidad no determina ningún otro atributo, porque varios mecánicos comparten especialidad.
- **Resultado: BCNF.**

### CITA
Clave: `id_cita`.
- DF: `id_cita → fecha, hora_inicio, hora_fin, motivo, id_vehiculo, id_mecanico`.
- DF de negocio: `(id_mecanico, fecha, hora_inicio) → id_cita` (y los demás atributos). Se cumple siempre que un mecánico no tenga dos citas solapadas, porque dos citas del mismo mecánico no pueden empezar a la misma hora.
- **Nota:** esta segunda clave candidata no está declarada como `UNIQUE`. La regla de no solapamiento se valida con un trigger (Entrega 3), que es lo que garantiza la DF.
- **3FN:** los atributos dependen de `id_cita` o de la otra clave candidata `(id_mecanico, fecha, hora_inicio)`, así que ninguna DF es transitiva. `id_vehiculo` no determina la fecha ni el mecánico, porque un vehículo puede tener varias citas.
- **Resultado: BCNF.** Ambos determinantes son superclaves.

### ORDEN_SERVICIO
Clave: `id_orden`. Clave candidata: `id_cita` (`UNIQUE`, admite nulos), porque una cita origina como máximo una orden.
- DF: `id_orden → fecha_recepcion, fecha_entrega, estado, id_vehiculo, id_mecanico, id_cita`.
- DF: `id_cita → id_orden` (cuando no es nula).
- **3FN:** los atributos dependen de `id_orden`. `id_cita` es clave candidata, así que `id_cita → ...` no es transitiva. `id_vehiculo` no determina el mecánico ni las fechas, porque un vehículo puede tener muchas órdenes.
- **Resultado: BCNF.**
- **Excepción justificada (`estado`):** repite el valor más reciente de `HISTORIAL_ESTADO` para esa orden. Es una redundancia deliberada para consultar el estado actual sin recorrer el historial. Se mantiene consistente al registrar cada cambio (trigger `trg_orden_historial`, Entrega 3).

### REPUESTO
Clave: `id_repuesto`. Clave candidata: `nombre` (`UNIQUE`).
- DF: `id_repuesto → nombre, descripcion, stock_actual, stock_minimo, precio_unitario`.
- **3FN:** todos los atributos dependen de `id_repuesto`. `nombre` también es único (`uq_repuesto_nombre`), así que es clave candidata y `nombre → ...` no es transitiva. Los demás atributos no se determinan entre sí: el precio no depende del stock, por ejemplo.
- **Resultado: BCNF.**

### DETALLE_ORDEN_REPUESTO (resuelve el M:N `Utiliza`)
Clave compuesta: `(id_orden, id_repuesto)`.
- DF: `(id_orden, id_repuesto) → cantidad, precio_unitario_aplicado`.
- **2FN:** se cumple. `cantidad` y `precio_unitario_aplicado` dependen de la pareja completa, no de una sola de sus partes.
- **Excepción justificada (`precio_unitario_aplicado`):** podría parecer redundante con `REPUESTO.precio_unitario`, pero es un **hecho histórico deliberado**. El precio de catálogo cambia con el tiempo y lo cobrado en una orden no debe cambiar retroactivamente. Por eso depende de la pareja (orden, repuesto) y no solo del repuesto. Si dependiera solo de `id_repuesto`, sería una dependencia parcial que violaría la 2FN.
- **3FN:** `cantidad` no determina `precio_unitario_aplicado` ni al revés; los dos dependen solo de la pareja `(id_orden, id_repuesto)`.
- **Resultado: BCNF.**

### PROVEEDOR
Clave: `id_proveedor`. Clave candidata: `nit` (`UNIQUE`).
- DF: `id_proveedor → nit, razon_social, direccion, telefono, correo, activo`.
- DF: `nit → id_proveedor` (y los demás atributos).
- **3FN:** `nit` es clave candidata, así que `nit → ...` no es transitiva. `razon_social`, `direccion`, `telefono`, `correo` y `activo` no se determinan entre sí.
- **Resultado: BCNF.**

### COMPRA
Clave: `id_compra`.
- DF: `id_compra → fecha_compra, estado, id_proveedor`.
- **`total` no se almacena:** el diagrama lo marca como atributo derivado, igual a la suma de `cantidad × costo_unitario` de sus líneas en `DETALLE_COMPRA`. Guardarlo crearía riesgo de inconsistencia si una línea cambia. Se calcula con una vista (ver sección 6).
- **3FN:** `fecha_compra`, `estado` e `id_proveedor` dependen solo de `id_compra`. El proveedor no determina la fecha ni el estado, porque un proveedor tiene muchas compras. Como `total` no se guarda, no aparece la dependencia transitiva que tendría.
- **Resultado: BCNF.**

### DETALLE_COMPRA (resuelve el M:N `Incluye`)
Clave compuesta: `(id_compra, id_repuesto)`.
- DF: `(id_compra, id_repuesto) → cantidad, costo_unitario`.
- **2FN:** se cumple. Ambos atributos dependen de la pareja completa. `costo_unitario` es el costo pagado en esa compra y no el precio de venta del repuesto.
- **3FN:** `cantidad` y `costo_unitario` dependen solo de la pareja `(id_compra, id_repuesto)` y no uno del otro.
- **Resultado: BCNF.**

### GARANTIA
Clave: `id_garantia`.
- DF: `id_garantia → condiciones, dias_cobertura, fecha_inicio, id_orden`.
- **Hallazgo corregido (`fecha_vencimiento`):** si se guardara, existiría la DF `(fecha_inicio, dias_cobertura) → fecha_vencimiento`, cuyo determinante no es superclave y cuyo dependiente no es atributo primo. Eso es una **dependencia transitiva que viola la 3FN** (la sección 4 muestra el cálculo). Por eso, igual que el diagrama (óvalo punteado), no se almacena: se calcula como `fecha_inicio + dias_cobertura` en una vista.
- **3FN:** sin `fecha_vencimiento`, los atributos `condiciones`, `dias_cobertura`, `fecha_inicio` e `id_orden` dependen solo de `id_garantia` y ninguno determina a otro.
- **Resultado (sin el atributo derivado): BCNF.**

### HISTORIAL_ESTADO
Clave: `id_historial`.
- DF: `id_historial → id_orden, id_mecanico, estado_anterior, estado_nuevo, fecha_cambio`.
- **Nota (clave candidata):** `(id_orden, fecha_cambio)` está declarada `UNIQUE` en la migración 003 (`uq_historial_orden_fecha`), así que también es clave candidata: `(id_orden, fecha_cambio) → id_historial` y los demás atributos. Como es superclave, no afecta la BCNF.
- **3FN:** todos los atributos dependen de `id_historial` (o de la clave candidata `(id_orden, fecha_cambio)`). Ninguno no clave determina a otro: `id_orden` no determina `estado_nuevo`, porque una orden tiene varios cambios de estado.
- **Resultado: BCNF.**
- **Nota (`estado_anterior`):** podría deducirse de la fila previa de la misma orden. Es una dependencia entre filas, no dentro de la tabla, por lo que no viola formalmente ninguna forma normal. Se conserva porque facilita auditar cada cambio sin recorrer toda la secuencia.

### ALERTAS_STOCK
Clave: `id_alerta`.
- DF: `id_alerta → fecha_alerta, stock_registrado, estado, id_repuesto`.
- **3FN:** todos los atributos dependen de `id_alerta`. `id_repuesto` no determina `stock_registrado` ni `estado`, porque un repuesto puede tener varias alertas en el tiempo.
- **Resultado: BCNF.**
- **Excepción justificada (`stock_registrado`):** es una foto histórica del stock en el momento de la alerta. Es un hecho distinto de `REPUESTO.stock_actual`, que cambia con el tiempo.

## 3. Axiomas de Armstrong aplicados al esquema

| Regla | Enunciado | Ejemplo en AutoRueda |
|---|---|---|
| Reflexividad | Si Y ⊆ X, entonces X → Y | `(id_orden, id_repuesto) → id_orden` (DF trivial) |
| Aumento | Si X → Y, entonces XZ → YZ | `id_vehiculo → marca` implica `(id_vehiculo, tipo) → (marca, tipo)` |
| Transitividad | Si X → Y y Y → Z, entonces X → Z | `placa_o_serie → id_vehiculo` y `id_vehiculo → marca` implican `placa_o_serie → marca` |
| Unión | Si X → Y y X → Z, entonces X → YZ | `id_cliente → nombre` y `id_cliente → telefono` implican `id_cliente → nombre, telefono` |
| Descomposición | Si X → YZ, entonces X → Y y X → Z | `id_proveedor → nit, razon_social` implica `id_proveedor → nit` y `id_proveedor → razon_social` |
| Pseudotransitividad | Si X → Y y YW → Z, entonces XW → Z | `placa_o_serie → id_vehiculo` y `(id_vehiculo, tipo) → marca` implican `(placa_o_serie, tipo) → marca` |

## 4. Cierre X+ de los determinantes

Método: se parte de X, y mientras exista una DF cuyo lado izquierdo esté contenido en el conjunto actual, se agrega su lado derecho. Si X+ contiene todos los atributos de la relación, X es superclave. Si además ningún subconjunto propio lo logra, es clave candidata.

### CLIENTE
R = {id_cliente, nombre, telefono, email, direccion}
- {id_cliente}+ = {id_cliente, nombre, telefono, email, direccion} = R. Clave.

### VEHICULO
R = {id_vehiculo, tipo, marca, modelo, placa_o_serie, anio, id_cliente}
- {id_vehiculo}+ : la DF de `id_vehiculo` agrega todo el resto. = R. Clave.
- {placa_o_serie}+ : agrega `id_vehiculo`; con él, la DF de `id_vehiculo` agrega el resto. = R. Clave candidata.
- Claves: `id_vehiculo` y `placa_o_serie`. Ambos determinantes son superclaves: BCNF.

### BICICLETA
R = {id_vehiculo, tipo, tipo_bicicleta, num_cambios, tipo_frenos}
- {id_vehiculo}+ = R. Clave. Único determinante: BCNF.

### MOTOCICLETA
R = {id_vehiculo, tipo, cilindraje, num_motor, tipo_combustible}
- {id_vehiculo}+ = R. Clave. Único determinante: BCNF.

### MECANICO
R = {id_mecanico, nombre, especialidad, telefono, activo}
- {id_mecanico}+ = R. Clave.

### CITA
R = {id_cita, fecha, hora_inicio, hora_fin, motivo, id_mecanico, id_vehiculo}
- {id_cita}+ = R. Clave.
- {id_mecanico, fecha, hora_inicio}+ : agrega `id_cita`; con él agrega `hora_fin`, `motivo` e `id_vehiculo`. = R.
- Ningún subconjunto propio de {id_mecanico, fecha, hora_inicio} llega a R: {id_mecanico, fecha}+, {id_mecanico, hora_inicio}+ y {fecha, hora_inicio}+ no activan ninguna DF y quedan iguales a sí mismos. Por eso es clave candidata (de negocio, garantizada por el trigger).
- Ambos determinantes son superclaves: BCNF.

### ORDEN_SERVICIO
R = {id_orden, fecha_recepcion, fecha_entrega, estado, id_vehiculo, id_mecanico, id_cita}
- {id_orden}+ = R. Clave.
- {id_cita}+ : agrega `id_orden`; con él agrega todo el resto. = R. Clave candidata (cuando no es nula).
- Ambos determinantes son superclaves: BCNF.

### REPUESTO
R = {id_repuesto, nombre, descripcion, stock_actual, stock_minimo, precio_unitario}
- {id_repuesto}+ = R. Clave.
- {nombre}+ = R por la DF `nombre → id_repuesto` (`uq_repuesto_nombre`). Clave candidata.
- Ambos determinantes son superclaves: BCNF.

### DETALLE_ORDEN_REPUESTO
R = {id_orden, id_repuesto, cantidad, precio_unitario_aplicado}
- {id_orden, id_repuesto}+ = R. Clave.
- {id_orden}+ = {id_orden}. No activa ninguna DF, porque falta `id_repuesto`.
- {id_repuesto}+ = {id_repuesto}. Tampoco activa ninguna.
- Ninguna parte de la clave determina atributos no clave: no hay dependencia parcial, se cumple la 2FN. BCNF.
- Contraejemplo: si existiera `id_repuesto → precio_unitario_aplicado`, entonces {id_repuesto}+ incluiría `precio_unitario_aplicado`, que sería una dependencia parcial (violaría la 2FN).

### PROVEEDOR
R = {id_proveedor, nit, razon_social, direccion, telefono, correo, activo}
- {id_proveedor}+ = R. Clave.
- {nit}+ : agrega `id_proveedor`; con él agrega el resto. = R. Clave candidata.
- Ambos determinantes son superclaves: BCNF.

### COMPRA
R = {id_compra, fecha_compra, estado, id_proveedor}
- {id_compra}+ = R. Clave.

### DETALLE_COMPRA
R = {id_compra, id_repuesto, cantidad, costo_unitario}
- {id_compra, id_repuesto}+ = R. Clave.
- {id_compra}+ = {id_compra} y {id_repuesto}+ = {id_repuesto}: no hay dependencia parcial, se cumple la 2FN. BCNF.

### GARANTIA
R = {id_garantia, condiciones, dias_cobertura, fecha_inicio, id_orden}
- {id_garantia}+ = R. Clave. Único determinante: BCNF.

Caso que se evitó, si se guardara `fecha_vencimiento`:
R' = {id_garantia, condiciones, dias_cobertura, fecha_inicio, id_orden, fecha_vencimiento}
F' = F ∪ { (fecha_inicio, dias_cobertura) → fecha_vencimiento }
- {fecha_inicio, dias_cobertura}+ = {fecha_inicio, dias_cobertura, fecha_vencimiento} ≠ R'. No es superclave.
- `fecha_vencimiento` no es atributo primo, así que la DF viola la 3FN y la BCNF.
- Es una dependencia transitiva: `id_garantia → (fecha_inicio, dias_cobertura)` y `(fecha_inicio, dias_cobertura) → fecha_vencimiento` implican, por transitividad, `id_garantia → fecha_vencimiento`.

### HISTORIAL_ESTADO
R = {id_historial, id_orden, id_mecanico, estado_anterior, estado_nuevo, fecha_cambio}
- {id_historial}+ = R. Clave.
- {id_orden, fecha_cambio}+ = R por la DF `(id_orden, fecha_cambio) → id_historial` (`uq_historial_orden_fecha`). Clave candidata.
- Ambos determinantes son superclaves: BCNF.

### ALERTAS_STOCK
R = {id_alerta, fecha_alerta, stock_registrado, estado, id_repuesto}
- {id_alerta}+ = R. Clave. Único determinante: BCNF.

## 5. Anomalías evitadas por el diseño

| Anomalía | Diseño malo (hipotético) | Cómo la evita AutoRueda |
|---|---|---|
| Inserción | Datos del cliente y del vehículo en una sola tabla: no se podría registrar un cliente sin vehículo. | `CLIENTE` y `VEHICULO` son tablas separadas. |
| Borrado | Datos del proveedor dentro de cada compra: al borrar su única compra se perderían su NIT y razón social. | `PROVEEDOR` es una tabla aparte y `fk_compra_proveedor` es `RESTRICT`. |
| Modificación | Guardar `nombre` del repuesto en cada línea de orden: renombrarlo obligaría a actualizar muchas filas y podrían quedar versiones distintas. | El nombre vive solo en `REPUESTO`; las líneas guardan `id_repuesto`. |
| Modificación | Guardar `fecha_vencimiento` en `GARANTIA`: cambiar `dias_cobertura` sin actualizarla dejaría datos inconsistentes. | No se almacena; se calcula en `v_garantia_vigencia`. |
| Modificación | Guardar `total` en `COMPRA`: cambiar una línea dejaría el total desactualizado. | No se almacena; se calcula en `v_compra_total`. |
| Inserción | Una sola tabla para vehículos con las columnas de bicicleta y de moto: cada fila tendría muchas columnas nulas. | Subtipos en `BICICLETA` y `MOTOCICLETA`, cada uno con sus propios atributos. |

## 6. Cómo se obtienen los atributos derivados (vistas)

```sql
-- Total de cada compra
CREATE VIEW v_compra_total AS
SELECT c.id_compra, SUM(d.cantidad * d.costo_unitario) AS total
FROM compra c
LEFT JOIN detalle_compra d ON d.id_compra = c.id_compra
GROUP BY c.id_compra;

-- Vencimiento de cada garantía
CREATE VIEW v_garantia_vigencia AS
SELECT id_garantia, id_orden, fecha_inicio, dias_cobertura,
       fecha_inicio + dias_cobertura AS fecha_vencimiento
FROM garantia;
```

## 7. Resumen

| Tabla | Forma normal alcanzada | Observación |
|---|---|---|
| CLIENTE | BCNF | — |
| VEHICULO | BCNF | `tipo` como discriminador (redundancia deliberada) |
| BICICLETA / MOTOCICLETA | BCNF | PK = FK a `VEHICULO`; `tipo` repetido para la FK compuesta |
| MECANICO | BCNF | — |
| CITA | BCNF | clave candidata de negocio garantizada por el trigger de no solapamiento |
| ORDEN_SERVICIO | BCNF | `estado` repite el último historial (excepción justificada) |
| REPUESTO | BCNF | — |
| DETALLE_ORDEN_REPUESTO | BCNF | precio histórico (excepción justificada) |
| PROVEEDOR | BCNF | `nit` como clave candidata |
| COMPRA | BCNF | `total` derivado, calculado con vista |
| DETALLE_COMPRA | BCNF | — |
| GARANTIA | BCNF | `fecha_vencimiento` derivado: guardarlo violaría la 3FN, se calcula con vista |
| HISTORIAL_ESTADO | BCNF | `estado_anterior` deducible (documentado) |
| ALERTAS_STOCK | BCNF | `stock_registrado` histórico (excepción justificada) |

**Conclusión:** las 15 tablas quedan en BCNF. Las redundancias que se mantienen son deliberadas y están justificadas arriba. Los dos atributos derivados del diagrama no se almacenan.

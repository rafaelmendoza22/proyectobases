# 05. Diccionario de Datos — AutoRueda Taller Técnico

> Diccionario de las **15 tablas implementadas** en las migraciones 001 a 006 (PostgreSQL 18; la guía pide 16 o superior). Sustituye al diccionario inicial de la Entrega 1.
>
> - Todas las columnas son `not null` salvo las marcadas con **Sí** en la columna *Nulo*.
> - Las llaves primarias simples son `integer generated always as identity`: el id nunca se inserta a mano.
> - La columna **Dato personal / medida** marca los datos que identifican a una persona y la medida que los protege. El detalle y la justificación de los privilegios están en `12_seguridad.md`.
> - Todos los datos del proyecto son ficticios.

## Índice

1. [cliente](#cliente) · 2. [vehiculo](#vehiculo) · 3. [bicicleta](#bicicleta) · 4. [motocicleta](#motocicleta) · 5. [mecanico](#mecanico) · 6. [cita](#cita) · 7. [orden_servicio](#orden_servicio) · 8. [repuesto](#repuesto) · 9. [detalle_orden_repuesto](#detalle_orden_repuesto) · 10. [historial_estado](#historial_estado) · 11. [garantia](#garantia) · 12. [alertas_stock](#alertas_stock) · 13. [proveedor](#proveedor) · 14. [compra](#compra) · 15. [detalle_compra](#detalle_compra)

---

## cliente

Persona dueña de uno o varios vehículos.

| Columna | Tipo | Nulo | Descripción de negocio | Dato personal / medida |
|---|---|---|---|---|
| id_cliente | `integer` (PK) | No | Identificador único del cliente. | — |
| nombre | `varchar(120)` | No | Nombre completo del cliente. | **Sí.** Sin acceso para `rol_analista`; no aparece en `v_analisis_ordenes`. |
| telefono | `varchar(20)` | No | Teléfono principal para avisos por WhatsApp o llamada. No es único: una familia puede compartirlo. | **Sí.** Igual que `nombre`. |
| email | `varchar(150)` | Sí | Correo del cliente, si tiene. | **Sí.** Igual que `nombre`. |
| direccion | `varchar(200)` | Sí | Dirección de referencia, opcional. | **Sí.** Igual que `nombre`. |

Restricciones: solo la PK.

---

## vehiculo

Supertipo de `bicicleta` y `motocicleta`.

| Columna | Tipo | Nulo | Descripción de negocio | Dato personal / medida |
|---|---|---|---|---|
| id_vehiculo | `integer` (PK) | No | Identificador único del vehículo. | — |
| tipo | `varchar(10)` | No | Discriminador de la especialización: `bicicleta` o `moto`. | — |
| marca | `varchar(60)` | No | Marca del vehículo. | — |
| modelo | `varchar(60)` | Sí | Modelo o línea. | — |
| placa_o_serie | `varchar(30)` | Sí | Placa (motos) o número de serie del cuadro (bicicletas). Puede desconocerse en bicicletas viejas. | **Indirecto:** identifica al propietario. Sin acceso para `rol_analista`; no aparece en `v_analisis_ordenes`. |
| anio | `smallint` | Sí | Año del vehículo, si se conoce. | — |
| id_cliente | `integer` (FK) | No | Dueño del vehículo. FK → `cliente` (restrict). | — |

Restricciones: `ck_vehiculo_tipo` (`bicicleta` o `moto`); `ck_vehiculo_anio` (≥ 1900); `uq_vehiculo_placa_serie`; `uq_vehiculo_id_tipo` (`id_vehiculo`, `tipo`), que permite la llave foránea compuesta de los subtipos.

---

## bicicleta

Subtipo de `vehiculo`.

| Columna | Tipo | Nulo | Descripción de negocio | Dato personal / medida |
|---|---|---|---|---|
| id_vehiculo | `integer` (PK, FK) | No | Vehículo al que corresponde. | — |
| tipo | `varchar(10)` | No | Siempre `bicicleta` (valor por defecto). Va en la FK compuesta para garantizar que el vehículo sea realmente una bicicleta. | — |
| tipo_bicicleta | `varchar(30)` | No | Clase de bicicleta (ruta, montaña, urbana, etc.). | — |
| num_cambios | `smallint` | No | Número de cambios (velocidades). | — |
| tipo_frenos | `varchar(30)` | No | Sistema de frenos (disco, V-brake, etc.). | — |

Restricciones: `fk_bicicleta_vehiculo` (`id_vehiculo`, `tipo`) → `vehiculo` (cascade); `ck_bicicleta_tipo`; `ck_bicicleta_cambios` (≥ 1).

---

## motocicleta

Subtipo de `vehiculo`.

| Columna | Tipo | Nulo | Descripción de negocio | Dato personal / medida |
|---|---|---|---|---|
| id_vehiculo | `integer` (PK, FK) | No | Vehículo al que corresponde. | — |
| tipo | `varchar(10)` | No | Siempre `moto` (valor por defecto). Va en la FK compuesta. | — |
| cilindraje | `smallint` | No | Cilindrada en centímetros cúbicos. | — |
| num_motor | `varchar(30)` | No | Número de motor; identifica la unidad. | — |
| tipo_combustible | `varchar(20)` | No | Combustible que usa (gasolina, eléctrica, etc.). | — |

Restricciones: `fk_motocicleta_vehiculo` (`id_vehiculo`, `tipo`) → `vehiculo` (cascade); `ck_motocicleta_tipo`; `ck_motocicleta_cilindraje` (> 0); `uq_motocicleta_num_motor`.

---

## mecanico

| Columna | Tipo | Nulo | Descripción de negocio | Dato personal / medida |
|---|---|---|---|---|
| id_mecanico | `integer` (PK) | No | Identificador único del mecánico. | — |
| nombre | `varchar(120)` | No | Nombre completo. | **Sí.** Sin acceso para `rol_analista`; la vista de análisis solo muestra la especialidad, no el nombre. |
| especialidad | `varchar(60)` | Sí | `bicicletas`, `motos` o `ambos`. Sirve para asignar órdenes. | — |
| telefono | `varchar(20)` | Sí | Contacto interno. | **Sí.** Igual que `nombre`. |
| activo | `boolean` | No | Si sigue trabajando en el taller (por defecto `true`). Permite dar de baja sin borrar su historial. | — |

Restricciones: `ck_mecanico_especialidad`.

---

## cita

| Columna | Tipo | Nulo | Descripción de negocio | Dato personal / medida |
|---|---|---|---|---|
| id_cita | `integer` (PK) | No | Identificador único de la cita. | — |
| fecha | `date` | No | Día de la cita. Inicio y fin son el mismo día (S-07). | — |
| hora_inicio | `time` | No | Hora de inicio. | — |
| hora_fin | `time` | No | Hora de fin; debe ser mayor que `hora_inicio`. | — |
| motivo | `varchar(200)` | Sí | Razón breve de la cita (ej.: "revisión de frenos"). | — |
| id_mecanico | `integer` (FK) | No | Mecánico asignado. FK → `mecanico` (restrict). | — |
| id_vehiculo | `integer` (FK) | No | Vehículo de la cita. FK → `vehiculo` (restrict). | — |

Restricciones: `ck_cita_horas` (`hora_fin > hora_inicio`). **No hay restricción declarativa contra solapes:** un mismo mecánico no puede tener dos citas cruzadas el mismo día, y esa regla la valida el trigger `trg_cita_sin_solape` (migración 008).

---

## orden_servicio

| Columna | Tipo | Nulo | Descripción de negocio | Dato personal / medida |
|---|---|---|---|---|
| id_orden | `integer` (PK) | No | Identificador único de la orden. | — |
| fecha_recepcion | `timestamp` | No | Cuándo se recibió el vehículo y se abrió la orden (por defecto `now()`). | — |
| fecha_entrega | `timestamp` | Sí | Cuándo se entregó al cliente. Solo existe si el estado es `entregado`. | — |
| estado | `varchar(15)` | No | Estado actual: `recibido`, `en_reparacion`, `listo` o `entregado` (por defecto `recibido`). Repite el último registro de `historial_estado`; lo mantiene el trigger `trg_orden_historial`. | — |
| id_vehiculo | `integer` (FK) | No | Vehículo atendido. FK → `vehiculo` (restrict). | — |
| id_mecanico | `integer` (FK) | No | Mecánico responsable (S-02: toda orden tiene uno). FK → `mecanico` (restrict). | — |
| id_cita | `integer` (FK) | Sí | Cita que originó la orden, si la hubo (S-03: el cliente puede llegar sin cita). FK → `cita` (set null). | — |
| mano_de_obra | `numeric(10,2)` | No | Valor cobrado por la mano de obra del mecánico (por defecto 0; migración `010`). No es un dato derivado: lo decide el mecánico, por eso se guarda en lugar de calcularse. El total de la factura (mano de obra + repuestos) se calcula con `fn_total_factura`, no se guarda. | — |

Restricciones: `ck_orden_estado`; `ck_orden_fechas`; `ck_orden_entrega_coherente` (hay `fecha_entrega` si y solo si el estado es `entregado`); `uq_orden_cita` (una cita origina como máximo una orden); `ck_orden_mano_de_obra` (`mano_de_obra >= 0`).

---

## repuesto

| Columna | Tipo | Nulo | Descripción de negocio | Dato personal / medida |
|---|---|---|---|---|
| id_repuesto | `integer` (PK) | No | Identificador único del repuesto. | — |
| nombre | `varchar(120)` | No | Nombre comercial (ej.: "pastillas de freno delanteras"). | — |
| descripcion | `varchar(250)` | Sí | Detalle adicional (compatibilidad, marca). | — |
| stock_actual | `integer` | No | Unidades disponibles (por defecto 0). Nunca negativo (S-05). | — |
| stock_minimo | `integer` | No | Umbral bajo el cual debe generarse alerta (por defecto 0). | — |
| precio_unitario | `numeric(10,2)` | No | Precio de venta vigente. Puede cambiar con el tiempo sin afectar órdenes ya cobradas. | — |

Restricciones: `uq_repuesto_nombre`; `ck_repuesto_stock_no_negativo`, `ck_repuesto_stock_minimo` y `ck_repuesto_precio` (todos ≥ 0).

---

## detalle_orden_repuesto

Resuelve la relación M:N *Utiliza* entre orden y repuesto.

| Columna | Tipo | Nulo | Descripción de negocio | Dato personal / medida |
|---|---|---|---|---|
| id_orden | `integer` (PK, FK) | No | Orden donde se usó el repuesto. FK → `orden_servicio` (cascade). | — |
| id_repuesto | `integer` (PK, FK) | No | Repuesto usado. FK → `repuesto` (restrict). | — |
| cantidad | `integer` | No | Unidades usadas en esa orden. | — |
| precio_unitario_aplicado | `numeric(10,2)` | No | Precio **congelado** al usar el repuesto (S-06). No cambia si luego cambia `repuesto.precio_unitario`. | — |

Restricciones: PK compuesta (`id_orden`, `id_repuesto`); `ck_detalle_orden_cantidad` (> 0); `ck_detalle_orden_precio` (≥ 0).

---

## historial_estado

Registro de cada cambio de estado de una orden.

| Columna | Tipo | Nulo | Descripción de negocio | Dato personal / medida |
|---|---|---|---|---|
| id_historial | `integer` (PK) | No | Identificador único del registro. | — |
| id_orden | `integer` (FK) | No | Orden cuyo estado cambió. FK → `orden_servicio` (cascade). | — |
| id_mecanico | `integer` (FK) | Sí | Mecánico asociado al cambio. FK → `mecanico` (set null): si se borra el mecánico, el historial se conserva. | — |
| estado_anterior | `varchar(15)` | Sí | Estado antes del cambio. Nulo en el primer registro de la orden. | — |
| estado_nuevo | `varchar(15)` | No | Estado después del cambio. | — |
| fecha_cambio | `timestamp` | No | Momento del cambio (por defecto `now()`). | — |

Restricciones: `uq_historial_orden_fecha` (`id_orden`, `fecha_cambio`); `ck_historial_estado_nuevo` y `ck_historial_estado_anterior` (los 4 estados); `ck_historial_cambio_real` (anterior distinto de nuevo).

---

## garantia

| Columna | Tipo | Nulo | Descripción de negocio | Dato personal / medida |
|---|---|---|---|---|
| id_garantia | `integer` (PK) | No | Identificador único de la garantía. | — |
| condiciones | `varchar(250)` | No | Texto de las condiciones de la garantía. | — |
| dias_cobertura | `integer` | No | Días que cubre desde `fecha_inicio`. | — |
| fecha_inicio | `date` | No | Día en que empieza la cobertura. | — |
| id_orden | `integer` (FK) | No | Orden que se garantiza. FK → `orden_servicio` (restrict). | — |

Restricciones: `ck_garantia_dias` (> 0). `fecha_vencimiento` **no se guarda** (3FN): se calcula en la vista `v_garantia_vigencia`.

---

## alertas_stock

| Columna | Tipo | Nulo | Descripción de negocio | Dato personal / medida |
|---|---|---|---|---|
| id_alerta | `integer` (PK) | No | Identificador único de la alerta. | — |
| fecha_alerta | `timestamp` | No | Cuándo se generó (por defecto `now()`). | — |
| stock_registrado | `integer` | No | Foto del stock en el momento de la alerta. Es un hecho histórico, distinto de `repuesto.stock_actual`. | — |
| estado | `varchar(10)` | No | `activa` o `atendida` (por defecto `activa`). | — |
| id_repuesto | `integer` (FK) | No | Repuesto en alerta. FK → `repuesto` (cascade). | — |

Restricciones: `ck_alertas_stock_registrado` (≥ 0); `ck_alertas_estado`.

---

## proveedor

| Columna | Tipo | Nulo | Descripción de negocio | Dato personal / medida |
|---|---|---|---|---|
| id_proveedor | `integer` (PK) | No | Identificador único del proveedor. | — |
| nit | `varchar(20)` | No | NIT del proveedor; identifica a la empresa. | — |
| razon_social | `varchar(120)` | No | Nombre legal de la empresa. | — |
| direccion | `varchar(200)` | Sí | Dirección del proveedor. | **Si es contacto de una persona.** Sin acceso para `rol_analista`. |
| telefono | `varchar(20)` | Sí | Teléfono de contacto. | **Si es contacto de una persona.** Igual. |
| correo | `varchar(150)` | Sí | Correo de contacto. | **Si es contacto de una persona.** Igual. |
| activo | `boolean` | No | Si se sigue comprando a este proveedor (por defecto `true`). | — |

Restricciones: `uq_proveedor_nit`.

---

## compra

| Columna | Tipo | Nulo | Descripción de negocio | Dato personal / medida |
|---|---|---|---|---|
| id_compra | `integer` (PK) | No | Identificador único de la compra. | — |
| fecha_compra | `date` | No | Fecha de la compra. | — |
| estado | `varchar(10)` | No | `pendiente`, `recibida` o `cancelada` (por defecto `pendiente`). | — |
| id_proveedor | `integer` (FK) | No | Proveedor al que se compra. FK → `proveedor` (restrict). | — |

Restricciones: `ck_compra_estado`. `total` **no se guarda**: se calcula en la vista `v_compra_total`.

---

## detalle_compra

Resuelve la relación M:N *Incluye* entre compra y repuesto.

| Columna | Tipo | Nulo | Descripción de negocio | Dato personal / medida |
|---|---|---|---|---|
| id_compra | `integer` (PK, FK) | No | Compra a la que pertenece la línea. FK → `compra` (cascade). | — |
| id_repuesto | `integer` (PK, FK) | No | Repuesto comprado. FK → `repuesto` (restrict). | — |
| cantidad | `integer` | No | Unidades compradas. | — |
| costo_unitario | `numeric(10,2)` | No | Costo pagado en esa compra (no es el precio de venta). | — |

Restricciones: PK compuesta (`id_compra`, `id_repuesto`); `ck_detalle_compra_cantidad` (> 0); `ck_detalle_compra_costo` (≥ 0).

---

## Resumen de datos personales

| Tabla | Columnas | Medida |
|---|---|---|
| cliente | nombre, telefono, email, direccion | `rol_analista` sin acceso a la tabla; `v_analisis_ordenes` no las incluye |
| mecanico | nombre, telefono | Igual |
| proveedor | direccion, telefono, correo (si es contacto de una persona) | Igual |
| vehiculo | placa_o_serie (indirecto) | Igual |

Medidas comunes a todo el proyecto: datos 100 % ficticios, ninguna credencial en el repositorio y `rol_aplicacion` sin permisos de definición (`create`, `drop`).

## Cambios frente al diccionario de la Entrega 1

- Se pasó de 7 tablas a **15**: se agregaron `bicicleta`, `motocicleta`, `historial_estado`, `garantia`, `alertas_stock`, `proveedor`, `compra` y `detalle_compra`.
- La columna de correo de `cliente` se llama `email` (en `proveedor` se llama `correo`).
- `orden_servicio.id_mecanico` ahora es **obligatoria** (S-02) con `restrict`; antes era opcional con `set null`.
- La regla de citas solapadas ya no se declara con `EXCLUDE`: la valida el trigger `trg_cita_sin_solape`.
- Los tipos son los de PostgreSQL 18 realmente implementados; las llaves son `generated always as identity` en lugar de `SERIAL`.

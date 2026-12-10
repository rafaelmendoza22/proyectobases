# 14. Documento Final — AutoRueda Taller Técnico

> Documento integrador de la Entrega 3. Reúne el planteamiento, el diseño, las decisiones con su porqué, los límites conocidos y los pasos para reconstruir el sistema desde cero. Los detalles de cada pieza están en los documentos 01 a 13.

## 1. Planteamiento

AutoRueda Taller Técnico es un negocio familiar de Valledupar que repara bicicletas y motocicletas. Llevaba todo en cuadernos, una hoja de Excel y WhatsApp, lo que causaba cinco problemas: inventario desactualizado, órdenes sin trazabilidad, citas que se cruzan, ausencia de historial de repuestos y precios, e imposibilidad de responder preguntas básicas del negocio.

La solución es una base de datos relacional en **PostgreSQL 18** que sea la única fuente de verdad del taller: clientes y vehículos, mecánicos, citas sin solapamientos, órdenes con flujo de estados `recibido → en_reparacion → listo → entregado`, uso de repuestos con descuento de stock, compras a proveedores, garantías y alertas de stock bajo. Quedan fuera la facturación electrónica, la nómina y cualquier interfaz web o móvil. Ver `01_planteamiento.md` y `02_requisitos_y_supuestos.md`.

## 2. Diagrama final

El diagrama EER está en `03_diagrama_eer.jpg`. Muestra la especialización disjunta de `vehiculo` en `bicicleta` y `motocicleta`, las cardinalidades de cada relación y los dos atributos derivados (`total` en compra y `fecha_vencimiento` en garantía) con óvalo punteado, porque no se almacenan.

## 3. Esquema implementado

15 tablas, creadas en las migraciones 001 a 004:

| Grupo | Tablas |
|---|---|
| Clientes y vehículos | `cliente`, `vehiculo`, `bicicleta`, `motocicleta` |
| Operación del taller | `mecanico`, `cita`, `orden_servicio`, `historial_estado`, `garantia` |
| Inventario y compras | `repuesto`, `detalle_orden_repuesto`, `alertas_stock`, `proveedor`, `compra`, `detalle_compra` |

- **17 llaves foráneas** con política de borrado: 9 `restrict` (no se borra lo que tiene historial), 6 `cascade` (detalles y subtipos que no existen sin su padre) y 2 `set null` (`orden_servicio→cita` e `historial_estado→mecanico`).
- **12 índices** (migración 005), entre ellos `idx_orden_activas`, parcial sobre las órdenes no entregadas, y `idx_cita_mecanico`.
- **2 vistas** (migración 006): `v_compra_total` y `v_garantia_vigencia`.
- Todas las restricciones tienen nombre con prefijo (`pk_`, `fk_`, `ck_`, `uq_`). Ver `04_esquema_relacional.md`.

El diccionario completo, con tipo, nulabilidad, significado y marca de dato personal de cada columna, está en `05_diccionario_datos.md`. La auditoría de normalización (todas las tablas en BCNF, con excepciones justificadas) está en `06_normalizacion.md`.

## 4. Decisiones técnicas y su porqué

| Decisión | Por qué |
|---|---|
| Especialización de `vehiculo` con llave foránea compuesta `(id_vehiculo, tipo)` | Evita una tabla única con columnas nulas y garantiza que una fila de `bicicleta` solo apunte a un vehículo de tipo `bicicleta`. El discriminador `tipo` es una redundancia deliberada. |
| `total` de compra y `fecha_vencimiento` de garantía no se almacenan | Guardarlos crea dependencias que violan 3FN y riesgo de inconsistencia. Se calculan en vistas. |
| `precio_unitario_aplicado` en `detalle_orden_repuesto` | El precio de catálogo cambia; lo cobrado en una orden no puede cambiar hacia atrás (S-06). Es un hecho histórico, no una dependencia parcial. |
| `orden_servicio.estado` repite el último estado del historial | Permite consultar el estado actual sin recorrer el historial; un trigger lo mantiene consistente. |
| Regla de citas solapadas con trigger y no con `EXCLUDE` | Un `CHECK` solo ve una fila y no puede compararla con otras. Se eligió un trigger simple, sin la extensión `btree_gist`. |
| El descuento de stock vive en una función y no en un trigger | La semilla grande inserta unas 60 000 líneas sin tocar el stock; un trigger la haría fallar. |
| Políticas de borrado `restrict` en lo que tiene historial | Evita perder trazabilidad de órdenes, citas, garantías y compras. |
| `generated always as identity` en las llaves | El id nunca se inserta a mano; evita duplicados y desajustes de secuencia. |
| Migraciones inmutables, lo nuevo desde la 007 | Una migración aplicada no se edita; así la base se reconstruye igual en cualquier máquina. |
| Roles con privilegios mínimos y una vista para el análisis | `rol_analista` ve solo `v_analisis_ordenes`, sin datos personales; `rol_aplicacion` no puede borrar historial ni cambiar el esquema. |
| Datos 100 % ficticios y sin credenciales | Protege a las personas y evita filtrar secretos en el repositorio. |

**Cambio de alcance:** el planteamiento inicial dejaba fuera el historial detallado de cambios de estado. Se incorporó en la Entrega 2 (`historial_estado`) y la Entrega 3 lo automatiza con un trigger, porque sin él el estado de la orden perdía trazabilidad.

## 5. Funcionalidad avanzada, seguridad y operación

> Resumen de lo construido en las partes A, B y C. El detalle y la justificación de cada pieza están en los documentos 09 a 12.

- **Funciones** (`007_funciones.sql`): `fn_total_orden` calcula el total de una orden y `fn_registrar_uso_repuesto` valida el stock, inserta la línea con el precio congelado y descuenta el stock. Documento `09_funciones_y_transaccion.md`.
- **Transacción:** registrar una orden con varios repuestos es todo-o-nada. Si falta stock, el `rollback` deja la base como estaba; sin transacción quedaría una orden a medias, con repuestos cobrados y stock descontado.
- **Procedimientos** (`012_procedimientos.sql`): `pr_cambiar_estado_orden`, `pr_agendar_cita` y `pr_registrar_compra`, que se ejecutan con `call`, comprueban que exista lo que reciben y fallan con `raise exception` y un mensaje claro. El guion `06_demo_transacciones.sql` tiene tres transacciones (`commit`, `rollback` y `rollback to savepoint`) y `07_demo_procedimientos.sql` muestra los procedimientos fallando. Documento `09_funciones_y_transaccion.md`.
- **Triggers** (`008_triggers.sql`): `trg_cita_sin_solape` (validación) y `trg_orden_historial` (auditoría). Documento `10_triggers.md`.
- **Seguridad** (`009_roles_y_vistas.sql`): `rol_aplicacion`, `rol_analista` y la vista `v_analisis_ordenes`. Documento `12_seguridad.md`.
- **Respaldos** (`operacion/respaldar.bat` y `restaurar.bat`): `pg_dump -Fc` y `pg_restore` sobre una base vacía, con contraseña pedida al ejecutar y restauración probada con conteos iguales. Documento `11_respaldos.md`.

## 6. Límites conocidos

- **Especialización total no garantizada:** el esquema asegura que cada fila de `bicicleta` o `motocicleta` corresponda a un vehículo del tipo correcto (disyunción), pero no que todo vehículo tenga su fila en un subtipo. Una restricción declarativa no puede exigirlo sin complicar la inserción; se deja como regla de la aplicación.
- **Stock fuera de la función:** el stock solo se descuenta de forma controlada si el uso de repuestos pasa por `fn_registrar_uso_repuesto`. Una inserción directa en `detalle_orden_repuesto` no lo descuenta.
- **Sin interfaz ni facturación:** el entregable es el modelo de datos y su lógica de servidor.
- **Datos de ejemplo:** todo es ficticio; no se probó con volumen ni concurrencia reales.

## 7. Reconstrucción desde cero

1. Instalar PostgreSQL 18 y pgAdmin 4.
2. Crear una base vacía (por ejemplo `autorueda`) y abrir el Query Tool sobre ella.
3. Ejecutar en orden las migraciones de `migrations/`: 001 a 004 (tablas), 005 (índices), 006 (vistas), 007 (funciones), 008 (triggers), 009 (roles y vista restringida), 010 y 011 (mano de obra y factura) y 012 (procedimientos).
4. Cargar `seed/01_semilla.sql` (volumen grande, determinista).
5. Ejecutar las demos en orden: `03_demo_funciones_transaccion.sql`, `04_demo_triggers.sql`, `05_demo_seguridad.sql`, `06_demo_transacciones.sql` y `07_demo_procedimientos.sql`. `02_rechazos.sql` muestra los rechazos de las restricciones.
6. Comprobar los conteos por tabla y que las dos vistas devuelven filas.
7. Para respaldar y restaurar, usar los scripts de `operacion/` desde la consola; piden la contraseña al ejecutar.

Los roles pertenecen al servidor, no a la base: la migración 009 está escrita para no fallar si el rol ya existe al reconstruir.

## 8. Estructura del repositorio

```
migrations/       001 a 009
seed/             01 a 05
operacion/        respaldar.bat, restaurar.bat
Documentacion/    01 a 14
README.md
```

## 9. Uso de IA

La declaración de cada integrante está en `13_declaracion_ia.md`.

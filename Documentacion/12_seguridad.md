# 12. Seguridad — AutoRueda Taller Técnico

Archivos de esta parte: `migrations/009_roles_y_vistas.sql`, `seed/05_demo_seguridad.sql` y este documento.

## 1. Principio de diseño

Privilegios mínimos: cada rol recibe solo lo que necesita para su trabajo. Los datos personales no se exponen a quien no los necesita, y el análisis de órdenes se hace sobre una vista que no los contiene.

## 2. Roles

| Rol | Para qué existe | Qué puede hacer |
|---|---|---|
| `rol_aplicacion` | La aplicación del taller | `select`, `insert` y `update` sobre las tablas, uso de las secuencias de los identificadores y ejecución de las funciones y de los procedimientos de la migración 012. `delete` solo sobre `detalle_orden_repuesto` y `detalle_compra`. |
| `rol_analista` | Consultas de análisis | `select` únicamente sobre `v_analisis_ordenes`. |

Ambos roles se crean con `nologin`: no tienen contraseña ni permiten conexión directa. Se usan con `set role` desde un usuario administrador. Así el repositorio no contiene ninguna credencial.

**Qué no puede hacer `rol_aplicacion`:**
- `delete` sobre `orden_servicio`, `historial_estado` y `garantia`. Son historial y compromisos con el cliente, y coincide con las políticas `RESTRICT` del esquema.
- Ninguna sentencia de definición de datos (`create`, `alter`, `drop`).

**Qué no puede hacer `rol_analista`:** leer cualquier tabla, insertar, actualizar, borrar o ejecutar funciones o procedimientos. Se comprobó con `set role rol_analista`: `call pr_agendar_cita(...)` falla con "permiso denegado al procedimiento pr_agendar_cita".

## 3. Vista restringida: `v_analisis_ordenes`

Muestra por cada orden: `id_orden`, `fecha_recepcion`, `fecha_entrega`, `estado`, `tipo` y `marca` del vehículo, `especialidad` del mecánico, `total_repuestos` y `total_factura`.

- **No incluye** nombres, teléfonos, correos ni direcciones, ni la placa o serie del vehículo.
- `total_repuestos` se calcula dentro de la vista como la suma de `cantidad × precio_unitario_aplicado`; vale 0 si la orden no tiene repuestos (`left join` con `coalesce`). `total_factura` le suma `orden_servicio.mano_de_obra` (migración 010). Ninguno de los dos llama a funciones de otra parte; ambos se calculan en línea dentro de la vista (migración 011).
- Es una muestra de que un rol puede trabajar con información útil del negocio sin tocar los datos de las personas.

## 4. Datos personales y medida de protección

| Tabla | Columna | Tipo de dato | Medida de protección |
|---|---|---|---|
| `cliente` | `nombre` | Identificador directo | Solo `rol_aplicacion` puede leerla. `rol_analista` no tiene permiso sobre la tabla y la vista no la incluye. |
| `cliente` | `telefono` | Contacto | Igual que `nombre`. |
| `cliente` | `email` | Contacto | Igual que `nombre`. |
| `cliente` | `direccion` | Contacto y ubicación | Igual que `nombre`. |
| `mecanico` | `nombre` | Identificador directo | Solo `rol_aplicacion`. La vista solo muestra la `especialidad`. |
| `mecanico` | `telefono` | Contacto | Igual que `nombre`. |
| `proveedor` | `telefono`, `correo`, `direccion` | Contacto (de persona natural, si el proveedor lo es) | Solo `rol_aplicacion`. `rol_analista` no tiene permiso sobre la tabla. |
| `vehiculo` | `placa_o_serie` | Identificador indirecto: junto con el cliente identifica a su dueño | Solo `rol_aplicacion`. La vista muestra el tipo y la marca, no la placa. |

Medidas comunes a todas:
- Todos los datos del repositorio y de las semillas son ficticios.
- No se guardan credenciales en scripts ni documentos.
- La protección es por **control de acceso**: no se cifran las columnas.

## 5. Cómo se verifica

`seed/05_demo_seguridad.sql` ejecuta las pruebas con `set role` y muestra los resultados como avisos en la pestaña Mensajes de pgAdmin:

1. Con `rol_analista`: la vista devuelve las órdenes; leer `cliente` o `mecanico` da `permission denied`; borrar en `orden_servicio` da `permission denied`.
2. Con `rol_aplicacion`: puede leer `cliente` y actualizar `repuesto`; borrar en `orden_servicio`, `historial_estado` y `garantia` da `permission denied`.
3. Termina con `reset role` y muestra el usuario actual.

Las pruebas usan `id = -1` en los `delete` y el `update` para no modificar datos: el permiso se verifica antes de buscar las filas.

## 6. Decisiones y límites

- **Roles a nivel de servidor:** los roles pertenecen al servidor y no a una base de datos. Por eso `009` pregunta si el rol existe antes de crearlo, y se puede ejecutar más de una vez sin fallar.
- **Funciones:** por defecto cualquier rol puede ejecutar una función nueva. `009` revoca ese permiso al público y lo concede solo a `rol_aplicacion`, para que `rol_analista` no pueda usar las funciones que modifican datos (como `fn_registrar_uso_repuesto`). Como solo afecta a las funciones que ya existen, **`009` debe ejecutarse después de `007` y `008`**.
- **Cifrado y conexión:** no se cifran las columnas ni se configura el acceso por contraseña; son medidas que corresponden a la instalación del servidor y no al esquema.
- **Roles con inicio de sesión:** si la aplicación necesitara conectarse, se crearía un usuario con contraseña fuera del repositorio y se le asignaría `rol_aplicacion`.

## 7. Orden de ejecución

`001`–`006` → `007` (funciones) → `008` (triggers) → `009` (roles y vista) → `010`–`011` (mano de obra) → `012` (procedimientos, que conceden su propio permiso a `rol_aplicacion`) → semillas `01` y `02` → demos `03` a `07`.

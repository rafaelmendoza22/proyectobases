# 11. Respaldos — AutoRueda Taller Técnico

Archivos de esta parte: `operacion/respaldar.bat` y `operacion/restaurar.bat`. Parte B.

## 1. Objetivo

Poder generar una copia puntual de la base `autorueda` y, si hace falta, recuperarla, sin dos riesgos típicos de este tipo de scripts: que una contraseña quede escrita en un archivo del repositorio, o que una restauración sobrescriba por accidente la base de trabajo real. Ambos scripts se ejecutan con `cmd.exe` en Windows, contra PostgreSQL 18.

## 2. Formato `pg_dump -Fc`

`respaldar.bat` llama a `pg_dump` con `-Fc` (formato personalizado/*custom*), no texto plano ni SQL plano. Esto significa:

- El archivo resultante es binario y comprimido, no un script `.sql` legible.
- Solo se puede leer o restaurar con `pg_restore` (no con `psql -f`).
- Permite inspeccionar el contenido del respaldo sin restaurar nada, con `pg_restore --list`; `restaurar.bat` usa exactamente esto para validar el archivo antes de tocar cualquier base de datos.

## 3. Ubicación de los archivos `.backup`

`respaldar.bat` guarda cada respaldo en `operacion/respaldos/`, una subcarpeta relativa a la ubicación del propio script (`%~dp0`), no a la carpeta desde donde se lo ejecute. La crea automáticamente si no existe. El nombre de cada archivo sigue el patrón:

```
autorueda_<yyyyMMdd_HHmmss>.backup
```

con la fecha y hora en que se generó (por ejemplo `autorueda_20261203_043703.backup`). Como el nombre incluye la hora hasta el segundo, el script primero comprueba si ya existe un archivo con ese nombre exacto y, si lo encuentra, se detiene sin sobrescribirlo.

## 4. Funcionamiento de `respaldar.bat`

1. Verifica que `pg_dump.exe` exista en `C:\Program Files\PostgreSQL\18\bin`; si no, se detiene con un mensaje claro.
2. Crea `operacion/respaldos/` si no existe.
3. Genera la marca de fecha/hora (vía `Get-Date -Format yyyyMMdd_HHmmss` en PowerShell, para no depender del formato regional de `%date%`/`%time%` de Windows) y construye el nombre del archivo.
4. Si ese nombre ya existe, se detiene sin sobrescribir.
5. Pide la contraseña del usuario de PostgreSQL de forma interactiva y oculta (`Read-Host -AsSecureString`, igual que los scripts `.ps1` del proyecto) y la pasa a `pg_dump` solo como variable de entorno `PGPASSWORD` del proceso, nunca como texto en el archivo; la borra apenas termina de usarla, tanto si el respaldo sale bien como si falla.
6. Ejecuta `pg_dump -h localhost -p 5432 -U postgres -d autorueda -Fc -f <archivo>`, capturando el error estándar en un archivo temporal.
7. Verifica el código de salida de `pg_dump`, que el archivo exista y que pese más de 0 bytes. Si algo falla, borra el archivo parcial y muestra el error real de `pg_dump`. Si todo salió bien, informa la ruta final y el tamaño en bytes.

## 5. Funcionamiento de `restaurar.bat`

1. Verifica que `pg_restore.exe` exista en la misma ruta de PostgreSQL 18.
2. Lista, numerados, los archivos `.backup` que haya en `operacion/respaldos/`. Si la carpeta está vacía, se detiene.
3. Pide elegir uno por número; valida que la respuesta sea un número y esté dentro del rango de la lista.
4. **Antes de tocar cualquier base de datos**, valida el archivo elegido con `pg_restore --list`. Si el archivo está dañado o no es un respaldo válido, se detiene y muestra el error real de `pg_restore`.
5. Pide el nombre de la base de datos **destino**, sugiriendo por defecto `autorueda_restore` (no `autorueda`).
6. Muestra una advertencia explícita: los datos que ya existan en la base destino pueden verse afectados o duplicados, y que el script **no crea ni elimina ninguna base de datos** — la base destino debe existir y estar vacía de antemano. Pide escribir `SI` para continuar; cualquier otra respuesta cancela sin cambios.
7. Si la base destino escrita es literalmente `autorueda`, pide una segunda confirmación, más fuerte (`RESTAURAR`), con una advertencia adicional de que esa es la base de trabajo real del proyecto.
8. Pide la contraseña de la misma forma oculta que `respaldar.bat`.
9. Ejecuta `pg_restore -h localhost -p 5432 -U postgres -d <base_destino> -1 <archivo>`. El `-1` corre la restauración en una sola transacción: si algo falla a mitad de camino, no queda la base a medio restaurar.
10. Verifica el código de salida y muestra éxito o el error real de `pg_restore`.

## 6. Procedimiento seguro de restauración sobre una base vacía

Ninguno de los dos scripts crea ni elimina bases de datos: es una decisión deliberada para que una restauración nunca pueda destruir `autorueda` por accidente. El procedimiento pensado es:

1. Crear manualmente una base vacía para la prueba, por ejemplo desde pgAdmin 4 o con `psql`:
   ```sql
   create database autorueda_restore;
   ```
2. Ejecutar `restaurar.bat`, elegir el archivo `.backup` deseado y, al pedir la base destino, escribir `autorueda_restore` (o aceptar el valor sugerido).
3. Confirmar con `SI`, ingresar la contraseña cuando se pida.
4. Verificar la restauración (por ejemplo, comparando conteos de filas contra la base original).
5. Cuando ya no se necesite, eliminar la base de prueba manualmente (`drop database autorueda_restore;`); el script no lo hace por sí mismo.

Restaurar directamente sobre `autorueda` solo tiene sentido en un escenario real de pérdida de datos, y por eso ese caso exige la segunda confirmación (`RESTAURAR`) descrita arriba.

## 7. Evidencia real de respaldo y restauración

Se ejecutaron `respaldar.bat` y `restaurar.bat` tal cual, sin modificaciones, siguiendo el procedimiento de la sección 6 (base destino `autorueda_restore`, creada vacía de antemano).

- Respaldo generado: `autorueda_20261208_171633.backup`.
- Conteo de filas, tabla por tabla, `autorueda` (original) vs. `autorueda_restore` (restaurada):

| Tabla | `autorueda` | `autorueda_restore` |
|---|---|---|
| cliente | 2000 | 2000 |
| vehiculo | 3000 | 3000 |
| mecanico | 8 | 8 |
| cita | 5000 | 5000 |
| orden_servicio | 20001 | 20001 |
| detalle_orden_repuesto | 59559 | 59559 |
| repuesto | 300 | 300 |
| historial_estado | 58982 | 58982 |
| garantia | 5338 | 5338 |
| proveedor | 15 | 15 |
| compra | 400 | 400 |
| detalle_compra | 1200 | 1200 |
| alertas_stock | 185 | 185 |

Las 13 tablas quedaron con conteos idénticos. También se confirmó que la restauración preservó la lógica de servidor: las 6 funciones (`fn_*`), los 2 triggers (`trg_cita_sin_solape`, `trg_orden_historial`) y las 3 vistas (`v_analisis_ordenes`, `v_compra_total`, `v_garantia_vigencia`) quedaron presentes en `autorueda_restore`.

## 8. Comandos necesarios

Los comandos que ejecutan los scripts, para referencia o para correrlos a mano si hiciera falta:

```
"C:\Program Files\PostgreSQL\18\bin\pg_dump.exe" -h localhost -p 5432 -U postgres -d autorueda -Fc -f autorueda_<fecha_hora>.backup

"C:\Program Files\PostgreSQL\18\bin\pg_restore.exe" --list autorueda_<fecha_hora>.backup

"C:\Program Files\PostgreSQL\18\bin\pg_restore.exe" -h localhost -p 5432 -U postgres -d autorueda_restore -1 autorueda_<fecha_hora>.backup
```

## 9. Recomendaciones de seguridad

- Ninguno de los dos scripts guarda la contraseña en disco; se pide en cada ejecución y solo vive como variable de entorno del proceso de `pg_dump`/`pg_restore` mientras corre.
- No ejecutar `restaurar.bat` apuntando a `autorueda` salvo que se quiera reemplazar realmente los datos de trabajo; usar siempre una base vacía de prueba primero.
- Los archivos `.backup` son un volcado completo de la base: aunque los datos del proyecto son ficticios, deben tratarse como información sensible y no se suben a un repositorio público. El repositorio no tiene un `.gitignore`; si se agrega uno, conviene excluir `Documentacion/operacion/respaldos/`.
- `pg_dump`/`pg_restore` de PostgreSQL 18 son compatibles entre sí porque ambos scripts usan la misma versión; restaurar un respaldo `-Fc` con una versión de `pg_restore` más antigua que la del `pg_dump` que lo generó no está garantizado.

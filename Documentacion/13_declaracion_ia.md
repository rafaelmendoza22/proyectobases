# 13. Declaración de uso de IA — AutoRueda Taller Técnico

Este documento reúne lo que declaró cada integrante sobre su uso de asistentes de IA en la Entrega 3: para qué lo usó y cómo comprobó el resultado. Lo escribimos siguiendo la política del curso: se puede usar IA si el grupo verifica, entiende y puede defender cada línea, y se declara.

Todos los datos del proyecto son ficticios. No se pegó información personal real en ninguna herramienta externa, y no hay contraseñas ni credenciales en el repositorio.

## Resumen

| Parte | Integrante | Archivos | ¿Se usó IA? | Para qué |
|---|---|---|---|---|
| A. Funciones y transacción | Integrante 1 | `007_funciones.sql`, `03_demo_funciones_transaccion.sql`, `09_funciones_y_transaccion.md` | Sí | Borrador del SQL, de la demo y del documento |
| B. Triggers y respaldos | Jimmy Andrés Huertas Novoa | `008_triggers.sql`, `04_demo_triggers.sql`, `operacion/*.bat`, `10_triggers.md`, `11_respaldos.md` | Sí | Borrador del SQL, de la demo, de los dos scripts de respaldo/restauración y de los documentos; también se usó para auditar los seis archivos al final y corregir lo que encontró |
| C. Seguridad y normalización | Integrante 3 | `009_roles_y_vistas.sql`, `05_demo_seguridad.sql`, `12_seguridad.md`, `06_normalizacion.md` | Sí | Auditoría de normalización, migración 009, demo y documento de seguridad |
| D. Documentación y cierre | Integrante 4 (Jhoan) | `05_diccionario_datos.md`, `13_declaracion_ia.md`, `14_documento_final.md`, `README.md` | Sí | Ver más abajo |

## Parte A — Funciones y transacción

**Uso de IA:** se usó para redactar el borrador de `007_funciones.sql`, de la demo `03_demo_funciones_transaccion.sql` y del documento `09_funciones_y_transaccion.md`, partiendo de las migraciones 001 a 004 y de la semilla del repositorio.

**Cómo se verificó:**
- Se corrieron las migraciones 001 a 007 sobre una base vacía y después el script de demo completo.
- Primera corrida (commit): la orden quedó con sus líneas, `fn_total_orden` coincidió con el cálculo hecho a mano y el stock bajó lo esperado.
- Segunda corrida (rollback): `fn_registrar_uso_repuesto` lanzó la excepción por stock insuficiente y, después del `rollback`, el número de órdenes y el stock de los repuestos quedaron como antes.
- Se comprobó que `fn_total_orden` devuelve 0 en una orden sin líneas.
- Se revisó que los `.sql` estén en minúsculas, sin comentarios, sin comandos de psql y sin credenciales.

## Parte B — Triggers y respaldos

**Uso de IA:** se usó Claude Code, con acceso directo a mi repositorio local y a mi base PostgreSQL 18, para redactar `008_triggers.sql` (trigger de citas sin solape y trigger de historial de estados), la demo `04_demo_triggers.sql`, los scripts `operacion/respaldar.bat` y `operacion/restaurar.bat`, y los documentos `10_triggers.md` y `11_respaldos.md`. Antes de escribir cada archivo, revisó las migraciones `001`–`003`, `007` y `009` ya existentes para usar los nombres reales de tablas y columnas, en vez de inventarlos. Al final de la parte, también se usó para auditar los seis entregables.

**Cómo se verificó:**
- Los dos triggers se probaron con los 6 escenarios pedidos, ejecutados de verdad (no solo revisados) dentro de una transacción con `rollback` sobre la base `autorueda` real: cita solapada con el mismo mecánico → rechazada; cita consecutiva → permitida; mismo horario con otro mecánico → permitida; `update` que genera solape → rechazado; cambio de estado en una orden → el historial sube en exactamente una fila; `update` con el mismo estado → el historial no cambia. Después de la prueba se confirmó que no quedó ningún trigger ni dato de prueba aplicado en la base.
- `respaldar.bat` y `restaurar.bat` se ejecutaron de verdad, tal cual, sin copias ni modificaciones: se generó un respaldo real de `autorueda` en `operacion/respaldos/`, se creó una base vacía (`autorueda_restore`) y se restauró sobre ella. Las 13 tablas quedaron con conteos de filas idénticos a `autorueda`, y las 6 funciones, los 2 triggers y las 3 vistas se preservaron. La evidencia completa, tabla por tabla, está en `11_respaldos.md`. También se probaron antes, por separado, los casos de rechazo: archivo de respaldo corrupto, carpeta vacía, selección fuera de rango o no numérica, y `pg_restore.exe` inexistente.
- En la auditoría final, probando entradas fuera de lo normal (no porque se sospechara de un error, sino como parte de la revisión), se encontró un riesgo real de inyección de comandos en `restaurar.bat`: el nombre de la base de datos destino se usaba sin comillas en la línea de `pg_restore`, y un valor como `autorueda & <otro comando>` escrito en el prompt ejecutaba ese segundo comando. Se reprodujo primero en un script aislado y descartable para confirmar que el riesgo era real antes de tocar el archivo definitivo. Con autorización explícita, se corrigió restringiendo el nombre de la base solo a letras, números y guion bajo, y poniendo comillas en todos los usos de esa variable; la corrección se volvió a probar con entrada normal, con espacios al inicio/fin y con la misma entrada maliciosa original, confirmando que ya no se ejecuta nada adicional.
- Se revisó que los `.sql` estén en minúsculas, sin comentarios ni comandos de psql, y que ninguno de los dos `.bat` guarde contraseñas: ambos la piden de forma interactiva y oculta, y la variable se borra apenas termina de usarse.

## Parte C — Seguridad y normalización

**Uso de IA:** se usó para generar la auditoría de normalización (`06_normalizacion.md`), la migración `009_roles_y_vistas.sql`, la demo de seguridad y el documento `12_seguridad.md`.

**Cómo se verificó:**
- Se ejecutó la migración 009 y la demo en PostgreSQL 18 y todas las pruebas dieron el resultado esperado.
- Se revisó el documento 06 contra el esquema realmente implementado.

## Parte D — Documentación y cierre

**Uso de IA:** se usó para ayudar a redactar y ordenar este documento (`13_declaracion_ia.md`) a partir de las notas de los demás integrantes, y [indicar si también se usó para el diccionario, el documento final o el README].

**Cómo se verificó:**
- Se comparó cada sección de este documento con la nota que entregó su autor, sin agregar nada que no hubiera declarado.
- Se revisó el contenido contra los archivos del repositorio y contra la política de IA de la guía del curso.
- [Indicar cómo se verificó el diccionario: por ejemplo, comparando cada tabla y columna con las migraciones 001 a 004.]

## Cómo nos preparamos para la sustentación

En la sustentación no estará el asistente, estaremos nosotros. Por eso:
- Cada integrante revisó línea por línea lo que la IA le ayudó a producir y puede explicarlo sin apoyo.
- Cada uno puede explicar en una frase qué hacen las otras tres partes.
- La demo se ensaya sobre una base reconstruida con nuestras propias migraciones, en el orden indicado en el README.

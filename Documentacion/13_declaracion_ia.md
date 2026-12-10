# 13. Declaración de uso de IA — AutoRueda Taller Técnico

Este documento reúne lo que declaró cada integrante sobre su uso de asistentes de IA en la Entrega 3: para qué lo usó y cómo comprobó el resultado. Lo escribimos siguiendo la política del curso: se puede usar IA si el grupo verifica, entiende y puede defender cada línea, y se declara.

Todos los datos del proyecto son ficticios. No se pegó información personal real en ninguna herramienta externa, y no hay contraseñas ni credenciales en el repositorio.

## Resumen

| Parte | Integrante | Archivos | ¿Se usó IA? | Para qué |
|---|---|---|---|---|
| A. Funciones y transacción | Kevin Arbey Pinzon Sierra | `007_funciones.sql`, `012_procedimientos.sql`, `03_demo_funciones_transaccion.sql`, `06_demo_transacciones.sql`, `07_demo_procedimientos.sql`, `09_funciones_y_transaccion.md` | Sí | Borrador del SQL, de las demos y del documento |
| B. Triggers y respaldos | Jimmy Andrés Huertas Novoa | `008_triggers.sql`, `04_demo_triggers.sql`, `operacion/*.bat`, `10_triggers.md`, `11_respaldos.md` | Sí | Apoyo en triggers, demo y documentación; mayor asistencia en los scripts de respaldo y restauración; revisión de los entregables |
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

**Ampliación para la guía final (procedimientos y tres transacciones):** se usó un asistente de IA (Claude) para redactar `012_procedimientos.sql` (`pr_cambiar_estado_orden`, `pr_agendar_cita` y `pr_registrar_compra`), los guiones `06_demo_transacciones.sql` y `07_demo_procedimientos.sql` y las secciones nuevas de `09_funciones_y_transaccion.md`.

**Cómo se verificó:**
- Se reconstruyó una base vacía con las migraciones 001 a 012 y la semilla; todo corrió sin errores.
- Se ejecutó `07_demo_procedimientos.sql`: cada `call` falló con el mensaje esperado (la tabla de mensajes del documento 09 es la salida real).
- Se ejecutó `06_demo_transacciones.sql` dos veces seguidas y se revisó qué quedó de cada transacción: la de `commit` dejó todo, la de `rollback` nada y la de `rollback to savepoint` solo lo hecho antes del savepoint más la cita final.
- Se probó con dos sesiones a la vez que `for update` hace esperar a la segunda sesión y que el stock suma bien, y que un `commit` en una transacción abortada termina en `rollback`.
- Se comprobó que `rol_aplicacion` puede ejecutar los procedimientos y `rol_analista` no, y que las demos 03, 03b, 03c, 04 y 05 siguen dando los mismos resultados.

## Parte B — Triggers y respaldos

**Uso de IA:** se utilizó Claude Code como apoyo para la elaboración de los triggers, la demo y la documentación. Para los scripts de respaldo y restauración (`respaldar.bat` y `restaurar.bat`), se solicitó una mayor asistencia, indicando los requisitos establecidos en el proyecto para su desarrollo. También se utilizó como apoyo en la revisión y corrección de los entregables.

**Cómo se verificó:**
- Se ejecutaron los triggers en PostgreSQL 18 para comprobar su funcionamiento en los escenarios solicitados.
- Se probaron los scripts de respaldo y restauración, verificando que la información y los objetos de la base de datos se conservaran correctamente.
- Se revisaron los archivos para comprobar que cumplieran con los requisitos del proyecto.

## Parte C — Seguridad y normalización

**Uso de IA:** se usó para generar la auditoría de normalización (`06_normalizacion.md`), la migración `009_roles_y_vistas.sql`, la demo de seguridad y el documento `12_seguridad.md`.

**Cómo se verificó:**
- Se ejecutó la migración 009 y la demo en PostgreSQL 18 y todas las pruebas dieron el resultado esperado.
- Se revisó el documento 06 contra el esquema realmente implementado.
- Para la guía final se usó un asistente de IA (Claude) para agregar a cada tabla del documento 06 la justificación de 3FN. Al contrastarlo con las migraciones se completaron dos claves candidatas: `nombre` en `repuesto` (`uq_repuesto_nombre`) y `(id_orden, fecha_cambio)` en `historial_estado` (`uq_historial_orden_fecha`). El resultado BCNF no cambió.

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

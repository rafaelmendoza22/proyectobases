# AutoRueda Taller Técnico

Base de datos relacional en **PostgreSQL 18** para un taller de bicicletas y motocicletas de Valledupar: clientes y vehículos, citas sin solapamientos, órdenes de servicio con flujo de estados, inventario de repuestos, compras, garantías, funciones, triggers, roles y respaldos.

Proyecto de Bases de Datos — Ingeniería de Sistemas, Universidad Popular del Cesar. Entrega final .

**Grupo:** Jimmy Huertas, Kevin Pinzon, Cristian Paba, Jhoan Pereira

## Estructura

```
migrations/       001 a 012: esquema, índices, vistas, funciones, triggers, roles y procedimientos
seed/             01 a 07: semilla de datos y demos
operacion/        respaldar.bat y restaurar.bat
Documentacion/    01 a 14: documentación completa
```

## Cómo reconstruir la base

Requisitos: PostgreSQL 18 (la guía pide 16 o superior) y pgAdmin 4.

1. Crear una base vacía y abrir el Query Tool sobre ella.
2. Ejecutar en orden las migraciones de `migrations/`, de la 001 a la 012.
3. Ejecutar `seed/01_semilla.sql`.
4. Ejecutar las demos: `seed/03_demo_funciones_transaccion.sql`, `seed/04_demo_triggers.sql`, `seed/05_demo_seguridad.sql`, `seed/06_demo_transacciones.sql` (tres transacciones: `commit`, `rollback` y `rollback to savepoint`) y `seed/07_demo_procedimientos.sql` (procedimientos fallando). `seed/02_rechazos.sql` muestra los rechazos de las restricciones.

No hay contraseñas en el repositorio: los scripts de `operacion/` las piden al ejecutar y los roles no tienen login. Todos los datos son ficticios.

## Documentación

| # | Documento | Contenido |
|---|---|---|
| 01 | Planteamiento del problema | Contexto, problemas y alcance |
| 02 | Requisitos y supuestos | Reglas de negocio y supuestos S-01 a S-11 |
| 03 | Diagrama EER | Modelo conceptual final |
| 04 | Esquema relacional | Tablas, llaves y políticas de borrado |
| 05 | Diccionario de datos | Las 15 tablas, con datos personales marcados |
| 06 | Normalización | Auditoría hasta BCNF |
| 07 | Banco de consultas | 10 consultas comentadas |
| 08 | Índices | Los 12 índices y su justificación |
| 09 | Funciones, procedimientos y transacciones | Parte A |
| 10 | Triggers | Parte B |
| 11 | Respaldos | Parte B |
| 12 | Seguridad | Parte C |
| 13 | Declaración de uso de IA | Todo el grupo |
| 14 | Documento final | Visión integrada, decisiones y reconstrucción |

Para entender el sistema completo, empezar por `Documentacion/14_documento_final.md`.

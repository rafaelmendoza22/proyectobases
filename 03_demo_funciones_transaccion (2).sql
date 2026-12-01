begin;
update repuesto set stock_actual = 50 where id_repuesto in (281, 282, 283);
update repuesto set stock_actual = 2 where id_repuesto = 284;
commit;

select id_repuesto, stock_actual, precio_unitario
from repuesto
where id_repuesto in (281, 282, 283, 284)
order by id_repuesto;

drop table if exists demo_antes_ordenes;
drop table if exists demo_antes_stock;
create temp table demo_antes_ordenes as
select count(*) as n from orden_servicio;
create temp table demo_antes_stock as
select id_repuesto, stock_actual from repuesto where id_repuesto in (281, 282, 283, 284);

begin;
insert into orden_servicio (id_vehiculo, id_mecanico) values (1, 1);
select fn_registrar_uso_repuesto(currval(pg_get_serial_sequence('orden_servicio', 'id_orden'))::integer, 281, 2);
select fn_registrar_uso_repuesto(currval(pg_get_serial_sequence('orden_servicio', 'id_orden'))::integer, 282, 1);
select fn_registrar_uso_repuesto(currval(pg_get_serial_sequence('orden_servicio', 'id_orden'))::integer, 283, 3);
select fn_total_orden(currval(pg_get_serial_sequence('orden_servicio', 'id_orden'))::integer) as total_orden;
commit;

select o.id_orden, o.estado, d.id_repuesto, d.cantidad, d.precio_unitario_aplicado
from orden_servicio o
join detalle_orden_repuesto d on d.id_orden = o.id_orden
where o.id_orden = (select max(id_orden) from orden_servicio)
order by d.id_repuesto;

select a.id_repuesto, a.stock_actual as stock_antes, r.stock_actual as stock_despues
from demo_antes_stock a
join repuesto r on r.id_repuesto = a.id_repuesto
order by a.id_repuesto;

drop table if exists demo_antes_ordenes;
drop table if exists demo_antes_stock;
create temp table demo_antes_ordenes as
select count(*) as n from orden_servicio;
create temp table demo_antes_stock as
select id_repuesto, stock_actual from repuesto where id_repuesto in (281, 282, 283, 284);

begin;
insert into orden_servicio (id_vehiculo, id_mecanico) values (1, 1);
select fn_registrar_uso_repuesto(currval(pg_get_serial_sequence('orden_servicio', 'id_orden'))::integer, 281, 1);
select fn_registrar_uso_repuesto(currval(pg_get_serial_sequence('orden_servicio', 'id_orden'))::integer, 284, 5);

rollback;

select (select count(*) from orden_servicio) = (select n from demo_antes_ordenes) as ordenes_iguales;

select a.id_repuesto, a.stock_actual as stock_antes, r.stock_actual as stock_despues,
       a.stock_actual = r.stock_actual as stock_igual
from demo_antes_stock a
join repuesto r on r.id_repuesto = a.id_repuesto
order by a.id_repuesto;

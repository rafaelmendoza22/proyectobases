select p.proname, l.lanname
from pg_proc p
join pg_language l on l.oid = p.prolang
where p.proname in ('fn_total_orden', 'fn_registrar_uso_repuesto')
order by p.proname;

select column_name
from information_schema.columns
where table_name = 'orden_servicio'
order by ordinal_position;

select id_orden, fn_total_orden(id_orden) as total
from orden_servicio
order by id_orden desc
limit 2;

select kcu.column_name
from information_schema.table_constraints tc
join information_schema.key_column_usage kcu
  on kcu.constraint_name = tc.constraint_name
where tc.table_name = 'detalle_orden_repuesto'
  and tc.constraint_type = 'PRIMARY KEY'
order by kcu.ordinal_position;

begin;
update repuesto set precio_unitario = precio_unitario * 2 where id_repuesto = 281;
select fn_total_orden((select max(id_orden) from orden_servicio)) as total_tras_subir_precio;
rollback;

select position('for update' in pg_get_functiondef('fn_registrar_uso_repuesto'::regproc)) > 0 as usa_for_update;

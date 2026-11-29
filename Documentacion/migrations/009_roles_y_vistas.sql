create or replace view v_analisis_ordenes as
select o.id_orden, o.fecha_recepcion, o.fecha_entrega, o.estado,
       v.tipo, v.marca, m.especialidad,
       coalesce(sum(d.cantidad * d.precio_unitario_aplicado), 0) as total
from orden_servicio o
join vehiculo v on v.id_vehiculo = o.id_vehiculo
join mecanico m on m.id_mecanico = o.id_mecanico
left join detalle_orden_repuesto d on d.id_orden = o.id_orden
group by o.id_orden, o.fecha_recepcion, o.fecha_entrega, o.estado,
         v.tipo, v.marca, m.especialidad;

do $$
begin
    if not exists (select 1 from pg_roles where rolname = 'rol_aplicacion') then
        create role rol_aplicacion nologin;
    end if;
    if not exists (select 1 from pg_roles where rolname = 'rol_analista') then
        create role rol_analista nologin;
    end if;
end
$$;

grant usage on schema public to rol_aplicacion, rol_analista;

grant select, insert, update on all tables in schema public to rol_aplicacion;
grant usage, select on all sequences in schema public to rol_aplicacion;
grant delete on detalle_orden_repuesto, detalle_compra to rol_aplicacion;

revoke all on all tables in schema public from rol_analista;
grant select on v_analisis_ordenes to rol_analista;

revoke execute on all functions in schema public from public;
grant execute on all functions in schema public to rol_aplicacion;

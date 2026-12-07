select id_orden, mano_de_obra,
       fn_total_orden(id_orden) as total_repuestos,
       fn_total_factura(id_orden) as total_factura
from orden_servicio
where id_orden = (select max(id_orden) from orden_servicio);

begin;
select fn_registrar_mano_de_obra((select max(id_orden) from orden_servicio), 45000);
commit;

select id_orden, mano_de_obra,
       fn_total_orden(id_orden) as total_repuestos,
       fn_total_factura(id_orden) as total_factura
from orden_servicio
where id_orden = (select max(id_orden) from orden_servicio);

select fn_registrar_mano_de_obra((select max(id_orden) from orden_servicio), -1);

alter view v_analisis_ordenes rename column total to total_repuestos;

create or replace view v_analisis_ordenes as
select o.id_orden, o.fecha_recepcion, o.fecha_entrega, o.estado,
       v.tipo, v.marca, m.especialidad,
       coalesce(sum(d.cantidad * d.precio_unitario_aplicado), 0) as total_repuestos,
       coalesce(sum(d.cantidad * d.precio_unitario_aplicado), 0) + o.mano_de_obra as total_factura
from orden_servicio o
join vehiculo v on v.id_vehiculo = o.id_vehiculo
join mecanico m on m.id_mecanico = o.id_mecanico
left join detalle_orden_repuesto d on d.id_orden = o.id_orden
group by o.id_orden, o.fecha_recepcion, o.fecha_entrega, o.estado,
         v.tipo, v.marca, m.especialidad, o.mano_de_obra;

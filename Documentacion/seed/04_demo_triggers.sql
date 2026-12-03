begin;

savepoint sp_setup;
insert into cita (fecha, hora_inicio, hora_fin, id_mecanico, id_vehiculo)
values ('2030-01-15', '08:00', '09:30', 1, 1753);

savepoint sp_caso1;
do $$
begin
    insert into cita (fecha, hora_inicio, hora_fin, id_mecanico, id_vehiculo)
    values ('2030-01-15', '09:00', '10:00', 1, 1753);
    raise notice 'caso1: la cita solapada se inserto (esto no deberia pasar)';
exception when raise_exception then
    raise notice 'caso1: cita solapada con el mismo mecanico rechazada correctamente';
end
$$;
rollback to sp_caso1;

savepoint sp_caso2;
insert into cita (fecha, hora_inicio, hora_fin, id_mecanico, id_vehiculo)
values ('2030-01-15', '09:30', '10:30', 1, 1753);
select 'caso2: cita consecutiva insertada correctamente' as resultado;
rollback to sp_caso2;

savepoint sp_caso3;
insert into cita (fecha, hora_inicio, hora_fin, id_mecanico, id_vehiculo)
values ('2030-01-15', '08:00', '09:30', 4, 1182);
select 'caso3: cita en el mismo horario con otro mecanico insertada correctamente' as resultado;
rollback to sp_caso3;

savepoint sp_caso4;
insert into cita (fecha, hora_inicio, hora_fin, id_mecanico, id_vehiculo)
values ('2030-01-15', '12:00', '13:00', 1, 1753);
do $$
begin
    update cita
    set hora_inicio = '09:00', hora_fin = '09:45'
    where id_cita = currval(pg_get_serial_sequence('cita', 'id_cita'));
    raise notice 'caso4: el update con solapamiento se aplico (esto no deberia pasar)';
exception when raise_exception then
    raise notice 'caso4: update que genera solapamiento rechazado correctamente';
end
$$;
rollback to sp_caso4;

rollback to sp_setup;

savepoint sp_caso5;
select count(*) as historial_antes_caso5 from historial_estado where id_orden = 1;
update orden_servicio set estado = 'listo', fecha_entrega = null where id_orden = 1;
select count(*) as historial_despues_caso5 from historial_estado where id_orden = 1;
select estado_anterior, estado_nuevo
from historial_estado
where id_orden = 1
order by fecha_cambio desc
limit 1;
rollback to sp_caso5;

savepoint sp_caso6;
select count(*) as historial_antes_caso6 from historial_estado where id_orden = 2;
update orden_servicio set estado = 'entregado' where id_orden = 2;
select count(*) as historial_despues_caso6 from historial_estado where id_orden = 2;
rollback to sp_caso6;

rollback;

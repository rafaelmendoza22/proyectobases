delete from cita where id_mecanico = 1 and fecha in ('2030-02-04', '2030-02-05');

select id_repuesto, stock_actual from repuesto where id_repuesto in (290, 291) order by id_repuesto;

begin;
insert into orden_servicio (id_vehiculo, id_mecanico) values (1, 1);
call pr_cambiar_estado_orden(currval(pg_get_serial_sequence('orden_servicio', 'id_orden'))::integer, 'en_reparacion');
call pr_registrar_compra(1, 290, 10, 15000);
commit;

select id_orden, estado from orden_servicio
where id_orden = currval(pg_get_serial_sequence('orden_servicio', 'id_orden'));
select estado_anterior, estado_nuevo from historial_estado
where id_orden = currval(pg_get_serial_sequence('orden_servicio', 'id_orden'));
select id_repuesto, stock_actual from repuesto where id_repuesto = 290;

begin;
call pr_agendar_cita(1, 1, '2030-02-04', '08:00', '09:00', 'revision de frenos');
call pr_cambiar_estado_orden(currval(pg_get_serial_sequence('orden_servicio', 'id_orden'))::integer, 'listo');
select count(*) as citas_dentro from cita where id_mecanico = 1 and fecha = '2030-02-04';
select estado as estado_dentro from orden_servicio
where id_orden = currval(pg_get_serial_sequence('orden_servicio', 'id_orden'));
rollback;

select count(*) as citas_despues from cita where id_mecanico = 1 and fecha = '2030-02-04';
select estado as estado_despues from orden_servicio
where id_orden = currval(pg_get_serial_sequence('orden_servicio', 'id_orden'));
select count(*) as historial_despues from historial_estado
where id_orden = currval(pg_get_serial_sequence('orden_servicio', 'id_orden'));

begin;
call pr_registrar_compra(2, 291, 5, 8000);
savepoint sp_citas;
call pr_agendar_cita(1, 1, '2030-02-05', '08:00', '09:00', 'mantenimiento general');
call pr_agendar_cita(2, 1, '2030-02-05', '08:30', '09:30', 'cambio de llanta');
select count(*) from cita where id_mecanico = 1 and fecha = '2030-02-05';
rollback to savepoint sp_citas;
call pr_agendar_cita(2, 1, '2030-02-05', '09:00', '10:00', 'cambio de llanta');
commit;

select id_repuesto, stock_actual from repuesto where id_repuesto = 291;
select id_vehiculo, hora_inicio, hora_fin, motivo from cita
where id_mecanico = 1 and fecha = '2030-02-05' order by hora_inicio;

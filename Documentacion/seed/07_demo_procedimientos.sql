call pr_cambiar_estado_orden(999999, 'listo');

call pr_cambiar_estado_orden(1, 'cancelado');

call pr_cambiar_estado_orden(1, 'listo');

call pr_agendar_cita(999999, 1, '2030-03-02', '08:00', '09:00', 'prueba');

call pr_agendar_cita(1753, 8, '2030-03-02', '08:00', '09:00', 'prueba');

call pr_agendar_cita(1753, 4, '2030-03-02', '08:00', '09:00', 'prueba');

call pr_agendar_cita(1753, 2, '2030-03-02', '10:00', '09:00', 'prueba');

call pr_registrar_compra(999999, 290, 5, 1000);

call pr_registrar_compra(1, 999999, 5, 1000);

call pr_registrar_compra(1, 290, 0, 1000);

begin;
insert into orden_servicio (id_vehiculo, id_mecanico) values (1753, 2);
call pr_cambiar_estado_orden(currval(pg_get_serial_sequence('orden_servicio', 'id_orden'))::integer, 'listo');
select estado_anterior, estado_nuevo from historial_estado
where id_orden = currval(pg_get_serial_sequence('orden_servicio', 'id_orden'));
call pr_cambiar_estado_orden(currval(pg_get_serial_sequence('orden_servicio', 'id_orden'))::integer, 'en_reparacion');
rollback;

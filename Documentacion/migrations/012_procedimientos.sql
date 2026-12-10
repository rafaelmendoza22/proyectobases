create or replace procedure pr_cambiar_estado_orden(p_id_orden integer, p_estado_nuevo varchar)
language plpgsql
as $$
declare
    v_estado_actual varchar(15);
    v_flujo varchar[] := array['recibido', 'en_reparacion', 'listo', 'entregado'];
begin
    if p_estado_nuevo is null or not (p_estado_nuevo = any (v_flujo)) then
        raise exception 'el estado % no es valido; use recibido, en_reparacion, listo o entregado', p_estado_nuevo;
    end if;

    select estado into v_estado_actual
    from orden_servicio
    where id_orden = p_id_orden
    for update;

    if not found then
        raise exception 'la orden % no existe', p_id_orden;
    end if;

    if v_estado_actual = 'entregado' then
        raise exception 'la orden % ya fue entregada y no puede cambiar de estado', p_id_orden;
    end if;

    if array_position(v_flujo, p_estado_nuevo) <= array_position(v_flujo, v_estado_actual) then
        raise exception 'la orden % esta en estado % y no puede pasar a %; el flujo es recibido, en_reparacion, listo, entregado',
            p_id_orden, v_estado_actual, p_estado_nuevo;
    end if;

    update orden_servicio
    set estado = p_estado_nuevo,
        fecha_entrega = case when p_estado_nuevo = 'entregado'
                             then greatest(current_timestamp::timestamp, fecha_recepcion)
                             else null end
    where id_orden = p_id_orden;
end;
$$;

create or replace procedure pr_agendar_cita(
    p_id_vehiculo integer,
    p_id_mecanico integer,
    p_fecha date,
    p_hora_inicio time,
    p_hora_fin time,
    p_motivo varchar default null
)
language plpgsql
as $$
declare
    v_tipo_vehiculo varchar(10);
    v_especialidad varchar(60);
    v_activo boolean;
begin
    select tipo into v_tipo_vehiculo
    from vehiculo
    where id_vehiculo = p_id_vehiculo;

    if not found then
        raise exception 'el vehiculo % no existe', p_id_vehiculo;
    end if;

    select especialidad, activo into v_especialidad, v_activo
    from mecanico
    where id_mecanico = p_id_mecanico;

    if not found then
        raise exception 'el mecanico % no existe', p_id_mecanico;
    end if;

    if not v_activo then
        raise exception 'el mecanico % esta inactivo y no puede recibir citas', p_id_mecanico;
    end if;

    if (v_tipo_vehiculo = 'bicicleta' and v_especialidad = 'motos')
       or (v_tipo_vehiculo = 'moto' and v_especialidad = 'bicicletas') then
        raise exception 'el mecanico % es de %, no puede atender un vehiculo de tipo %',
            p_id_mecanico, v_especialidad, v_tipo_vehiculo;
    end if;

    if p_fecha is null or p_hora_inicio is null or p_hora_fin is null then
        raise exception 'la fecha y las horas de la cita son obligatorias';
    end if;

    if p_hora_fin <= p_hora_inicio then
        raise exception 'la hora de fin (%) debe ser posterior a la hora de inicio (%)', p_hora_fin, p_hora_inicio;
    end if;

    insert into cita (fecha, hora_inicio, hora_fin, motivo, id_mecanico, id_vehiculo)
    values (p_fecha, p_hora_inicio, p_hora_fin, p_motivo, p_id_mecanico, p_id_vehiculo);
end;
$$;

create or replace procedure pr_registrar_compra(
    p_id_proveedor integer,
    p_id_repuesto integer,
    p_cantidad integer,
    p_costo_unitario numeric
)
language plpgsql
as $$
declare
    v_activo boolean;
    v_id_compra integer;
begin
    if p_cantidad is null or p_cantidad <= 0 then
        raise exception 'la cantidad comprada debe ser mayor que cero (recibido: %)', p_cantidad;
    end if;

    if p_costo_unitario is null or p_costo_unitario < 0 then
        raise exception 'el costo unitario no puede ser negativo (recibido: %)', p_costo_unitario;
    end if;

    select activo into v_activo
    from proveedor
    where id_proveedor = p_id_proveedor;

    if not found then
        raise exception 'el proveedor % no existe', p_id_proveedor;
    end if;

    if not v_activo then
        raise exception 'el proveedor % esta inactivo y no se le pueden registrar compras', p_id_proveedor;
    end if;

    perform 1
    from repuesto
    where id_repuesto = p_id_repuesto
    for update;

    if not found then
        raise exception 'el repuesto % no existe', p_id_repuesto;
    end if;

    insert into compra (fecha_compra, estado, id_proveedor)
    values (current_date, 'recibida', p_id_proveedor)
    returning id_compra into v_id_compra;

    insert into detalle_compra (id_compra, id_repuesto, cantidad, costo_unitario)
    values (v_id_compra, p_id_repuesto, p_cantidad, p_costo_unitario);

    update repuesto
    set stock_actual = stock_actual + p_cantidad
    where id_repuesto = p_id_repuesto;
end;
$$;

revoke execute on procedure pr_cambiar_estado_orden(integer, varchar) from public;
revoke execute on procedure pr_agendar_cita(integer, integer, date, time, time, varchar) from public;
revoke execute on procedure pr_registrar_compra(integer, integer, integer, numeric) from public;
grant execute on procedure pr_cambiar_estado_orden(integer, varchar) to rol_aplicacion;
grant execute on procedure pr_agendar_cita(integer, integer, date, time, time, varchar) to rol_aplicacion;
grant execute on procedure pr_registrar_compra(integer, integer, integer, numeric) to rol_aplicacion;

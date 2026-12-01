create or replace function fn_total_orden(p_id_orden integer)
returns numeric
language sql
stable
as $$
    select coalesce(sum(cantidad * precio_unitario_aplicado), 0)
    from detalle_orden_repuesto
    where id_orden = p_id_orden;
$$;

create or replace function fn_registrar_uso_repuesto(
    p_id_orden integer,
    p_id_repuesto integer,
    p_cantidad integer
)
returns void
language plpgsql
as $$
declare
    v_stock integer;
    v_precio numeric(10,2);
begin
    if p_cantidad is null or p_cantidad <= 0 then
        raise exception 'la cantidad debe ser mayor que cero (recibido: %)', p_cantidad;
    end if;

    if not exists (select 1 from orden_servicio where id_orden = p_id_orden) then
        raise exception 'la orden % no existe', p_id_orden;
    end if;

    select stock_actual, precio_unitario
    into v_stock, v_precio
    from repuesto
    where id_repuesto = p_id_repuesto
    for update;

    if not found then
        raise exception 'el repuesto % no existe', p_id_repuesto;
    end if;

    if v_stock < p_cantidad then
        raise exception 'stock insuficiente del repuesto %: disponible %, solicitado %',
            p_id_repuesto, v_stock, p_cantidad;
    end if;

    insert into detalle_orden_repuesto (id_orden, id_repuesto, cantidad, precio_unitario_aplicado)
    values (p_id_orden, p_id_repuesto, p_cantidad, v_precio);

    update repuesto
    set stock_actual = stock_actual - p_cantidad
    where id_repuesto = p_id_repuesto;
end;
$$;

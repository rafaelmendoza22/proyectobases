alter table orden_servicio
    add column if not exists mano_de_obra numeric(10,2) not null default 0
    constraint ck_orden_mano_de_obra check (mano_de_obra >= 0);

create or replace function fn_total_factura(p_id_orden integer)
returns numeric
language sql
stable
as $$
    select coalesce((select mano_de_obra from orden_servicio where id_orden = p_id_orden), 0)
           + fn_total_orden(p_id_orden);
$$;

create or replace function fn_registrar_mano_de_obra(p_id_orden integer, p_valor numeric)
returns void
language plpgsql
as $$
declare
    v_estado varchar(15);
begin
    if p_valor is null or p_valor < 0 then
        raise exception 'la mano de obra no puede ser negativa (recibido: %)', p_valor;
    end if;

    select estado into v_estado
    from orden_servicio
    where id_orden = p_id_orden
    for update;

    if not found then
        raise exception 'la orden % no existe', p_id_orden;
    end if;

    if v_estado = 'entregado' then
        raise exception 'la orden % ya fue entregada y su factura no se puede modificar', p_id_orden;
    end if;

    update orden_servicio
    set mano_de_obra = p_valor
    where id_orden = p_id_orden;
end;
$$;

revoke execute on function fn_total_factura(integer) from public;
revoke execute on function fn_registrar_mano_de_obra(integer, numeric) from public;
grant execute on function fn_total_factura(integer) to rol_aplicacion;
grant execute on function fn_registrar_mano_de_obra(integer, numeric) to rol_aplicacion;

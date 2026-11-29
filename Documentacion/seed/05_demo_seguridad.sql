reset role;

set role rol_analista;

do $$
declare n integer;
begin
    select count(*) into n from v_analisis_ordenes;
    raise notice 'rol_analista: la vista v_analisis_ordenes devuelve % ordenes', n;
end
$$;

do $$
begin
    perform 1 from cliente limit 1;
    raise notice 'rol_analista: pudo leer cliente (esto no deberia pasar)';
exception when insufficient_privilege then
    raise notice 'rol_analista: permiso denegado sobre cliente (correcto)';
end
$$;

do $$
begin
    perform 1 from mecanico limit 1;
    raise notice 'rol_analista: pudo leer mecanico (esto no deberia pasar)';
exception when insufficient_privilege then
    raise notice 'rol_analista: permiso denegado sobre mecanico (correcto)';
end
$$;

do $$
begin
    delete from orden_servicio where id_orden = -1;
    raise notice 'rol_analista: pudo borrar en orden_servicio (esto no deberia pasar)';
exception when insufficient_privilege then
    raise notice 'rol_analista: permiso denegado para borrar en orden_servicio (correcto)';
end
$$;

reset role;

set role rol_aplicacion;

do $$
declare n integer;
begin
    select count(*) into n from cliente;
    raise notice 'rol_aplicacion: puede leer cliente (% filas)', n;
end
$$;

do $$
begin
    update repuesto set stock_minimo = stock_minimo where id_repuesto = -1;
    raise notice 'rol_aplicacion: puede actualizar repuesto (correcto)';
exception when insufficient_privilege then
    raise notice 'rol_aplicacion: permiso denegado al actualizar repuesto (esto no deberia pasar)';
end
$$;

do $$
begin
    delete from orden_servicio where id_orden = -1;
    raise notice 'rol_aplicacion: pudo borrar en orden_servicio (esto no deberia pasar)';
exception when insufficient_privilege then
    raise notice 'rol_aplicacion: permiso denegado para borrar en orden_servicio (correcto)';
end
$$;

do $$
begin
    delete from historial_estado where id_historial = -1;
    raise notice 'rol_aplicacion: pudo borrar en historial_estado (esto no deberia pasar)';
exception when insufficient_privilege then
    raise notice 'rol_aplicacion: permiso denegado para borrar en historial_estado (correcto)';
end
$$;

do $$
begin
    delete from garantia where id_garantia = -1;
    raise notice 'rol_aplicacion: pudo borrar en garantia (esto no deberia pasar)';
exception when insufficient_privilege then
    raise notice 'rol_aplicacion: permiso denegado para borrar en garantia (correcto)';
end
$$;

reset role;

select current_user as usuario_actual;

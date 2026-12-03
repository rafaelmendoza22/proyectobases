create or replace function fn_validar_cita_sin_solape()
returns trigger
language plpgsql
as $$
begin
    if exists (
        select 1
        from cita
        where id_mecanico = new.id_mecanico
          and fecha = new.fecha
          and id_cita <> new.id_cita
          and new.hora_inicio < hora_fin
          and new.hora_fin > hora_inicio
    ) then
        raise exception 'el mecanico % ya tiene una cita que se cruza el % entre % y %',
            new.id_mecanico, new.fecha, new.hora_inicio, new.hora_fin;
    end if;
    return new;
end;
$$;

create trigger trg_cita_sin_solape
before insert or update on cita
for each row
execute function fn_validar_cita_sin_solape();

create or replace function fn_registrar_historial()
returns trigger
language plpgsql
as $$
begin
    if new.estado is distinct from old.estado then
        insert into historial_estado (id_orden, id_mecanico, estado_anterior, estado_nuevo)
        values (new.id_orden, new.id_mecanico, old.estado, new.estado);
    end if;
    return new;
end;
$$;

create trigger trg_orden_historial
after update of estado on orden_servicio
for each row
execute function fn_registrar_historial();

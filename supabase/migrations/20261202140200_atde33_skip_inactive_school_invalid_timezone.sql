-- ATDE-33-T03: el owner no guarda una zona horaria inexistente (create_operator ya la valida al crear).
create function private.check_operator_timezone()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if not exists (select 1 from pg_catalog.pg_timezone_names z where z.name = new.timezone) then
    raise exception 'invalid timezone: %', new.timezone using errcode = '22023';
  end if;
  return new;
end;
$$;
revoke execute on function private.check_operator_timezone() from public;

create trigger operators_check_timezone_on_update
  before update on public.operators
  for each row
  when (old.timezone is distinct from new.timezone)
  execute function private.check_operator_timezone();

-- Colegio inactivo: su ruta no genera viaje.
create or replace function private.create_trips_for_day(op uuid, day date)
returns int
language sql
set search_path = ''
as $$
  with created as (
    insert into public.trips (operator_id, route_id, vehicle_id, driver_id, service_date)
    select r.operator_id, r.id, v.id, v.default_driver_id, create_trips_for_day.day
    from public.routes r
    join public.vehicles v on v.id = r.vehicle_id and v.active
    join public.schools s on s.id = r.school_id and s.active
    where r.operator_id = op
      and r.active
      and exists (
        select 1 from public.memberships m
        join public.profiles p on p.id = m.profile_id
        where m.profile_id = v.default_driver_id and m.operator_id = op
          and m.role = 'driver' and m.active and p.active
      )
      and private.is_school_day(op, r.school_id, create_trips_for_day.day)
    on conflict (route_id, service_date) do nothing
    returning 1
  )
  select count(*)::int from created;
$$;

-- Empresa con zona horaria inválida (legado) se salta sin tumbar el lote.
create or replace function private.create_daily_trips(as_of timestamptz default now())
returns int
language plpgsql
set search_path = ''
as $$
declare
  o record;
  created int := 0;
begin
  for o in
    select op.id, (as_of at time zone op.timezone)::date as day
    from public.operators op
    where op.active
      and exists (select 1 from pg_catalog.pg_timezone_names z where z.name = op.timezone)
  loop
    created := created + private.create_trips_for_day(o.id, o.day);
    perform private.create_attendance_for_day(o.id, o.day);
  end loop;
  return created;
end;
$$;

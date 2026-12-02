-- ATDE-33-T01: viajes y asistencias del día local de cada empresa. Lo corre postgres vía pg_cron (sin RLS).

-- Día de clases: no hay feriado activo de toda la empresa ni del colegio.
create function private.is_school_day(op uuid, school uuid, day date)
returns boolean
language sql
stable
set search_path = ''
as $$
  select not exists (
    select 1 from public.calendar_days c
    where c.operator_id = op
      and c.day = is_school_day.day
      and c.active
      and (c.school_id is null or c.school_id = school)
  );
$$;
revoke execute on function private.is_school_day(uuid, uuid, date) from public, anon, authenticated;

-- Filtra rutas que el trigger check_trip_driver rechazaría: una ruta rota no tumba el lote.
create function private.create_trips_for_day(op uuid, day date)
returns int
language sql
set search_path = ''
as $$
  with created as (
    insert into public.trips (operator_id, route_id, vehicle_id, driver_id, service_date)
    select r.operator_id, r.id, v.id, v.default_driver_id, create_trips_for_day.day
    from public.routes r
    join public.vehicles v on v.id = r.vehicle_id and v.active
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
revoke execute on function private.create_trips_for_day(uuid, date) from public, anon, authenticated;

-- Solo viajes aún programados; no pisa estados ya registrados.
create function private.create_attendance_for_day(op uuid, day date)
returns int
language sql
set search_path = ''
as $$
  with created as (
    insert into public.attendance (operator_id, trip_id, student_id)
    select t.operator_id, t.id, rs.student_id
    from public.trips t
    join public.route_stops rs on rs.route_id = t.route_id and rs.active
    join public.students s on s.id = rs.student_id and s.active
    where t.operator_id = op
      and t.service_date = create_attendance_for_day.day
      and t.status = 'scheduled'
    on conflict (trip_id, student_id) do nothing
    returning 1
  )
  select count(*)::int from created;
$$;
revoke execute on function private.create_attendance_for_day(uuid, date) from public, anon, authenticated;

-- Por empresa activa, el día local según su zona horaria. Devuelve viajes creados.
create function private.create_daily_trips(as_of timestamptz default now())
returns int
language plpgsql
set search_path = ''
as $$
declare
  o record;
  created int := 0;
begin
  for o in
    select id, (as_of at time zone timezone)::date as day from public.operators where active
  loop
    created := created + private.create_trips_for_day(o.id, o.day);
    perform private.create_attendance_for_day(o.id, o.day);
  end loop;
  return created;
end;
$$;
revoke execute on function private.create_daily_trips(timestamptz) from public, anon, authenticated;

-- ATDE-31-T07: el chofer de hoy ve paradas solo de niños activos en rutas activas (como el padre).
create or replace function private.is_stop_on_my_trip_today(route uuid, student uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.trips t
    join public.routes r on r.id = t.route_id
    join public.attendance a on a.trip_id = t.id
    join public.students s on s.id = a.student_id
    where t.route_id = route
      and a.student_id = student
      and r.active
      and s.active
      and private.is_trip_driver_today(t.id)
  );
$$;

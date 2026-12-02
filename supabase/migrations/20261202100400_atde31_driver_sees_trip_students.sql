-- ATDE-31-T05: el chofer ve los niños y las paradas de su viaje de hoy (pendiente de ATDE-25).
-- security definer: lee attendance y trips sin su RLS (evita recursión students/route_stops <-> attendance).
create function private.is_student_on_my_trip_today(student uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.attendance a
    where a.student_id = student and private.is_trip_driver_today(a.trip_id)
  );
$$;
revoke execute on function private.is_student_on_my_trip_today(uuid) from public, anon;
grant execute on function private.is_student_on_my_trip_today(uuid) to authenticated;

-- Parada del niño en la ruta del viaje de hoy (no sus paradas en otras rutas).
create function private.is_stop_on_my_trip_today(route uuid, student uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.trips t
    join public.attendance a on a.trip_id = t.id
    where t.route_id = route
      and a.student_id = student
      and private.is_trip_driver_today(t.id)
  );
$$;
revoke execute on function private.is_stop_on_my_trip_today(uuid, uuid) from public, anon;
grant execute on function private.is_stop_on_my_trip_today(uuid, uuid) to authenticated;

create policy "chofer ve niños activos de su viaje de hoy" on public.students
  for select to authenticated
  using (active and private.is_student_on_my_trip_today(id));
create policy "chofer ve paradas activas de su viaje de hoy" on public.route_stops
  for select to authenticated
  using (active and private.is_stop_on_my_trip_today(route_id, student_id));

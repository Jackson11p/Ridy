-- ATDE-31-T05: el chofer ve los niños activos y sus paradas activas solo de su viaje de hoy.
-- Empresa A. R1..R4 rutas. T1 R1 hoy D; T2 R2 ayer D; T3 R3 hoy D2; T4 R4 hoy D cancelado.
-- Asistencia: T1 K1, T1 K2 (inactivo), T2 K3, T3 K4, T4 K6. K5 con parada en R1 pero sin asistencia.
-- Paradas: s1 K1 R1, s2 K1 R1 inactiva, s3 K1 R2, s4 K3 R2, s5 K4 R3, s6 K5 R1, s7 K6 R4.
begin;
create extension if not exists pgtap with schema extensions;
select plan(9);

insert into auth.users (id, phone)
select ('00000000-0000-0000-0000-0000000035' || u)::uuid, '5063500000' || n
from (values ('d1', 1), ('d2', 2)) as x (u, n);
insert into public.operators (id, name, country, currency, timezone) values
  ('00000000-0000-0000-0000-00000035aaaa', 'Busetas A', 'CR', 'CRC', 'America/Costa_Rica');
insert into public.memberships (profile_id, operator_id, role)
select ('00000000-0000-0000-0000-0000000035' || p)::uuid, '00000000-0000-0000-0000-00000035aaaa', 'driver'
from (values ('d1'), ('d2')) as m (p);
insert into public.vehicles (id, operator_id, plate, capacity) values
  ('00000000-0000-0000-0000-0000000351a1', '00000000-0000-0000-0000-00000035aaaa', 'VA', 20);
insert into public.schools (id, operator_id, name, location) values
  ('00000000-0000-0000-0000-0000000352a1', '00000000-0000-0000-0000-00000035aaaa', 'Colegio',
   extensions.st_setsrid(extensions.st_makepoint(-84.09, 9.93), 4326)::extensions.geography);
insert into public.routes (id, operator_id, school_id, vehicle_id, shift)
select ('00000000-0000-0000-0000-0000000353a' || n)::uuid, '00000000-0000-0000-0000-00000035aaaa',
  '00000000-0000-0000-0000-0000000352a1', '00000000-0000-0000-0000-0000000351a1', 'am'
from generate_series(1, 4) as n;
insert into public.trips (id, operator_id, route_id, vehicle_id, driver_id, service_date, status)
select ('00000000-0000-0000-0000-0000000354a' || n)::uuid, '00000000-0000-0000-0000-00000035aaaa',
  ('00000000-0000-0000-0000-0000000353a' || n)::uuid, '00000000-0000-0000-0000-0000000351a1',
  ('00000000-0000-0000-0000-0000000035' || d)::uuid,
  private.operator_today('00000000-0000-0000-0000-00000035aaaa') - ago, s::public.trip_status
from (values (1, 'd1', 0, 'in_progress'), (2, 'd1', 1, 'completed'), (3, 'd2', 0, 'scheduled'),
  (4, 'd1', 0, 'cancelled')) as t (n, d, ago, s);
insert into public.students (id, operator_id, school_id, full_name, active)
select ('00000000-0000-0000-0000-0000000355a' || n)::uuid, '00000000-0000-0000-0000-00000035aaaa',
  '00000000-0000-0000-0000-0000000352a1', 'K' || n, n <> 2
from generate_series(1, 6) as n;
insert into public.attendance (operator_id, trip_id, student_id)
select '00000000-0000-0000-0000-00000035aaaa', ('00000000-0000-0000-0000-0000000354a' || t)::uuid,
  ('00000000-0000-0000-0000-0000000355a' || k)::uuid
from (values (1, 1), (1, 2), (2, 3), (3, 4), (4, 6)) as a (t, k);
insert into public.route_stops (id, operator_id, route_id, student_id, location, stop_order, active)
select ('00000000-0000-0000-0000-0000000356a' || n)::uuid, '00000000-0000-0000-0000-00000035aaaa',
  ('00000000-0000-0000-0000-0000000353a' || r)::uuid, ('00000000-0000-0000-0000-0000000355a' || k)::uuid,
  extensions.st_setsrid(extensions.st_makepoint(-84 - n / 100.0, 9.93), 4326)::extensions.geography, n, a
from (values (1, 1, 1, true), (2, 1, 1, false), (3, 2, 1, true), (4, 2, 3, true), (5, 3, 4, true),
  (6, 1, 5, true), (7, 4, 6, true)) as s (n, r, k, a);

-- D: chofer de T1 (hoy)
set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-0000000035d1","role":"authenticated"}';
select results_eq('select id from public.students', $$values ('00000000-0000-0000-0000-0000000355a1'::uuid)$$,
  'chofer ve solo los niños activos de su viaje de hoy');
select results_eq('select id from public.route_stops', $$values ('00000000-0000-0000-0000-0000000356a1'::uuid)$$,
  'chofer ve solo la parada activa de la ruta de su viaje de hoy');
select is_empty($$select 1 from public.route_stops where id = '00000000-0000-0000-0000-0000000356a3'$$,
  'chofer no ve la parada del mismo niño en otra ruta');
update public.students set full_name = 'por chofer';
update public.route_stops set stop_order = 99;
select throws_ok('delete from public.route_stops', '42501', null, 'chofer no borra paradas');
reset role;
select is((select count(*) from public.students where full_name = 'por chofer')
  + (select count(*) from public.route_stops where stop_order = 99), 0::bigint, 'chofer no edita niños ni paradas');

-- D2: chofer de T3 (hoy)
set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-0000000035d2","role":"authenticated"}';
select results_eq('select id from public.students', $$values ('00000000-0000-0000-0000-0000000355a4'::uuid)$$,
  'otro chofer ve solo el niño de su viaje');
select results_eq('select id from public.route_stops', $$values ('00000000-0000-0000-0000-0000000356a5'::uuid)$$,
  'otro chofer ve solo la parada de su viaje');
reset role;

-- D con membresía inactiva: pierde niños y paradas
update public.memberships set active = false where profile_id = '00000000-0000-0000-0000-0000000035d1';
set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-0000000035d1","role":"authenticated"}';
select is_empty('select 1 from public.students', 'chofer inactivo no ve niños');
select is_empty('select 1 from public.route_stops', 'chofer inactivo no ve paradas');
reset role;

select * from finish();
rollback;

-- ATDE-31 adversariales: aislamiento de padres (vínculo/perfil inactivo, hermanos del viaje), chofer reasignado,
-- columnas fijas, FKs cruzadas de buseta y calendar_days por rol.
-- Empresa A: owner a1, staff a2, choferes d1 d2 d3. T1 R1 hoy d1 con K1..K4; T2 R2 hoy d3.
-- Padres: c1 de K1 (activo), c2 de K2 (vínculo inactivo), c3 de K3 (perfil inactivo). K4 sin padre.
-- Empresa B: owner b1, buseta VB.
begin;
create extension if not exists pgtap with schema extensions;
select plan(31);

insert into auth.users (id, phone)
select ('00000000-0000-0000-0000-0000000a31' || u)::uuid, '506390000' || n
from (values ('a1', 10), ('a2', 11), ('d1', 12), ('d2', 13), ('d3', 14), ('c1', 15), ('c2', 16),
  ('c3', 17), ('b1', 18)) as x (u, n);
insert into public.operators (id, name, country, currency, timezone) values
  ('00000000-0000-0000-0000-0000000a3aaa', 'Busetas A', 'CR', 'CRC', 'America/Costa_Rica'),
  ('00000000-0000-0000-0000-0000000a3bbb', 'Busetas B', 'CR', 'CRC', 'America/Costa_Rica');
insert into public.memberships (profile_id, operator_id, role)
select ('00000000-0000-0000-0000-0000000a31' || p)::uuid, ('00000000-0000-0000-0000-0000000a3' || o)::uuid,
  r::public.membership_role
from (values ('a1', 'aaa', 'owner'), ('a2', 'aaa', 'staff'), ('d1', 'aaa', 'driver'), ('d2', 'aaa', 'driver'),
  ('d3', 'aaa', 'driver'), ('b1', 'bbb', 'owner')) as m (p, o, r);
insert into public.vehicles (id, operator_id, plate, capacity) values
  ('00000000-0000-0000-0000-0000000a3101', '00000000-0000-0000-0000-0000000a3aaa', 'VA', 20),
  ('00000000-0000-0000-0000-0000000a3102', '00000000-0000-0000-0000-0000000a3bbb', 'VB', 20);
insert into public.schools (id, operator_id, name, location) values
  ('00000000-0000-0000-0000-0000000a3201', '00000000-0000-0000-0000-0000000a3aaa', 'Colegio',
   extensions.st_setsrid(extensions.st_makepoint(-84.09, 9.93), 4326)::extensions.geography);
insert into public.routes (id, operator_id, school_id, vehicle_id, shift)
select ('00000000-0000-0000-0000-0000000a330' || n)::uuid, '00000000-0000-0000-0000-0000000a3aaa',
  '00000000-0000-0000-0000-0000000a3201', '00000000-0000-0000-0000-0000000a3101', 'am'
from generate_series(1, 3) as n;
insert into public.trips (id, operator_id, route_id, vehicle_id, driver_id, service_date)
select ('00000000-0000-0000-0000-0000000a340' || n)::uuid, '00000000-0000-0000-0000-0000000a3aaa',
  ('00000000-0000-0000-0000-0000000a330' || n)::uuid, '00000000-0000-0000-0000-0000000a3101',
  ('00000000-0000-0000-0000-0000000a31' || d)::uuid, private.operator_today('00000000-0000-0000-0000-0000000a3aaa')
from (values (1, 'd1'), (2, 'd3')) as t (n, d);
insert into public.students (id, operator_id, school_id, full_name)
select ('00000000-0000-0000-0000-0000000a350' || n)::uuid, '00000000-0000-0000-0000-0000000a3aaa',
  '00000000-0000-0000-0000-0000000a3201', 'K' || n
from generate_series(1, 4) as n;
insert into public.guardians (operator_id, student_id, profile_id, relationship, active)
select '00000000-0000-0000-0000-0000000a3aaa', ('00000000-0000-0000-0000-0000000a350' || k)::uuid,
  ('00000000-0000-0000-0000-0000000a31' || p)::uuid, 'mother', a
from (values (1, 'c1', true), (2, 'c2', false), (3, 'c3', true)) as g (k, p, a);
insert into public.attendance (operator_id, trip_id, student_id)
select '00000000-0000-0000-0000-0000000a3aaa', '00000000-0000-0000-0000-0000000a3401',
  ('00000000-0000-0000-0000-0000000a350' || k)::uuid
from generate_series(1, 4) as k;
insert into public.route_stops (id, operator_id, route_id, student_id, location, stop_order)
select ('00000000-0000-0000-0000-0000000a360' || k)::uuid, '00000000-0000-0000-0000-0000000a3aaa',
  '00000000-0000-0000-0000-0000000a3301', ('00000000-0000-0000-0000-0000000a350' || k)::uuid,
  extensions.st_setsrid(extensions.st_makepoint(-84 - k / 100.0, 9.93), 4326)::extensions.geography, k
from generate_series(1, 4) as k;
insert into public.trip_events (operator_id, trip_id, type, student_id) values
  ('00000000-0000-0000-0000-0000000a3aaa', '00000000-0000-0000-0000-0000000a3401', 'started', null),
  ('00000000-0000-0000-0000-0000000a3aaa', '00000000-0000-0000-0000-0000000a3401', 'near_stop',
   '00000000-0000-0000-0000-0000000a3504');
insert into public.calendar_days (operator_id, day) values ('00000000-0000-0000-0000-0000000a3aaa', '2026-12-25');
update public.profiles set active = false where id in ('00000000-0000-0000-0000-0000000a31c3', '00000000-0000-0000-0000-0000000a31d3');

-- c1: padre de K1, en un viaje con K2..K4
set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-0000000a31c1","role":"authenticated"}';
select results_eq('select id from public.trips', $$values ('00000000-0000-0000-0000-0000000a3401'::uuid)$$,
  'padre ve solo el viaje de su hijo');
select results_eq('select student_id from public.attendance',
  $$values ('00000000-0000-0000-0000-0000000a3501'::uuid)$$, 'padre no ve asistencia de compañeros del viaje');
select results_eq('select type::text from public.trip_events', $$values ('started')$$,
  'padre no ve el near_stop de otro niño');
select results_eq('select id from public.students', $$values ('00000000-0000-0000-0000-0000000a3501'::uuid)$$,
  'padre no ve compañeros de viaje (políticas del chofer no filtran de más)');
select results_eq('select id from public.route_stops', $$values ('00000000-0000-0000-0000-0000000a3601'::uuid)$$,
  'padre no ve paradas (casas) de compañeros de viaje');
select is_empty('select 1 from public.calendar_days', 'padre no ve calendar_days');
reset role;

-- c2: vínculo inactivo; c3: perfil inactivo
set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-0000000a31c2","role":"authenticated"}';
select is_empty('select 1 from public.trips', 'vínculo inactivo: no ve viajes');
select is_empty('select 1 from public.trip_events', 'vínculo inactivo: no ve bitácora');
reset role;
set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-0000000a31c3","role":"authenticated"}';
select is_empty('select 1 from public.trips', 'perfil inactivo: no ve viajes');
select is_empty('select 1 from public.attendance', 'perfil inactivo: no ve asistencia');
select is_empty('select 1 from public.trip_events', 'perfil inactivo: no ve bitácora');
reset role;

-- d1: chofer de T1 hoy
set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-0000000a31d1","role":"authenticated"}';
select is((select count(*) from public.students), 4::bigint, 'chofer ve los 4 niños de su viaje');
select is_empty('select 1 from public.calendar_days', 'chofer no ve calendar_days');
select ok(not private.is_stop_on_my_trip_today('00000000-0000-0000-0000-0000000a3302',
  '00000000-0000-0000-0000-0000000a3501'), 'helper de paradas no acepta otra ruta del mismo niño');
reset role;

-- a1: owner A; columnas fijas y FKs cruzadas
set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-0000000a31a1","role":"authenticated"}';
select throws_ok($$insert into public.trips (operator_id, route_id, vehicle_id, driver_id, service_date) values
  ('00000000-0000-0000-0000-0000000a3aaa', '00000000-0000-0000-0000-0000000a3303',
   '00000000-0000-0000-0000-0000000a3102', '00000000-0000-0000-0000-0000000a31d2', '2026-12-03')$$,
  '23503', null, 'buseta de otra empresa no entra al viaje');
select throws_ok($$update public.trips set vehicle_id = '00000000-0000-0000-0000-0000000a3102'
  where id = '00000000-0000-0000-0000-0000000a3401'$$, '23503', null, 'no se cambia a buseta de otra empresa');
select throws_ok($$update public.trips set operator_id = '00000000-0000-0000-0000-0000000a3bbb'$$,
  '42501', null, 'viaje no se mueve de empresa');
select throws_ok($$update public.trips set route_id = '00000000-0000-0000-0000-0000000a3303'$$,
  '42501', null, 'ruta del viaje fija');
select throws_ok($$update public.attendance set trip_id = '00000000-0000-0000-0000-0000000a3402'$$,
  '42501', null, 'viaje de la asistencia fijo');
select throws_ok($$insert into public.trip_events (operator_id, trip_id, type, created_at) values
  ('00000000-0000-0000-0000-0000000a3aaa', '00000000-0000-0000-0000-0000000a3401', 'issue', '2000-01-01')$$,
  '42501', null, 'bitácora no acepta fecha forjada');
select throws_ok($$insert into public.trips (operator_id, route_id, vehicle_id, driver_id, service_date) values
  ('00000000-0000-0000-0000-0000000a3aaa', '00000000-0000-0000-0000-0000000a3303',
   '00000000-0000-0000-0000-0000000a3101', '00000000-0000-0000-0000-0000000a31d3', '2026-12-03')$$,
  '23514', null, 'chofer con perfil inactivo no se asigna');
update public.trips set driver_id = '00000000-0000-0000-0000-0000000a31d2'
  where id = '00000000-0000-0000-0000-0000000a3401';
select throws_ok($$update public.calendar_days set school_id = '00000000-0000-0000-0000-0000000a3201'$$,
  '42501', null, 'colegio del día fijo');
select throws_ok($$update public.calendar_days set operator_id = '00000000-0000-0000-0000-0000000a3bbb'$$,
  '42501', null, 'día no se mueve de empresa');
reset role;

-- chofer reasignado: d1 pierde el viaje, d2 lo gana
set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-0000000a31d1","role":"authenticated"}';
select is_empty('select 1 from public.trips', 'chofer reasignado no ve el viaje');
select is((select count(*) from public.students) + (select count(*) from public.route_stops)
  + (select count(*) from public.attendance), 0::bigint, 'chofer reasignado no ve niños, paradas ni asistencia');
reset role;
set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-0000000a31d2","role":"authenticated"}';
select is((select count(*) from public.route_stops), 4::bigint, 'chofer nuevo ve las paradas del viaje');
reset role;

-- b1: otra empresa y calendar_days
set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-0000000a31b1","role":"authenticated"}';
select is_empty('select 1 from public.calendar_days', 'otra empresa no ve días sin clases');
update public.calendar_days set active = false;
reset role;
select ok((select active from public.calendar_days where operator_id = '00000000-0000-0000-0000-0000000a3aaa'),
  'otra empresa no desactiva días ajenos');

-- anon
set local role anon;
select throws_ok('select 1 from public.calendar_days', '42501', null, 'anon no lee calendar_days');
reset role;
select ok(not has_function_privilege('anon', 'private.is_student_on_my_trip_today(uuid)', 'execute')
  and not has_function_privilege('anon', 'private.is_stop_on_my_trip_today(uuid, uuid)', 'execute')
  and not has_function_privilege('anon', 'private.is_guardian_of_trip(uuid)', 'execute')
  and not has_function_privilege('anon', 'private.is_trip_driver_today(uuid)', 'execute'),
  'anon sin execute en helpers de viaje');
select ok(not has_function_privilege('authenticated', 'private.check_trip_driver()', 'execute'),
  'cliente no llama el trigger del chofer');

select * from finish();
rollback;

-- ATDE-33-T01: viajes y asistencias del día local de cada empresa; idempotente; sin acceso de clientes.
-- as_of 2026-03-10 12:00 UTC = 10-mar 06:00 en Costa Rica (A) y 11-mar 02:00 en Kiritimati (B).
-- Calendario en create-daily-trips-calendar.test.sql; inactivos en create-daily-trips-inactive.test.sql.
begin;
create extension if not exists pgtap with schema extensions;
select plan(15);

insert into auth.users (id, phone) values
  ('00000000-0000-0000-0000-0000000033a1', '50633000001'),
  ('00000000-0000-0000-0000-0000000033b1', '50633000002');
insert into public.operators (id, name, country, currency, timezone) values
  ('00000000-0000-0000-0000-00000033aaaa', 'Busetas A', 'CR', 'CRC', 'America/Costa_Rica'),
  ('00000000-0000-0000-0000-00000033bbbb', 'Busetas B', 'KI', 'AUD', 'Pacific/Kiritimati');
insert into public.memberships (profile_id, operator_id, role) values
  ('00000000-0000-0000-0000-0000000033a1', '00000000-0000-0000-0000-00000033aaaa', 'driver'),
  ('00000000-0000-0000-0000-0000000033b1', '00000000-0000-0000-0000-00000033bbbb', 'driver');
insert into public.vehicles (id, operator_id, plate, capacity, default_driver_id) values
  ('00000000-0000-0000-0000-0000000331a1', '00000000-0000-0000-0000-00000033aaaa', 'VA', 20,
   '00000000-0000-0000-0000-0000000033a1'),
  ('00000000-0000-0000-0000-0000000331b1', '00000000-0000-0000-0000-00000033bbbb', 'VB', 20,
   '00000000-0000-0000-0000-0000000033b1');
insert into public.schools (id, operator_id, name, location)
select ('00000000-0000-0000-0000-0000000332' || s)::uuid, ('00000000-0000-0000-0000-00000033' || o)::uuid,
  'Colegio', extensions.st_setsrid(extensions.st_makepoint(-84.09, 9.93), 4326)::extensions.geography
from (values ('a1', 'aaaa'), ('b1', 'bbbb')) as x (s, o);
insert into public.routes (id, operator_id, school_id, vehicle_id, shift)
select ('00000000-0000-0000-0000-0000000333' || s)::uuid, ('00000000-0000-0000-0000-00000033' || o)::uuid,
  ('00000000-0000-0000-0000-0000000332' || s)::uuid, ('00000000-0000-0000-0000-0000000331' || s)::uuid, 'am'
from (values ('a1', 'aaaa'), ('b1', 'bbbb')) as x (s, o);
insert into public.students (id, operator_id, school_id, full_name)
select ('00000000-0000-0000-0000-0000000334' || k)::uuid, ('00000000-0000-0000-0000-00000033' || o)::uuid,
  ('00000000-0000-0000-0000-0000000332' || s)::uuid, 'Niño'
from (values ('a1', 'aaaa', 'a1'), ('a2', 'aaaa', 'a1'), ('a3', 'aaaa', 'a1'), ('b1', 'bbbb', 'b1'))
  as x (k, o, s);
insert into public.route_stops (operator_id, route_id, student_id, location, stop_order)
select ('00000000-0000-0000-0000-00000033' || o)::uuid, ('00000000-0000-0000-0000-0000000333' || r)::uuid,
  ('00000000-0000-0000-0000-0000000334' || k)::uuid,
  extensions.st_setsrid(extensions.st_makepoint(-84.1, 9.9), 4326)::extensions.geography, n
from (values ('aaaa', 'a1', 'a1', 1), ('aaaa', 'a1', 'a2', 2), ('bbbb', 'b1', 'b1', 1)) as x (o, r, k, n);

select is(private.create_daily_trips('2026-03-10 12:00+00'), 2, 'crea un viaje por empresa');
select results_eq($$select route_id, vehicle_id, driver_id, service_date, status::text from public.trips
  order by service_date$$,
  $$values ('00000000-0000-0000-0000-0000000333a1'::uuid, '00000000-0000-0000-0000-0000000331a1'::uuid,
      '00000000-0000-0000-0000-0000000033a1'::uuid, '2026-03-10'::date, 'scheduled'),
    ('00000000-0000-0000-0000-0000000333b1'::uuid, '00000000-0000-0000-0000-0000000331b1'::uuid,
      '00000000-0000-0000-0000-0000000033b1'::uuid, '2026-03-11'::date, 'scheduled')$$,
  'cada empresa recibe el viaje de su día local con buseta y chofer habitual');
select results_eq($$select a.student_id, a.status::text, t.route_id from public.attendance a
  join public.trips t on t.id = a.trip_id and t.operator_id = a.operator_id order by a.student_id$$,
  $$values ('00000000-0000-0000-0000-0000000334a1'::uuid, 'expected', '00000000-0000-0000-0000-0000000333a1'::uuid),
    ('00000000-0000-0000-0000-0000000334a2'::uuid, 'expected', '00000000-0000-0000-0000-0000000333a1'::uuid),
    ('00000000-0000-0000-0000-0000000334b1'::uuid, 'expected', '00000000-0000-0000-0000-0000000333b1'::uuid)$$,
  'una asistencia expected por parada activa, en el viaje de su ruta');

update public.attendance set status = 'absent_notified'
where student_id = '00000000-0000-0000-0000-0000000334a1';
select is(private.create_daily_trips('2026-03-10 12:00+00'), 0, 'segunda corrida no crea viajes');
select is((select count(*) from public.trips), 2::bigint, 'sigue habiendo dos viajes');
select is((select count(*) from public.attendance), 3::bigint, 'segunda corrida no crea asistencias');
select is((select status::text from public.attendance where student_id = '00000000-0000-0000-0000-0000000334a1'),
  'absent_notified', 'absent_notified previo se conserva');

-- Parada nueva: entra al viaje aún programado, no al ya iniciado.
update public.trips set status = 'in_progress', started_at = '2026-03-10 12:30+00'
where route_id = '00000000-0000-0000-0000-0000000333b1';
insert into public.route_stops (operator_id, route_id, student_id, location, stop_order)
select o::uuid, r::uuid, '00000000-0000-0000-0000-0000000334a3',
  extensions.st_setsrid(extensions.st_makepoint(-84.1, 9.9), 4326)::extensions.geography, 3
from (values ('00000000-0000-0000-0000-00000033aaaa', '00000000-0000-0000-0000-0000000333a1')) as x (o, r);
select is(private.create_daily_trips('2026-03-10 12:00+00'), 0, 'tercera corrida tampoco crea viajes');
select is((select count(*) from public.attendance where student_id = '00000000-0000-0000-0000-0000000334a3'),
  1::bigint, 'parada nueva entra al viaje programado');

update public.trips set status = 'scheduled', started_at = null
where route_id = '00000000-0000-0000-0000-0000000333b1';
update public.trips set status = 'in_progress', started_at = '2026-03-10 12:30+00'
where route_id = '00000000-0000-0000-0000-0000000333a1';
insert into public.students (id, operator_id, school_id, full_name) values
  ('00000000-0000-0000-0000-0000000334a4', '00000000-0000-0000-0000-00000033aaaa',
   '00000000-0000-0000-0000-0000000332a1', 'Niño');
insert into public.route_stops (operator_id, route_id, student_id, location, stop_order) values
  ('00000000-0000-0000-0000-00000033aaaa', '00000000-0000-0000-0000-0000000333a1',
   '00000000-0000-0000-0000-0000000334a4',
   extensions.st_setsrid(extensions.st_makepoint(-84.1, 9.9), 4326)::extensions.geography, 4);
select private.create_daily_trips('2026-03-10 12:00+00');
select is((select count(*) from public.attendance where student_id = '00000000-0000-0000-0000-0000000334a4'),
  0::bigint, 'viaje ya iniciado no recibe asistencias nuevas');

set local role authenticated;
select throws_ok($$select private.create_daily_trips()$$, '42501', null, 'cliente no ejecuta create_daily_trips');
reset role;
set local role anon;
select throws_ok($$select private.create_daily_trips()$$, '42501', null, 'anon no ejecuta create_daily_trips');
reset role;
select is((select bool_or(has_function_privilege(r, f, 'execute'))
  from unnest(array['authenticated', 'anon']) r,
  unnest(array['private.is_school_day(uuid, uuid, date)', 'private.create_trips_for_day(uuid, date)',
    'private.create_attendance_for_day(uuid, date)', 'private.create_daily_trips(timestamptz)']) f),
  false, 'ningún cliente tiene execute sobre las funciones de viajes diarios');
select is(private.create_daily_trips('2026-03-11 07:00+00'), 1,
  'al pasar la medianoche de Costa Rica se crea su viaje siguiente');

select results_eq($$select schedule, command from cron.job where jobname = 'create-daily-trips'$$,
  $$values ('5 * * * *', 'select private.create_daily_trips()')$$, 'pg_cron crea los viajes cada hora');

select * from finish();
rollback;

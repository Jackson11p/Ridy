-- ATDE-31-T02: chofer ve asistencia solo de su viaje de hoy; padre ve asistencia y viajes solo de sus hijos activos.
-- Empresa A. D chofer de T1 (hoy) y T2 (ayer); T3 hoy de D2. P1 encargado de K1 y K4 (vínculo inactivo); P2 de K2.
-- Asistencia: T1 K1, T1 K2, T2 K1, T3 K3, T3 K4.
begin;
create extension if not exists pgtap with schema extensions;
select plan(13);

insert into auth.users (id, phone)
select ('00000000-0000-0000-0000-0000000032' || u)::uuid, '5063210000' || n
from (values ('d1', 1), ('d2', 2), ('c1', 3), ('c2', 4)) as x (u, n);
insert into public.operators (id, name, country, currency, timezone) values
  ('00000000-0000-0000-0000-00000032aaaa', 'Busetas A', 'CR', 'CRC', 'America/Costa_Rica');
insert into public.memberships (profile_id, operator_id, role)
select ('00000000-0000-0000-0000-0000000032' || p)::uuid, '00000000-0000-0000-0000-00000032aaaa', 'driver'
from (values ('d1'), ('d2')) as m (p);
insert into public.vehicles (id, operator_id, plate, capacity) values
  ('00000000-0000-0000-0000-0000000321a1', '00000000-0000-0000-0000-00000032aaaa', 'VA', 20);
insert into public.schools (id, operator_id, name, location) values
  ('00000000-0000-0000-0000-0000000322a1', '00000000-0000-0000-0000-00000032aaaa', 'Colegio',
   extensions.st_setsrid(extensions.st_makepoint(-84.09, 9.93), 4326)::extensions.geography);
insert into public.routes (id, operator_id, school_id, vehicle_id, shift)
select ('00000000-0000-0000-0000-0000000323a' || n)::uuid, '00000000-0000-0000-0000-00000032aaaa',
  '00000000-0000-0000-0000-0000000322a1', '00000000-0000-0000-0000-0000000321a1', 'am'
from generate_series(1, 3) as n;
insert into public.trips (id, operator_id, route_id, vehicle_id, driver_id, service_date)
select ('00000000-0000-0000-0000-0000000324a' || n)::uuid, '00000000-0000-0000-0000-00000032aaaa',
  ('00000000-0000-0000-0000-0000000323a' || n)::uuid, '00000000-0000-0000-0000-0000000321a1',
  ('00000000-0000-0000-0000-0000000032' || d)::uuid,
  private.operator_today('00000000-0000-0000-0000-00000032aaaa') - ago
from (values (1, 'd1', 0), (2, 'd1', 1), (3, 'd2', 0)) as t (n, d, ago);
insert into public.students (id, operator_id, school_id, full_name)
select ('00000000-0000-0000-0000-0000000325a' || n)::uuid, '00000000-0000-0000-0000-00000032aaaa',
  '00000000-0000-0000-0000-0000000322a1', 'K' || n
from generate_series(1, 4) as n;
insert into public.guardians (operator_id, student_id, profile_id, relationship, active)
select '00000000-0000-0000-0000-00000032aaaa', ('00000000-0000-0000-0000-0000000325a' || k)::uuid,
  ('00000000-0000-0000-0000-0000000032' || p)::uuid, 'mother', a
from (values (1, 'c1', true), (4, 'c1', false), (2, 'c2', true)) as g (k, p, a);
insert into public.attendance (id, operator_id, trip_id, student_id)
select ('00000000-0000-0000-0000-0000000326' || t || k)::uuid, '00000000-0000-0000-0000-00000032aaaa',
  ('00000000-0000-0000-0000-0000000324a' || t)::uuid, ('00000000-0000-0000-0000-0000000325a' || k)::uuid
from (values (1, 1), (1, 2), (2, 1), (3, 3), (3, 4)) as a (t, k);

-- D: chofer de T1 (hoy) y T2 (ayer)
set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-0000000032d1","role":"authenticated"}';
select set_eq('select id from public.attendance', $$values
  ('00000000-0000-0000-0000-000000032611'::uuid), ('00000000-0000-0000-0000-000000032612'::uuid)$$,
  'chofer ve solo la asistencia de su viaje de hoy');
update public.attendance set status = 'boarded';
reset role;
select is((select count(*) from public.attendance where status = 'boarded'), 0::bigint, 'chofer no edita asistencia');

-- P1: encargado de K1
set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-0000000032c1","role":"authenticated"}';
select set_eq('select id from public.attendance', $$values
  ('00000000-0000-0000-0000-000000032611'::uuid), ('00000000-0000-0000-0000-000000032621'::uuid)$$,
  'padre ve solo la asistencia de su hijo');
select set_eq('select id from public.trips', $$values
  ('00000000-0000-0000-0000-0000000324a1'::uuid), ('00000000-0000-0000-0000-0000000324a2'::uuid)$$,
  'padre ve los viajes de su hijo');
select is_empty($$select 1 from public.attendance where student_id = '00000000-0000-0000-0000-0000000325a4'$$,
  'padre sin vínculo activo no ve asistencia');
select throws_ok($$insert into public.attendance (operator_id, trip_id, student_id) values
  ('00000000-0000-0000-0000-00000032aaaa', '00000000-0000-0000-0000-0000000324a3',
   '00000000-0000-0000-0000-0000000325a1')$$, '42501', null, 'padre no crea asistencia');
update public.attendance set status = 'absent_notified';
update public.trips set status = 'cancelled';
select throws_ok('delete from public.attendance', '42501', null, 'padre no borra asistencia');
reset role;
select is((select count(*) from public.attendance where status = 'absent_notified'), 0::bigint,
  'padre no edita asistencia directo');
select is((select count(*) from public.trips where status = 'cancelled'), 0::bigint, 'padre no edita viajes');

-- P2: encargado de K2
set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-0000000032c2","role":"authenticated"}';
select results_eq('select id from public.attendance', $$values ('00000000-0000-0000-0000-000000032612'::uuid)$$,
  'otra familia ve solo la asistencia de su hijo');
select results_eq('select id from public.trips', $$values ('00000000-0000-0000-0000-0000000324a1'::uuid)$$,
  'otra familia ve solo el viaje de su hijo');
reset role;

-- K1 desactivado: P1 pierde asistencia y viajes
update public.students set active = false where id = '00000000-0000-0000-0000-0000000325a1';
set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-0000000032c1","role":"authenticated"}';
select is_empty('select 1 from public.attendance', 'hijo inactivo: padre no ve asistencia');
select is_empty('select 1 from public.trips', 'hijo inactivo: padre no ve viajes');
reset role;

select * from finish();
rollback;

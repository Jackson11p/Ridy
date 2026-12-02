-- ATDE-31-T02: asistencia (attendance) por niño y viaje, FKs por empresa; RLS owner/staff.
-- Chofer y padre en attendance-roles.test.sql. Empresa A: O owner, S staff, D driver. B: X owner.
begin;
create extension if not exists pgtap with schema extensions;
select plan(14);

insert into auth.users (id, phone)
select ('00000000-0000-0000-0000-0000000032' || u)::uuid, '5063200000' || n
from (values ('a1', 1), ('a2', 2), ('a3', 3), ('b1', 4)) as x (u, n);
insert into public.operators (id, name, country, currency, timezone) values
  ('00000000-0000-0000-0000-00000032aaaa', 'Busetas A', 'CR', 'CRC', 'America/Costa_Rica'),
  ('00000000-0000-0000-0000-00000032bbbb', 'Busetas B', 'CR', 'CRC', 'America/Costa_Rica');
insert into public.memberships (profile_id, operator_id, role)
select ('00000000-0000-0000-0000-0000000032' || p)::uuid, ('00000000-0000-0000-0000-00000032' || o)::uuid,
  r::public.membership_role
from (values ('a1', 'aaaa', 'owner'), ('a2', 'aaaa', 'staff'), ('a3', 'aaaa', 'driver'),
  ('b1', 'bbbb', 'owner')) as m (p, o, r);
insert into public.vehicles (id, operator_id, plate, capacity) values
  ('00000000-0000-0000-0000-0000000321a1', '00000000-0000-0000-0000-00000032aaaa', 'VA', 20);
insert into public.schools (id, operator_id, name, location)
select ('00000000-0000-0000-0000-0000000322' || s)::uuid, ('00000000-0000-0000-0000-00000032' || o)::uuid,
  'Colegio', extensions.st_setsrid(extensions.st_makepoint(-84.09, 9.93), 4326)::extensions.geography
from (values ('a1', 'aaaa'), ('b1', 'bbbb')) as x (s, o);
insert into public.routes (id, operator_id, school_id, vehicle_id, shift) values
  ('00000000-0000-0000-0000-0000000323a1', '00000000-0000-0000-0000-00000032aaaa',
   '00000000-0000-0000-0000-0000000322a1', '00000000-0000-0000-0000-0000000321a1', 'am');
insert into public.trips (id, operator_id, route_id, vehicle_id, driver_id, service_date) values
  ('00000000-0000-0000-0000-0000000324a1', '00000000-0000-0000-0000-00000032aaaa',
   '00000000-0000-0000-0000-0000000323a1', '00000000-0000-0000-0000-0000000321a1',
   '00000000-0000-0000-0000-0000000032a3', '2026-01-04');
insert into public.students (id, operator_id, school_id, full_name)
select ('00000000-0000-0000-0000-0000000325' || k)::uuid, ('00000000-0000-0000-0000-00000032' || o)::uuid,
  ('00000000-0000-0000-0000-0000000322' || s)::uuid, 'Niño'
from (values ('a1', 'aaaa', 'a1'), ('a2', 'aaaa', 'a1'), ('b1', 'bbbb', 'b1')) as x (k, o, s);

-- O: owner de A
set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-0000000032a1","role":"authenticated"}';
select lives_ok($$insert into public.attendance (operator_id, trip_id, student_id) values
  ('00000000-0000-0000-0000-00000032aaaa', '00000000-0000-0000-0000-0000000324a1',
   '00000000-0000-0000-0000-0000000325a1')$$, 'owner agrega niño al viaje');
select is((select status::text from public.attendance), 'expected', 'asistencia nueva queda esperada');
select throws_ok($$insert into public.attendance (operator_id, trip_id, student_id) values
  ('00000000-0000-0000-0000-00000032aaaa', '00000000-0000-0000-0000-0000000324a1',
   '00000000-0000-0000-0000-0000000325a1')$$, '23505', null, 'un registro por niño y viaje');
select throws_ok($$insert into public.attendance (operator_id, trip_id, student_id) values
  ('00000000-0000-0000-0000-00000032aaaa', '00000000-0000-0000-0000-0000000324a1',
   '00000000-0000-0000-0000-0000000325b1')$$, '23503', null, 'niño de otra empresa no entra al viaje');
select lives_ok($$update public.attendance set status = 'boarded'$$, 'owner cambia el estado');
select throws_ok($$update public.attendance set student_id = '00000000-0000-0000-0000-0000000325a2'$$,
  '42501', null, 'niño fijo en el registro');
select throws_ok('delete from public.attendance', '42501', null, 'owner no borra asistencia');
reset role;

-- S: staff de A
set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-0000000032a2","role":"authenticated"}';
select is((select status::text from public.attendance), 'boarded', 'staff ve asistencia de su empresa');
select lives_ok($$insert into public.attendance (operator_id, trip_id, student_id, status) values
  ('00000000-0000-0000-0000-00000032aaaa', '00000000-0000-0000-0000-0000000324a1',
   '00000000-0000-0000-0000-0000000325a2', 'absent_notified')$$, 'staff agrega niño ausente avisado');
reset role;

-- X: owner de B
set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-0000000032b1","role":"authenticated"}';
select is_empty('select 1 from public.attendance', 'otra empresa no ve asistencia');
select throws_ok($$insert into public.attendance (operator_id, trip_id, student_id) values
  ('00000000-0000-0000-0000-00000032bbbb', '00000000-0000-0000-0000-0000000324a1',
   '00000000-0000-0000-0000-0000000325b1')$$, '23503', null, 'otra empresa no usa viajes ajenos');
update public.attendance set status = 'no_show';
reset role;

-- D: chofer (viaje de otro día) no escribe
set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-0000000032a3","role":"authenticated"}';
select throws_ok($$insert into public.attendance (operator_id, trip_id, student_id) values
  ('00000000-0000-0000-0000-00000032aaaa', '00000000-0000-0000-0000-0000000324a1',
   '00000000-0000-0000-0000-0000000325a2')$$, '42501', null, 'chofer no crea asistencia');
reset role;

-- anon
set local role anon;
select throws_ok('select 1 from public.attendance', '42501', null, 'anon no ve asistencia');
reset role;

select is((select count(*) from public.attendance where status = 'no_show'), 0::bigint,
  'otra empresa no edita asistencia');

select * from finish();
rollback;

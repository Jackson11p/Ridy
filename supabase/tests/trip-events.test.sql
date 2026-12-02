-- ATDE-31-T03: bitácora (trip_events) de solo agregar, FKs por empresa, autor fijo; RLS owner/staff.
-- Chofer y padre en trip-events-roles.test.sql. Empresa A: O owner, S staff, D driver. B: X owner.
begin;
create extension if not exists pgtap with schema extensions;
select plan(15);

insert into auth.users (id, phone)
select ('00000000-0000-0000-0000-0000000033' || u)::uuid, '5063300000' || n
from (values ('a1', 1), ('a2', 2), ('a3', 3), ('b1', 4)) as x (u, n);
insert into public.operators (id, name, country, currency, timezone) values
  ('00000000-0000-0000-0000-00000033aaaa', 'Busetas A', 'CR', 'CRC', 'America/Costa_Rica'),
  ('00000000-0000-0000-0000-00000033bbbb', 'Busetas B', 'CR', 'CRC', 'America/Costa_Rica');
insert into public.memberships (profile_id, operator_id, role)
select ('00000000-0000-0000-0000-0000000033' || p)::uuid, ('00000000-0000-0000-0000-00000033' || o)::uuid,
  r::public.membership_role
from (values ('a1', 'aaaa', 'owner'), ('a2', 'aaaa', 'staff'), ('a3', 'aaaa', 'driver'),
  ('b1', 'bbbb', 'owner')) as m (p, o, r);
insert into public.vehicles (id, operator_id, plate, capacity) values
  ('00000000-0000-0000-0000-0000000331a1', '00000000-0000-0000-0000-00000033aaaa', 'VA', 20);
insert into public.schools (id, operator_id, name, location)
select ('00000000-0000-0000-0000-0000000332' || s)::uuid, ('00000000-0000-0000-0000-00000033' || o)::uuid,
  'Colegio', extensions.st_setsrid(extensions.st_makepoint(-84.09, 9.93), 4326)::extensions.geography
from (values ('a1', 'aaaa'), ('b1', 'bbbb')) as x (s, o);
insert into public.routes (id, operator_id, school_id, vehicle_id, shift) values
  ('00000000-0000-0000-0000-0000000333a1', '00000000-0000-0000-0000-00000033aaaa',
   '00000000-0000-0000-0000-0000000332a1', '00000000-0000-0000-0000-0000000331a1', 'am');
insert into public.trips (id, operator_id, route_id, vehicle_id, driver_id, service_date) values
  ('00000000-0000-0000-0000-0000000334a1', '00000000-0000-0000-0000-00000033aaaa',
   '00000000-0000-0000-0000-0000000333a1', '00000000-0000-0000-0000-0000000331a1',
   '00000000-0000-0000-0000-0000000033a3', '2026-01-04');
insert into public.students (id, operator_id, school_id, full_name)
select ('00000000-0000-0000-0000-0000000335' || k)::uuid, ('00000000-0000-0000-0000-00000033' || o)::uuid,
  ('00000000-0000-0000-0000-0000000332' || k)::uuid, 'Niño'
from (values ('a1', 'aaaa'), ('b1', 'bbbb')) as x (k, o);

-- O: owner de A
set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-0000000033a1","role":"authenticated"}';
select lives_ok($$insert into public.trip_events (operator_id, trip_id, type) values
  ('00000000-0000-0000-0000-00000033aaaa', '00000000-0000-0000-0000-0000000334a1', 'started')$$,
  'owner registra inicio del viaje');
select is((select created_by from public.trip_events), '00000000-0000-0000-0000-0000000033a1'::uuid,
  'el autor es quien registra');
select lives_ok($$insert into public.trip_events (operator_id, trip_id, type, student_id) values
  ('00000000-0000-0000-0000-00000033aaaa', '00000000-0000-0000-0000-0000000334a1', 'near_stop',
   '00000000-0000-0000-0000-0000000335a1')$$, 'owner registra evento de un niño');
select throws_ok($$insert into public.trip_events (operator_id, trip_id, type, student_id) values
  ('00000000-0000-0000-0000-00000033aaaa', '00000000-0000-0000-0000-0000000334a1', 'near_stop',
   '00000000-0000-0000-0000-0000000335b1')$$, '23503', null, 'niño de otra empresa no entra a la bitácora');
select throws_ok($$insert into public.trip_events (operator_id, trip_id, type, created_by) values
  ('00000000-0000-0000-0000-00000033aaaa', '00000000-0000-0000-0000-0000000334a1', 'issue',
   '00000000-0000-0000-0000-0000000033a2')$$, '42501', null, 'nadie firma por otro');
select throws_ok($$update public.trip_events set type = 'ended'$$, '42501', null, 'bitácora no se edita');
select throws_ok('delete from public.trip_events', '42501', null, 'bitácora no se borra');
reset role;

-- S: staff de A
set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-0000000033a2","role":"authenticated"}';
select is((select count(*) from public.trip_events), 2::bigint, 'staff ve la bitácora de su empresa');
select lives_ok($$insert into public.trip_events (operator_id, trip_id, type) values
  ('00000000-0000-0000-0000-00000033aaaa', '00000000-0000-0000-0000-0000000334a1', 'issue')$$,
  'staff registra un problema');
reset role;

-- X: owner de B
set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-0000000033b1","role":"authenticated"}';
select is_empty('select 1 from public.trip_events', 'otra empresa no ve la bitácora');
select throws_ok($$insert into public.trip_events (operator_id, trip_id, type) values
  ('00000000-0000-0000-0000-00000033bbbb', '00000000-0000-0000-0000-0000000334a1', 'issue')$$,
  '23503', null, 'otra empresa no escribe en viajes ajenos');
select throws_ok($$insert into public.trip_events (operator_id, trip_id, type) values
  ('00000000-0000-0000-0000-00000033aaaa', '00000000-0000-0000-0000-0000000334a1', 'issue')$$,
  '42501', null, 'otra empresa no escribe como A');
reset role;

-- D: chofer (viaje de otro día) no escribe directo
set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-0000000033a3","role":"authenticated"}';
select throws_ok($$insert into public.trip_events (operator_id, trip_id, type) values
  ('00000000-0000-0000-0000-00000033aaaa', '00000000-0000-0000-0000-0000000334a1', 'ended')$$,
  '42501', null, 'chofer no escribe directo en la bitácora');
reset role;

-- anon
set local role anon;
select throws_ok('select 1 from public.trip_events', '42501', null, 'anon no ve la bitácora');
reset role;

select is((select count(*) from public.trip_events), 3::bigint, 'quedan los tres eventos');

select * from finish();
rollback;

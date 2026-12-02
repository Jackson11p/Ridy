-- ATDE-31-T03: chofer ve la bitácora solo de su viaje de hoy; padre ve eventos generales o de su hijo activo.
-- Empresa A. D chofer de T1 (hoy) y T2 (ayer). C1 encargado de K1; C2 de K2. Asistencia: T1 K1, T1 K2, T2 K1.
-- Eventos: E1 T1 general, E2 T1 de K1, E3 T1 de K2, E4 T2 general.
begin;
create extension if not exists pgtap with schema extensions;
select plan(8);

insert into auth.users (id, phone)
select ('00000000-0000-0000-0000-0000000033' || u)::uuid, '5063310000' || n
from (values ('d1', 1), ('c1', 2), ('c2', 3)) as x (u, n);
insert into public.operators (id, name, country, currency, timezone) values
  ('00000000-0000-0000-0000-00000033aaaa', 'Busetas A', 'CR', 'CRC', 'America/Costa_Rica');
insert into public.memberships (profile_id, operator_id, role) values
  ('00000000-0000-0000-0000-0000000033d1', '00000000-0000-0000-0000-00000033aaaa', 'driver');
insert into public.vehicles (id, operator_id, plate, capacity) values
  ('00000000-0000-0000-0000-0000000331a1', '00000000-0000-0000-0000-00000033aaaa', 'VA', 20);
insert into public.schools (id, operator_id, name, location) values
  ('00000000-0000-0000-0000-0000000332a1', '00000000-0000-0000-0000-00000033aaaa', 'Colegio',
   extensions.st_setsrid(extensions.st_makepoint(-84.09, 9.93), 4326)::extensions.geography);
insert into public.routes (id, operator_id, school_id, vehicle_id, shift)
select ('00000000-0000-0000-0000-0000000333a' || n)::uuid, '00000000-0000-0000-0000-00000033aaaa',
  '00000000-0000-0000-0000-0000000332a1', '00000000-0000-0000-0000-0000000331a1', 'am'
from generate_series(1, 2) as n;
insert into public.trips (id, operator_id, route_id, vehicle_id, driver_id, service_date)
select ('00000000-0000-0000-0000-0000000334a' || n)::uuid, '00000000-0000-0000-0000-00000033aaaa',
  ('00000000-0000-0000-0000-0000000333a' || n)::uuid, '00000000-0000-0000-0000-0000000331a1',
  '00000000-0000-0000-0000-0000000033d1', private.operator_today('00000000-0000-0000-0000-00000033aaaa') - n + 1
from generate_series(1, 2) as n;
insert into public.students (id, operator_id, school_id, full_name)
select ('00000000-0000-0000-0000-0000000335a' || n)::uuid, '00000000-0000-0000-0000-00000033aaaa',
  '00000000-0000-0000-0000-0000000332a1', 'K' || n
from generate_series(1, 2) as n;
insert into public.guardians (operator_id, student_id, profile_id, relationship)
select '00000000-0000-0000-0000-00000033aaaa', ('00000000-0000-0000-0000-0000000335a' || n)::uuid,
  ('00000000-0000-0000-0000-0000000033c' || n)::uuid, 'father'
from generate_series(1, 2) as n;
insert into public.attendance (operator_id, trip_id, student_id)
select '00000000-0000-0000-0000-00000033aaaa', ('00000000-0000-0000-0000-0000000334a' || t)::uuid,
  ('00000000-0000-0000-0000-0000000335a' || k)::uuid
from (values (1, 1), (1, 2), (2, 1)) as a (t, k);
insert into public.trip_events (id, operator_id, trip_id, type, student_id)
select ('00000000-0000-0000-0000-0000000336e' || n)::uuid, '00000000-0000-0000-0000-00000033aaaa',
  ('00000000-0000-0000-0000-0000000334a' || t)::uuid, ty::public.trip_event_type,
  ('00000000-0000-0000-0000-0000000335a' || k)::uuid
from (values (1, 1, 'started', null), (2, 1, 'near_stop', 1), (3, 1, 'near_stop', 2), (4, 2, 'ended', null))
  as e (n, t, ty, k);

-- D: chofer de T1 (hoy) y T2 (ayer)
set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-0000000033d1","role":"authenticated"}';
select set_eq('select id from public.trip_events', $$values ('00000000-0000-0000-0000-0000000336e1'::uuid),
  ('00000000-0000-0000-0000-0000000336e2'::uuid), ('00000000-0000-0000-0000-0000000336e3'::uuid)$$,
  'chofer ve solo la bitácora de su viaje de hoy');
reset role;

-- C1: encargado de K1
set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-0000000033c1","role":"authenticated"}';
select set_eq('select id from public.trip_events', $$values ('00000000-0000-0000-0000-0000000336e1'::uuid),
  ('00000000-0000-0000-0000-0000000336e2'::uuid), ('00000000-0000-0000-0000-0000000336e4'::uuid)$$,
  'padre ve eventos generales y de su hijo en sus viajes');
select is_empty($$select 1 from public.trip_events where student_id = '00000000-0000-0000-0000-0000000335a2'$$,
  'padre nunca ve eventos de otro niño');
select throws_ok($$insert into public.trip_events (operator_id, trip_id, type) values
  ('00000000-0000-0000-0000-00000033aaaa', '00000000-0000-0000-0000-0000000334a1', 'issue')$$,
  '42501', null, 'padre no escribe en la bitácora');
select throws_ok('delete from public.trip_events', '42501', null, 'padre no borra la bitácora');
reset role;

-- C2: encargado de K2 (solo en T1)
set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-0000000033c2","role":"authenticated"}';
select set_eq('select id from public.trip_events', $$values ('00000000-0000-0000-0000-0000000336e1'::uuid),
  ('00000000-0000-0000-0000-0000000336e3'::uuid)$$, 'otra familia ve solo su viaje y su hijo');
reset role;

-- K1 desactivado: C1 pierde la bitácora
update public.students set active = false where id = '00000000-0000-0000-0000-0000000335a1';
set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-0000000033c1","role":"authenticated"}';
select is_empty('select 1 from public.trip_events', 'hijo inactivo: padre no ve la bitácora');
reset role;

-- driver inactivo: pierde la bitácora
update public.memberships set active = false where profile_id = '00000000-0000-0000-0000-0000000033d1';
set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-0000000033d1","role":"authenticated"}';
select is_empty('select 1 from public.trip_events', 'chofer inactivo no ve la bitácora');
reset role;

select * from finish();
rollback;

-- ATDE-31-T01: viajes (trips) con FKs por empresa, uno por ruta y fecha, chofer activo validado; RLS owner/staff.
-- Chofer en trips-driver.test.sql. Empresa A: O owner, S staff, D driver, DI driver inactivo, Z staff. B: X owner.
begin;
create extension if not exists pgtap with schema extensions;
select plan(20);

insert into auth.users (id, phone)
select ('00000000-0000-0000-0000-0000000031' || u)::uuid, '5063100000' || n
from (values ('a1', 1), ('a2', 2), ('a3', 3), ('a4', 4), ('a5', 5), ('b1', 6)) as x (u, n);
insert into public.operators (id, name, country, currency, timezone) values
  ('00000000-0000-0000-0000-00000031aaaa', 'Busetas A', 'CR', 'CRC', 'America/Costa_Rica'),
  ('00000000-0000-0000-0000-00000031bbbb', 'Busetas B', 'CR', 'CRC', 'America/Costa_Rica');
insert into public.memberships (profile_id, operator_id, role)
select ('00000000-0000-0000-0000-0000000031' || p)::uuid, ('00000000-0000-0000-0000-00000031' || o)::uuid,
  r::public.membership_role
from (values ('a1', 'aaaa', 'owner'), ('a2', 'aaaa', 'staff'), ('a3', 'aaaa', 'driver'),
  ('a4', 'aaaa', 'driver'), ('a5', 'aaaa', 'staff'), ('b1', 'bbbb', 'owner')) as m (p, o, r);
update public.memberships set active = false where profile_id = '00000000-0000-0000-0000-0000000031a4';
insert into public.vehicles (id, operator_id, plate, capacity) values
  ('00000000-0000-0000-0000-0000000311a1', '00000000-0000-0000-0000-00000031aaaa', 'VA', 20),
  ('00000000-0000-0000-0000-0000000311b1', '00000000-0000-0000-0000-00000031bbbb', 'VB', 20);
insert into public.schools (id, operator_id, name, location)
select ('00000000-0000-0000-0000-0000000312' || s)::uuid, ('00000000-0000-0000-0000-00000031' || o)::uuid,
  'Colegio', extensions.st_setsrid(extensions.st_makepoint(-84.09, 9.93), 4326)::extensions.geography
from (values ('a1', 'aaaa'), ('b1', 'bbbb')) as x (s, o);
insert into public.routes (id, operator_id, school_id, vehicle_id, shift)
select ('00000000-0000-0000-0000-0000000313' || r)::uuid, ('00000000-0000-0000-0000-00000031' || o)::uuid,
  ('00000000-0000-0000-0000-0000000312' || s)::uuid, ('00000000-0000-0000-0000-0000000311' || s)::uuid,
  sh::public.route_shift
from (values ('a1', 'aaaa', 'a1', 'am'), ('a2', 'aaaa', 'a1', 'pm'), ('b1', 'bbbb', 'b1', 'am')) as x (r, o, s, sh);

-- O: owner de A
set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-0000000031a1","role":"authenticated"}';
select lives_ok($$insert into public.trips (operator_id, route_id, vehicle_id, driver_id, service_date) values
  ('00000000-0000-0000-0000-00000031aaaa',
   '00000000-0000-0000-0000-0000000313a1', '00000000-0000-0000-0000-0000000311a1',
   '00000000-0000-0000-0000-0000000031a3', '2026-01-04')$$,
  'owner crea viaje con chofer activo');
select is((select status::text from public.trips), 'scheduled', 'viaje nuevo queda programado');
select throws_ok($$insert into public.trips (operator_id, route_id, vehicle_id, driver_id, service_date) values
  ('00000000-0000-0000-0000-00000031aaaa', '00000000-0000-0000-0000-0000000313a1',
   '00000000-0000-0000-0000-0000000311a1', '00000000-0000-0000-0000-0000000031a3',
   '2026-01-04')$$, '23505', null, 'un viaje por ruta y fecha');
select throws_ok($$insert into public.trips (operator_id, route_id, vehicle_id, driver_id, service_date) values
  ('00000000-0000-0000-0000-00000031aaaa', '00000000-0000-0000-0000-0000000313a2',
   '00000000-0000-0000-0000-0000000311a1', '00000000-0000-0000-0000-0000000031a4', '2026-01-05')$$,
  '23514', null, 'chofer con membresía inactiva no se asigna');
select throws_ok($$insert into public.trips (operator_id, route_id, vehicle_id, driver_id, service_date) values
  ('00000000-0000-0000-0000-00000031aaaa', '00000000-0000-0000-0000-0000000313a2',
   '00000000-0000-0000-0000-0000000311a1', '00000000-0000-0000-0000-0000000031a5', '2026-01-05')$$,
  '23514', null, 'staff sin rol driver no se asigna');
select throws_ok($$insert into public.trips (operator_id, route_id, vehicle_id, driver_id, service_date) values
  ('00000000-0000-0000-0000-00000031aaaa', '00000000-0000-0000-0000-0000000313a2',
   '00000000-0000-0000-0000-0000000311a1', '00000000-0000-0000-0000-0000000031b1', '2026-01-05')$$,
  '23514', null, 'persona de otra empresa no se asigna');
select throws_ok($$insert into public.trips (operator_id, route_id, vehicle_id, driver_id, service_date) values
  ('00000000-0000-0000-0000-00000031aaaa', '00000000-0000-0000-0000-0000000313b1',
   '00000000-0000-0000-0000-0000000311a1', '00000000-0000-0000-0000-0000000031a3', '2026-01-05')$$,
  '23503', null, 'ruta de otra empresa no se usa');
select throws_ok($$update public.trips set driver_id = '00000000-0000-0000-0000-0000000031a4'$$,
  '23514', null, 'owner no cambia a chofer inactivo');
select throws_ok($$update public.trips set started_at = now(), ended_at = now() - interval '1 hour'$$,
  '23514', null, 'fin no antes del inicio');
select lives_ok($$update public.trips set status = 'in_progress', started_at = now()$$, 'owner inicia el viaje');
select throws_ok($$update public.trips set service_date = '2026-01-01'$$, '42501', null, 'fecha de servicio fija');
select throws_ok('delete from public.trips', '42501', null, 'owner no borra viajes');
reset role;

-- S: staff de A
set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-0000000031a2","role":"authenticated"}';
select is((select count(*) from public.trips), 1::bigint, 'staff ve viajes de su empresa');
select lives_ok($$insert into public.trips (operator_id, route_id, vehicle_id, driver_id, service_date) values
  ('00000000-0000-0000-0000-00000031aaaa', '00000000-0000-0000-0000-0000000313a2',
   '00000000-0000-0000-0000-0000000311a1', '00000000-0000-0000-0000-0000000031a3', '2026-01-05')$$,
  'staff crea viajes');
reset role;

-- X: owner de B
set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-0000000031b1","role":"authenticated"}';
select is_empty('select 1 from public.trips', 'otra empresa no ve viajes');
select throws_ok($$insert into public.trips (operator_id, route_id, vehicle_id, driver_id, service_date) values
  ('00000000-0000-0000-0000-00000031aaaa', '00000000-0000-0000-0000-0000000313a2',
   '00000000-0000-0000-0000-0000000311a1', '00000000-0000-0000-0000-0000000031a3', '2026-01-06')$$,
  '42501', null, 'otra empresa no crea viajes ajenos');
update public.trips set status = 'cancelled';
reset role;
select is((select count(*) from public.trips where status = 'cancelled'), 0::bigint, 'otra empresa no edita viajes');

-- D: chofer sin permisos de escritura
set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-0000000031a3","role":"authenticated"}';
select throws_ok($$insert into public.trips (operator_id, route_id, vehicle_id, driver_id, service_date) values
  ('00000000-0000-0000-0000-00000031aaaa', '00000000-0000-0000-0000-0000000313a2',
   '00000000-0000-0000-0000-0000000311a1', '00000000-0000-0000-0000-0000000031a3', '2026-01-07')$$,
  '42501', null, 'chofer no crea viajes');
reset role;

-- anon
set local role anon;
select throws_ok('select 1 from public.trips', '42501', null, 'anon no ve viajes');
reset role;

select is((select count(*) from public.trips), 2::bigint, 'quedan los dos viajes de A');

select * from finish();
rollback;

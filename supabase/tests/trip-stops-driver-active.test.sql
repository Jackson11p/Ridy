-- ATDE-31-T07: el chofer de hoy no ve paradas de niños inactivos ni de rutas inactivas (como el padre).
-- Empresa A. D chofer de T1 (R1, hoy) y T2 (R2, hoy). Asistencia T1 K1, T1 K2, T2 K3. Paradas s1 K1 R1, s2 K2 R1, s3 K3 R2.
begin;
create extension if not exists pgtap with schema extensions;
select plan(3);

insert into auth.users (id, phone) values ('00000000-0000-0000-0000-0000000037d1', '50637000001');
insert into public.operators (id, name, country, currency, timezone) values
  ('00000000-0000-0000-0000-00000037aaaa', 'Busetas A', 'CR', 'CRC', 'America/Costa_Rica');
insert into public.memberships (profile_id, operator_id, role) values
  ('00000000-0000-0000-0000-0000000037d1', '00000000-0000-0000-0000-00000037aaaa', 'driver');
insert into public.vehicles (id, operator_id, plate, capacity) values
  ('00000000-0000-0000-0000-0000000371a1', '00000000-0000-0000-0000-00000037aaaa', 'VA', 20);
insert into public.schools (id, operator_id, name, location) values
  ('00000000-0000-0000-0000-0000000372a1', '00000000-0000-0000-0000-00000037aaaa', 'Colegio',
   extensions.st_setsrid(extensions.st_makepoint(-84.09, 9.93), 4326)::extensions.geography);
insert into public.routes (id, operator_id, school_id, vehicle_id, shift)
select ('00000000-0000-0000-0000-0000000373a' || n)::uuid, '00000000-0000-0000-0000-00000037aaaa',
  '00000000-0000-0000-0000-0000000372a1', '00000000-0000-0000-0000-0000000371a1', 'am'
from generate_series(1, 2) as n;
insert into public.trips (id, operator_id, route_id, vehicle_id, driver_id, service_date)
select ('00000000-0000-0000-0000-0000000374a' || n)::uuid, '00000000-0000-0000-0000-00000037aaaa',
  ('00000000-0000-0000-0000-0000000373a' || n)::uuid, '00000000-0000-0000-0000-0000000371a1',
  '00000000-0000-0000-0000-0000000037d1', private.operator_today('00000000-0000-0000-0000-00000037aaaa')
from generate_series(1, 2) as n;
insert into public.students (id, operator_id, school_id, full_name)
select ('00000000-0000-0000-0000-0000000375a' || n)::uuid, '00000000-0000-0000-0000-00000037aaaa',
  '00000000-0000-0000-0000-0000000372a1', 'K' || n
from generate_series(1, 3) as n;
insert into public.attendance (operator_id, trip_id, student_id)
select '00000000-0000-0000-0000-00000037aaaa', ('00000000-0000-0000-0000-0000000374a' || t)::uuid,
  ('00000000-0000-0000-0000-0000000375a' || k)::uuid
from (values (1, 1), (1, 2), (2, 3)) as a (t, k);
insert into public.route_stops (id, operator_id, route_id, student_id, location, stop_order)
select ('00000000-0000-0000-0000-0000000376a' || n)::uuid, '00000000-0000-0000-0000-00000037aaaa',
  ('00000000-0000-0000-0000-0000000373a' || r)::uuid, ('00000000-0000-0000-0000-0000000375a' || n)::uuid,
  extensions.st_setsrid(extensions.st_makepoint(-84 - n / 100.0, 9.93), 4326)::extensions.geography, n
from (values (1, 1), (2, 1), (3, 2)) as s (n, r);

set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-0000000037d1","role":"authenticated"}';
select is((select count(*) from public.route_stops), 3::bigint, 'chofer ve las tres paradas de sus viajes de hoy');
reset role;

-- K2 desactivado y R2 desactivada
update public.students set active = false where id = '00000000-0000-0000-0000-0000000375a2';
update public.routes set active = false where id = '00000000-0000-0000-0000-0000000373a2';
set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-0000000037d1","role":"authenticated"}';
select is_empty($$select 1 from public.route_stops where id = '00000000-0000-0000-0000-0000000376a2'$$,
  'chofer no ve la parada de un niño inactivo');
select is_empty($$select 1 from public.route_stops where id = '00000000-0000-0000-0000-0000000376a3'$$,
  'chofer no ve paradas de una ruta inactiva');
reset role;

select * from finish();
rollback;

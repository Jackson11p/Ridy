-- ATDE-32-T01: escribe solo el chofer de un viaje de hoy en curso; lee solo el padre del viaje mientras está en curso.
-- Empresa A: D1 y D2 choferes, E1 dueño, F1 staff. T1 D1 hoy en curso, T2 D1 hoy programado, T3 D1 ayer en curso,
-- T4 D2 hoy en curso. C1 encargado de K1 (en T1 y T3), C2 de K2 (en T4). Una muestra previa en T1, T3 y T4.
begin;
create extension if not exists pgtap with schema extensions;
select plan(20);

insert into auth.users (id, phone)
select ('00000000-0000-0000-0000-0000000040' || u)::uuid, '5064010000' || n
from (values ('d1', 1), ('d2', 2), ('c1', 3), ('c2', 4), ('e1', 5), ('f1', 6)) as x (u, n);
insert into public.operators (id, name, country, currency, timezone) values
  ('00000000-0000-0000-0000-00000040aaaa', 'Busetas A', 'CR', 'CRC', 'America/Costa_Rica');
insert into public.memberships (profile_id, operator_id, role)
select ('00000000-0000-0000-0000-0000000040' || p)::uuid, '00000000-0000-0000-0000-00000040aaaa',
  r::public.membership_role
from (values ('d1', 'driver'), ('d2', 'driver'), ('e1', 'owner'), ('f1', 'staff')) as m (p, r);
insert into public.vehicles (id, operator_id, plate, capacity) values
  ('00000000-0000-0000-0000-0000000401a1', '00000000-0000-0000-0000-00000040aaaa', 'VA', 20);
insert into public.schools (id, operator_id, name, location) values
  ('00000000-0000-0000-0000-0000000402a1', '00000000-0000-0000-0000-00000040aaaa', 'Colegio',
   extensions.st_setsrid(extensions.st_makepoint(-84.09, 9.93), 4326)::extensions.geography);
insert into public.routes (id, operator_id, school_id, vehicle_id, shift)
select ('00000000-0000-0000-0000-0000000403a' || n)::uuid, '00000000-0000-0000-0000-00000040aaaa',
  '00000000-0000-0000-0000-0000000402a1', '00000000-0000-0000-0000-0000000401a1', 'am'
from generate_series(1, 4) as n;
insert into public.trips (id, operator_id, route_id, vehicle_id, driver_id, service_date, status)
select ('00000000-0000-0000-0000-0000000404a' || n)::uuid, '00000000-0000-0000-0000-00000040aaaa',
  ('00000000-0000-0000-0000-0000000403a' || n)::uuid, '00000000-0000-0000-0000-0000000401a1',
  ('00000000-0000-0000-0000-0000000040' || d)::uuid,
  private.operator_today('00000000-0000-0000-0000-00000040aaaa') - ago, s::public.trip_status
from (values (1, 'd1', 0, 'in_progress'), (2, 'd1', 0, 'scheduled'), (3, 'd1', 1, 'in_progress'),
  (4, 'd2', 0, 'in_progress')) as t (n, d, ago, s);
insert into public.students (id, operator_id, school_id, full_name)
select ('00000000-0000-0000-0000-0000000405a' || n)::uuid, '00000000-0000-0000-0000-00000040aaaa',
  '00000000-0000-0000-0000-0000000402a1', 'K' || n
from generate_series(1, 2) as n;
insert into public.guardians (operator_id, student_id, profile_id, relationship)
select '00000000-0000-0000-0000-00000040aaaa', ('00000000-0000-0000-0000-0000000405a' || k)::uuid,
  ('00000000-0000-0000-0000-0000000040' || p)::uuid, 'mother'
from (values (1, 'c1'), (2, 'c2')) as g (k, p);
insert into public.attendance (operator_id, trip_id, student_id)
select '00000000-0000-0000-0000-00000040aaaa', ('00000000-0000-0000-0000-0000000404a' || t)::uuid,
  ('00000000-0000-0000-0000-0000000405a' || k)::uuid
from (values (1, 1), (3, 1), (4, 2)) as a (t, k);
insert into public.location_pings (operator_id, trip_id, location)
select '00000000-0000-0000-0000-00000040aaaa', ('00000000-0000-0000-0000-0000000404a' || t)::uuid,
  extensions.st_setsrid(extensions.st_makepoint(-84.1, 9.9), 4326)::extensions.geography
from (values (1), (3), (4)) as p (t);

create function pg_temp.ping_sql(trip int) returns text language sql as $$
  select format($q$insert into public.location_pings (operator_id, trip_id, location) values
    ('00000000-0000-0000-0000-00000040aaaa', '00000000-0000-0000-0000-0000000404a%s',
     extensions.st_setsrid(extensions.st_makepoint(-84.1, 9.9), 4326)::extensions.geography)$q$, trip);
$$;
grant execute on function pg_temp.ping_sql(int) to anon, authenticated;
create function pg_temp.login(who text) returns void language sql as $$
  select set_config('request.jwt.claims',
    format('{"sub":"00000000-0000-0000-0000-0000000040%s","role":"authenticated"}', who), true);
$$;
grant execute on function pg_temp.login(text) to authenticated;

-- D1: escribe solo en su viaje de hoy en curso; no lee, no edita, no borra
set local role authenticated;
select pg_temp.login('d1');
select lives_ok(pg_temp.ping_sql(1), 'chofer de hoy con viaje en curso escribe');
select throws_ok(pg_temp.ping_sql(2), '42501', null, 'chofer no escribe en viaje programado');
select throws_ok(pg_temp.ping_sql(3), '42501', null, 'chofer no escribe en su viaje de ayer');
select throws_ok($$insert into public.location_pings (operator_id, trip_id, location, created_at) values
  ('00000000-0000-0000-0000-00000040aaaa', '00000000-0000-0000-0000-0000000404a1',
   extensions.st_setsrid(extensions.st_makepoint(-84.1, 9.9), 4326)::extensions.geography, now())$$,
  '42501', null, 'chofer no fija la hora de la muestra');
select is_empty('select 1 from public.location_pings', 'chofer no lee muestras');
select throws_ok('update public.location_pings set trip_id = trip_id', '42501', null, 'chofer no edita muestras');
select throws_ok('delete from public.location_pings', '42501', null, 'chofer no borra muestras');
select pg_temp.login('d2');
select throws_ok(pg_temp.ping_sql(1), '42501', null, 'otro chofer no escribe en el viaje');
reset role;
select is((select count(*) from public.location_pings
  where trip_id = '00000000-0000-0000-0000-0000000404a1'), 2::bigint, 'la muestra del chofer quedó guardada');

-- Padres, dueño, staff y anon
set local role authenticated;
select pg_temp.login('c1');
select throws_ok(pg_temp.ping_sql(1), '42501', null, 'padre no escribe muestras');
select results_eq('select distinct trip_id from public.location_pings',
  $$values ('00000000-0000-0000-0000-0000000404a1'::uuid)$$, 'padre lee solo las muestras del viaje de su hijo');
select throws_ok(format('select 1 from private.%I', to_char(now() at time zone 'UTC', '"location_pings_y"YYYY"m"MM')),
  '42501', null, 'padre no lee directo de la partición');
select is_empty($$select 1 from public.location_pings where trip_id = '00000000-0000-0000-0000-0000000404a3'$$,
  'padre no lee un viaje de ayer aún en curso');
select pg_temp.login('c2');
select results_eq('select distinct trip_id from public.location_pings',
  $$values ('00000000-0000-0000-0000-0000000404a4'::uuid)$$, 'otro padre no lee el viaje ajeno');
select pg_temp.login('e1');
select is_empty('select 1 from public.location_pings', 'dueño no lee muestras');
select pg_temp.login('f1');
select is_empty('select 1 from public.location_pings', 'staff no lee muestras');
reset role;
set local role anon;
select throws_ok(pg_temp.ping_sql(1), '42501', null, 'anon no escribe muestras');
select throws_ok('select 1 from public.location_pings', '42501', null, 'anon no lee muestras');
select throws_ok(format('select 1 from private.%I', to_char(now() at time zone 'UTC', '"location_pings_y"YYYY"m"MM')),
  '42501', null, 'anon no lee directo de la partición');
reset role;

update public.trips set status = 'completed' where id = '00000000-0000-0000-0000-0000000404a1';
set local role authenticated;
select pg_temp.login('c1');
select is_empty('select 1 from public.location_pings', 'padre no lee muestras de un viaje terminado');
reset role;

select * from finish();
rollback;

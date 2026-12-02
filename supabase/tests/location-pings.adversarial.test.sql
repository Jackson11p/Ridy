-- ATDE-32 adversariales: chofer con membresía/perfil inactivo, reasignado, cancelado, sin rol driver, FK cruzada;
-- padre con vínculo/perfil/niño inactivo; partición directa (insert/delete/truncate); funciones privadas;
-- punto con extremos válidos; purga con DateStyle/zona horaria de sesión distintas.
-- Empresa A: d1..d4 choferes, e1 dueño. Empresa B: d1 también chofer.
-- T1 d1 hoy en curso; T2 d2 (membresía inactiva); T3 d3 (perfil inactivo); T4 d4 cancelado.
-- K1 c1 activo; K2 c2 vínculo inactivo; K3 c3 perfil inactivo; K4 c4 niño inactivo. Todos en T1.
begin;
create extension if not exists pgtap with schema extensions;
select plan(24);

insert into auth.users (id, phone)
select ('00000000-0000-0000-0000-0000000a32' || u)::uuid, '506320000' || n
from (values ('d1', 10), ('d2', 11), ('d3', 12), ('d4', 13), ('e1', 14), ('c1', 15), ('c2', 16),
  ('c3', 17), ('c4', 18)) as x (u, n);
insert into public.operators (id, name, country, currency, timezone) values
  ('00000000-0000-0000-0000-0000000a3aaa', 'Busetas A', 'CR', 'CRC', 'America/Costa_Rica'),
  ('00000000-0000-0000-0000-0000000a3bbb', 'Busetas B', 'CR', 'CRC', 'America/Costa_Rica');
insert into public.memberships (profile_id, operator_id, role, active)
select ('00000000-0000-0000-0000-0000000a32' || p)::uuid, ('00000000-0000-0000-0000-0000000a3' || o)::uuid,
  r::public.membership_role, a
from (values ('d1', 'aaa', 'driver', true), ('d1', 'bbb', 'driver', true), ('d2', 'aaa', 'driver', true),
  ('d3', 'aaa', 'driver', true), ('d4', 'aaa', 'driver', true), ('e1', 'aaa', 'owner', true)) as m (p, o, r, a);
insert into public.vehicles (id, operator_id, plate, capacity) values
  ('00000000-0000-0000-0000-0000000a3101', '00000000-0000-0000-0000-0000000a3aaa', 'VA', 20);
insert into public.schools (id, operator_id, name, location) values
  ('00000000-0000-0000-0000-0000000a3201', '00000000-0000-0000-0000-0000000a3aaa', 'Colegio',
   extensions.st_setsrid(extensions.st_makepoint(-84.09, 9.93), 4326)::extensions.geography);
insert into public.routes (id, operator_id, school_id, vehicle_id, shift)
select ('00000000-0000-0000-0000-0000000a330' || n)::uuid, '00000000-0000-0000-0000-0000000a3aaa',
  '00000000-0000-0000-0000-0000000a3201', '00000000-0000-0000-0000-0000000a3101', 'am'
from generate_series(1, 4) as n;
insert into public.trips (id, operator_id, route_id, vehicle_id, driver_id, service_date, status)
select ('00000000-0000-0000-0000-0000000a340' || n)::uuid, '00000000-0000-0000-0000-0000000a3aaa',
  ('00000000-0000-0000-0000-0000000a330' || n)::uuid, '00000000-0000-0000-0000-0000000a3101',
  ('00000000-0000-0000-0000-0000000a32' || d)::uuid, private.operator_today('00000000-0000-0000-0000-0000000a3aaa'),
  s::public.trip_status
from (values (1, 'd1', 'in_progress'), (2, 'd2', 'in_progress'), (3, 'd3', 'in_progress'),
  (4, 'd4', 'cancelled')) as t (n, d, s);
update public.memberships set active = false
where profile_id = '00000000-0000-0000-0000-0000000a32d2';
insert into public.students (id, operator_id, school_id, full_name)
select ('00000000-0000-0000-0000-0000000a350' || n)::uuid, '00000000-0000-0000-0000-0000000a3aaa',
  '00000000-0000-0000-0000-0000000a3201', 'K' || n
from generate_series(1, 4) as n;
insert into public.guardians (operator_id, student_id, profile_id, relationship, active)
select '00000000-0000-0000-0000-0000000a3aaa', ('00000000-0000-0000-0000-0000000a350' || k)::uuid,
  ('00000000-0000-0000-0000-0000000a32' || p)::uuid, 'mother', a
from (values (1, 'c1', true), (2, 'c2', false), (3, 'c3', true), (4, 'c4', true)) as g (k, p, a);
insert into public.attendance (operator_id, trip_id, student_id)
select '00000000-0000-0000-0000-0000000a3aaa', '00000000-0000-0000-0000-0000000a3401',
  ('00000000-0000-0000-0000-0000000a350' || k)::uuid
from generate_series(1, 4) as k;
update public.profiles set active = false
where id in ('00000000-0000-0000-0000-0000000a32d3', '00000000-0000-0000-0000-0000000a32c3');
update public.students set active = false where id = '00000000-0000-0000-0000-0000000a3504';
insert into public.location_pings (operator_id, trip_id, location) values
  ('00000000-0000-0000-0000-0000000a3aaa', '00000000-0000-0000-0000-0000000a3401',
   extensions.st_setsrid(extensions.st_makepoint(-84.1, 9.9), 4326)::extensions.geography);

create function pg_temp.ping(trip int, op text default 'aaa', loc text default 'POINT(-84.1 9.9)') returns text
language sql as $$
  select format($q$insert into public.location_pings (operator_id, trip_id, location) values
    ('00000000-0000-0000-0000-0000000a3%s', '00000000-0000-0000-0000-0000000a340%s',
     extensions.st_geogfromtext('SRID=4326;%s'))$q$, op, trip, loc);
$$;
grant execute on function pg_temp.ping(int, text, text) to authenticated;
create function pg_temp.login(who text) returns void language sql as $$
  select set_config('request.jwt.claims',
    format('{"sub":"00000000-0000-0000-0000-0000000a32%s","role":"authenticated"}', who), true);
$$;
grant execute on function pg_temp.login(text) to authenticated;
create function pg_temp.part() returns text language sql as $$
  select to_char(now() at time zone 'UTC', '"private.location_pings_y"YYYY"m"MM');
$$;
grant execute on function pg_temp.part() to authenticated;

-- Choferes que no deben escribir
set local role authenticated;
select pg_temp.login('d2');
select throws_ok(pg_temp.ping(2), '42501', null, 'chofer con membresía inactiva no escribe');
select pg_temp.login('d3');
select throws_ok(pg_temp.ping(3), '42501', null, 'chofer con perfil inactivo no escribe');
select pg_temp.login('d4');
select throws_ok(pg_temp.ping(4), '42501', null, 'chofer de viaje cancelado no escribe');
select pg_temp.login('e1');
select throws_ok(pg_temp.ping(1), '42501', null, 'dueño de la empresa no escribe en el viaje');
select pg_temp.login('d1');
select throws_ok(pg_temp.ping(1, 'bbb'), '23503', null, 'chofer no mueve la muestra a otra empresa (FK)');
select throws_ok(pg_temp.ping(2), '42501', null, 'chofer no escribe en un viaje ajeno en curso');
select throws_ok(format('insert into %s (operator_id, trip_id, location) values
  (%L, %L, extensions.st_geogfromtext(%L))', pg_temp.part(), '00000000-0000-0000-0000-0000000a3aaa',
  '00000000-0000-0000-0000-0000000a3401', 'SRID=4326;POINT(-84.1 9.9)'), '42501', null,
  'chofer no escribe directo en la partición');
select throws_ok(format('delete from %s', pg_temp.part()), '42501', null, 'chofer no borra en la partición');
select throws_ok(format('truncate %s', pg_temp.part()), '42501', null, 'chofer no trunca la partición');
select throws_ok('truncate public.location_pings', '42501', null, 'chofer no trunca location_pings');
select throws_ok($$insert into public.location_pings (operator_id, trip_id, location) values
  ('00000000-0000-0000-0000-0000000a3aaa', '00000000-0000-0000-0000-0000000a3401', null)$$, '23502', null,
  'ubicación nula rechazada');
select throws_ok(pg_temp.ping(1, 'aaa', 'LINESTRING(-84.1 9.9, -84.2 9.8)'), null, null, 'solo puntos');
select lives_ok(pg_temp.ping(1, 'aaa', 'POINT(180 -90)'), 'extremos válidos se aceptan');

-- Funciones privadas
select throws_ok($$select private.create_location_pings_partition('2031-01-01')$$, '42501', null,
  'cliente no crea particiones');
select throws_ok($$select private.purge_location_pings('2099-01-01')$$, '42501', null, 'cliente no purga');

-- Padres inactivos no leen; el activo sí
select pg_temp.login('c2');
select is_empty('select 1 from public.location_pings', 'padre con vínculo inactivo no lee');
select pg_temp.login('c3');
select is_empty('select 1 from public.location_pings', 'padre con perfil inactivo no lee');
select pg_temp.login('c4');
select is_empty('select 1 from public.location_pings', 'padre de niño inactivo no lee');
select pg_temp.login('c1');
select is((select count(*) from public.location_pings), 2::bigint, 'padre activo lee las muestras del viaje');
select throws_ok(format('select 1 from %s', pg_temp.part()), '42501', null, 'padre no lee la partición');
select throws_ok($$update public.location_pings set location = location$$, '42501', null, 'padre no edita');
reset role;

-- Purga robusta a DateStyle y zona horaria de la sesión (corte 2020-02-03 12:00 UTC)
select private.ensure_location_pings_partitions('2020-01-15');
select private.ensure_location_pings_partitions('2020-02-15');
insert into public.location_pings (operator_id, trip_id, location, created_at)
select '00000000-0000-0000-0000-0000000a3aaa', '00000000-0000-0000-0000-0000000a3401',
  extensions.st_geogfromtext('SRID=4326;POINT(-84.1 9.9)'), t::timestamptz
from (values ('2020-01-20 08:00+00'), ('2020-02-03 11:00+00'), ('2020-02-03 13:00+00')) as p (t);
set local datestyle = 'SQL, DMY';
set local timezone = 'Asia/Tokyo';
select results_eq($$select * from private.purge_location_pings('2020-03-04 12:00+00')$$,
  $$values (1, 1::bigint)$$, 'purga con DateStyle/zona no UTC dropea enero y borra una fila de febrero');
reset datestyle;
reset timezone;
select is((select count(*) from public.location_pings where created_at < '2020-03-01'), 1::bigint,
  'queda solo la muestra posterior al corte');
select isnt(to_regclass(pg_temp.part()), null, 'la partición actual sigue existiendo');

select * from finish();
rollback;

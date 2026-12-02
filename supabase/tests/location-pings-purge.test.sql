-- ATDE-32-T02: la purga borra lo anterior a as_of - 30 días y conserva lo posterior; pg_cron la corre a diario.
-- Fechas simuladas en 2020: as_of 2020-03-10 12:00 UTC, corte 2020-02-09 12:00 UTC. Enero entero vence (se dropea);
-- febrero cruza el corte (se borran solo sus filas viejas); marzo queda intacto.
begin;
create extension if not exists pgtap with schema extensions;
select plan(10);

insert into auth.users (id, phone) values ('00000000-0000-0000-0000-0000000041d1', '50641100001');
insert into public.operators (id, name, country, currency, timezone) values
  ('00000000-0000-0000-0000-00000041aaaa', 'Busetas A', 'CR', 'CRC', 'America/Costa_Rica');
insert into public.memberships (profile_id, operator_id, role) values
  ('00000000-0000-0000-0000-0000000041d1', '00000000-0000-0000-0000-00000041aaaa', 'driver');
insert into public.vehicles (id, operator_id, plate, capacity) values
  ('00000000-0000-0000-0000-0000000411a1', '00000000-0000-0000-0000-00000041aaaa', 'VA', 20);
insert into public.schools (id, operator_id, name, location) values
  ('00000000-0000-0000-0000-0000000412a1', '00000000-0000-0000-0000-00000041aaaa', 'Colegio',
   extensions.st_setsrid(extensions.st_makepoint(-84.09, 9.93), 4326)::extensions.geography);
insert into public.routes (id, operator_id, school_id, vehicle_id, shift) values
  ('00000000-0000-0000-0000-0000000413a1', '00000000-0000-0000-0000-00000041aaaa',
   '00000000-0000-0000-0000-0000000412a1', '00000000-0000-0000-0000-0000000411a1', 'am');
insert into public.trips (id, operator_id, route_id, vehicle_id, driver_id, service_date) values
  ('00000000-0000-0000-0000-0000000414a1', '00000000-0000-0000-0000-00000041aaaa',
   '00000000-0000-0000-0000-0000000413a1', '00000000-0000-0000-0000-0000000411a1',
   '00000000-0000-0000-0000-0000000041d1', '2020-01-20');

select private.ensure_location_pings_partitions('2020-01-15');
select private.ensure_location_pings_partitions('2020-02-15');
insert into public.location_pings (operator_id, trip_id, location, created_at)
select '00000000-0000-0000-0000-00000041aaaa', '00000000-0000-0000-0000-0000000414a1',
  extensions.st_setsrid(extensions.st_makepoint(-84.1, 9.9), 4326)::extensions.geography, t::timestamptz
from (values ('2020-01-20 08:00+00'), ('2020-02-09 11:59:59.999999+00'), ('2020-02-09 12:00+00'),
  ('2020-02-20 08:00+00'), ('2020-03-05 08:00+00')) as p (t);

select results_eq($$select * from private.purge_location_pings('2020-03-10 12:00+00')$$,
  $$values (1, 1::bigint)$$, 'purga dropea el mes vencido y borra una fila de febrero');
select is(to_regclass('private.location_pings_y2020m01'), null, 'la partición de enero ya no existe');
select is(to_regclass('private.location_pings_y2020m02')::text, 'private.location_pings_y2020m02',
  'la partición que cruza el corte se conserva');
select results_eq($$select created_at from public.location_pings order by created_at$$,
  $$values ('2020-02-09 12:00+00'::timestamptz), ('2020-02-20 08:00+00'::timestamptz),
    ('2020-03-05 08:00+00'::timestamptz)$$, 'borra justo antes del corte y conserva desde el corte');
select results_eq($$select * from private.purge_location_pings('2020-03-10 12:00+00')$$,
  $$values (0, 0::bigint)$$, 'repetir la purga es idempotente');
select isnt(to_regclass(to_char(now() at time zone 'UTC', '"private.location_pings_y"YYYY"m"MM')), null,
  'la purga no toca la partición del mes actual');

set local role authenticated;
select throws_ok($$select private.purge_location_pings()$$, '42501', null, 'cliente no llama la purga');
reset role;
set local role anon;
select throws_ok($$select private.purge_location_pings()$$, '42501', null, 'anon no llama la purga');
reset role;

select has_extension('pg_cron', 'pg_cron instalado');
select results_eq($$select jobname::text, schedule, command from cron.job
  where jobname like 'location-pings-%' order by jobname$$,
  $$values ('location-pings-partitions', '0 3 * * *', 'select private.ensure_location_pings_partitions()'),
    ('location-pings-purge', '30 3 * * *', 'select private.purge_location_pings()')$$,
  'pg_cron tiene los jobs diarios de particiones y purga');

select * from finish();
rollback;

-- ATDE-31-T07: "hoy" del chofer es la fecha local de la empresa, nunca la fecha UTC.
-- D chofer en K (UTC+14) e Y (UTC-12): a cualquier hora al menos una difiere de la fecha UTC.
-- Por empresa: viaje en su "hoy" (visible) y, si difiere, otro en la fecha UTC (invisible).
begin;
create extension if not exists pgtap with schema extensions;
select plan(3);

insert into auth.users (id, phone) values ('00000000-0000-0000-0000-0000000038d1', '50638000001');
insert into public.operators (id, name, country, currency, timezone) values
  ('00000000-0000-0000-0000-00000038cccc', 'Busetas K', 'KI', 'AUD', 'Pacific/Kiritimati'),
  ('00000000-0000-0000-0000-00000038eeee', 'Busetas Y', 'US', 'USD', 'Etc/GMT+12');
insert into public.memberships (profile_id, operator_id, role)
select '00000000-0000-0000-0000-0000000038d1', ('00000000-0000-0000-0000-00000038' || o)::uuid, 'driver'
from (values ('cccc'), ('eeee')) as m (o);
insert into public.vehicles (id, operator_id, plate, capacity)
select ('00000000-0000-0000-0000-0000000381' || o)::uuid, ('00000000-0000-0000-0000-00000038' || o || o)::uuid,
  'V' || o, 20
from (values ('cc'), ('ee')) as v (o);
insert into public.schools (id, operator_id, name, location)
select ('00000000-0000-0000-0000-0000000382' || o)::uuid, ('00000000-0000-0000-0000-00000038' || o || o)::uuid,
  'Colegio', extensions.st_setsrid(extensions.st_makepoint(-84.09, 9.93), 4326)::extensions.geography
from (values ('cc'), ('ee')) as s (o);
insert into public.routes (id, operator_id, school_id, vehicle_id, shift)
select ('00000000-0000-0000-0000-000000383' || o || n)::uuid, ('00000000-0000-0000-0000-00000038' || o || o)::uuid,
  ('00000000-0000-0000-0000-0000000382' || o)::uuid, ('00000000-0000-0000-0000-0000000381' || o)::uuid, 'am'
from (values ('cc'), ('ee')) as x (o), generate_series(1, 2) as n;
-- n = 1: viaje del "hoy" de la empresa; n = 2: viaje en la fecha UTC, solo si difiere.
insert into public.trips (id, operator_id, route_id, vehicle_id, driver_id, service_date)
select ('00000000-0000-0000-0000-000000384' || o || n)::uuid, r.operator_id, r.id, r.vehicle_id,
  '00000000-0000-0000-0000-0000000038d1', d
from (values ('cc'), ('ee')) as x (o), generate_series(1, 2) as n,
  lateral (select * from public.routes where id = ('00000000-0000-0000-0000-000000383' || o || n)::uuid) as r,
  lateral (select case n when 1 then private.operator_today(r.operator_id)
    else (now() at time zone 'UTC')::date end as d) as dd
where n = 1 or d <> private.operator_today(r.operator_id);

select cmp_ok((select count(*) from public.trips), '>=', 3::bigint, 'hay al menos un viaje en fecha UTC distinta de hoy');

set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-0000000038d1","role":"authenticated"}';
select set_eq('select id from public.trips', $$values ('00000000-0000-0000-0000-000000384cc1'::uuid),
  ('00000000-0000-0000-0000-000000384ee1'::uuid)$$, 'chofer ve sus viajes del hoy local de cada empresa');
select is_empty($$select 1 from public.trips where id in ('00000000-0000-0000-0000-000000384cc2',
  '00000000-0000-0000-0000-000000384ee2')$$, 'chofer no ve viajes de la fecha UTC');
reset role;

select * from finish();
rollback;

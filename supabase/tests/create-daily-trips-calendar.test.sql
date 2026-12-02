-- ATDE-33-T01: días sin clases en calendar_days. Empresa A (Costa Rica): colegios 1 y 2, ruta por colegio.
-- 10-mar feriado de A; 11-mar feriado del colegio 1; 12-mar feriado inactivo de A y feriado activo de B.
begin;
create extension if not exists pgtap with schema extensions;
select plan(7);

insert into auth.users (id, phone) values ('00000000-0000-0000-0000-0000000033a1', '50633000001');
insert into public.operators (id, name, country, currency, timezone) values
  ('00000000-0000-0000-0000-00000033aaaa', 'Busetas A', 'CR', 'CRC', 'America/Costa_Rica'),
  ('00000000-0000-0000-0000-00000033bbbb', 'Busetas B', 'CR', 'CRC', 'America/Costa_Rica');
insert into public.memberships (profile_id, operator_id, role) values
  ('00000000-0000-0000-0000-0000000033a1', '00000000-0000-0000-0000-00000033aaaa', 'driver');
insert into public.vehicles (id, operator_id, plate, capacity, default_driver_id) values
  ('00000000-0000-0000-0000-0000000331a1', '00000000-0000-0000-0000-00000033aaaa', 'VA', 20,
   '00000000-0000-0000-0000-0000000033a1');
insert into public.schools (id, operator_id, name, location)
select ('00000000-0000-0000-0000-0000000332' || s)::uuid, '00000000-0000-0000-0000-00000033aaaa',
  'Colegio', extensions.st_setsrid(extensions.st_makepoint(-84.09, 9.93), 4326)::extensions.geography
from (values ('a1'), ('a2')) as x (s);
insert into public.routes (id, operator_id, school_id, vehicle_id, shift)
select ('00000000-0000-0000-0000-0000000333' || s)::uuid, '00000000-0000-0000-0000-00000033aaaa',
  ('00000000-0000-0000-0000-0000000332' || s)::uuid, '00000000-0000-0000-0000-0000000331a1', 'am'
from (values ('a1'), ('a2')) as x (s);
insert into public.calendar_days (operator_id, day, school_id, active) values
  ('00000000-0000-0000-0000-00000033aaaa', '2026-03-10', null, true),
  ('00000000-0000-0000-0000-00000033aaaa', '2026-03-11', '00000000-0000-0000-0000-0000000332a1', true),
  ('00000000-0000-0000-0000-00000033aaaa', '2026-03-12', null, false),
  ('00000000-0000-0000-0000-00000033bbbb', '2026-03-12', null, true);

select is(private.create_daily_trips('2026-03-10 12:00+00'), 0, 'feriado de empresa: sin viajes');
select is((select count(*) from public.trips), 0::bigint, 'feriado de empresa no deja viajes');
select is(private.create_daily_trips('2026-03-11 12:00+00'), 1, 'feriado de colegio: solo la otra ruta');
select results_eq($$select route_id from public.trips where service_date = '2026-03-11'$$,
  $$values ('00000000-0000-0000-0000-0000000333a2'::uuid)$$, 'se salta solo la ruta del colegio en feriado');
select is(private.create_daily_trips('2026-03-12 12:00+00'), 2,
  'feriado inactivo y feriado de otra empresa no bloquean');
select ok(private.is_school_day('00000000-0000-0000-0000-00000033aaaa',
  '00000000-0000-0000-0000-0000000332a2', '2026-03-11'), 'otro colegio sí tiene clases el 11');
select ok(not private.is_school_day('00000000-0000-0000-0000-00000033aaaa',
  '00000000-0000-0000-0000-0000000332a2', '2026-03-10'), 'feriado de empresa aplica a todos los colegios');

select * from finish();
rollback;

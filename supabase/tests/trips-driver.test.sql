-- ATDE-31-T01: el chofer ve solo sus viajes de hoy (fecha local de la empresa), no cancelados y con membresía activa.
-- Empresa A: D y D2 drivers, DI driver que luego se desactiva. T1 D hoy, T2 D ayer, T3 D2 hoy, T4 D hoy cancelado,
-- T5 DI hoy. Empresas K (UTC+14) y P (UTC-11) prueban la zona horaria de "hoy".
begin;
create extension if not exists pgtap with schema extensions;
select plan(10);

insert into auth.users (id, phone)
select ('00000000-0000-0000-0000-0000000031' || u)::uuid, '5063110000' || n
from (values ('d1', 1), ('d2', 2), ('d3', 3)) as x (u, n);  -- d1 D, d2 D2, d3 DI
insert into public.operators (id, name, country, currency, timezone) values
  ('00000000-0000-0000-0000-00000031aaaa', 'Busetas A', 'CR', 'CRC', 'America/Costa_Rica'),
  ('00000000-0000-0000-0000-00000031cccc', 'Busetas K', 'KI', 'AUD', 'Pacific/Kiritimati'),
  ('00000000-0000-0000-0000-00000031dddd', 'Busetas P', 'AS', 'USD', 'Pacific/Pago_Pago');
insert into public.memberships (profile_id, operator_id, role)
select ('00000000-0000-0000-0000-0000000031' || p)::uuid, '00000000-0000-0000-0000-00000031aaaa', 'driver'
from (values ('d1'), ('d2'), ('d3')) as m (p);
insert into public.vehicles (id, operator_id, plate, capacity) values
  ('00000000-0000-0000-0000-0000000311a1', '00000000-0000-0000-0000-00000031aaaa', 'VA', 20);
insert into public.schools (id, operator_id, name, location) values
  ('00000000-0000-0000-0000-0000000312a1', '00000000-0000-0000-0000-00000031aaaa', 'Colegio',
   extensions.st_setsrid(extensions.st_makepoint(-84.09, 9.93), 4326)::extensions.geography);
insert into public.routes (id, operator_id, school_id, vehicle_id, shift)
select ('00000000-0000-0000-0000-0000000313a' || n)::uuid, '00000000-0000-0000-0000-00000031aaaa',
  '00000000-0000-0000-0000-0000000312a1', '00000000-0000-0000-0000-0000000311a1', 'am'
from generate_series(1, 5) as n;
insert into public.trips (id, operator_id, route_id, vehicle_id, driver_id, service_date, status)
select ('00000000-0000-0000-0000-0000000314a' || n)::uuid, '00000000-0000-0000-0000-00000031aaaa',
  ('00000000-0000-0000-0000-0000000313a' || n)::uuid, '00000000-0000-0000-0000-0000000311a1',
  ('00000000-0000-0000-0000-0000000031' || d)::uuid,
  private.operator_today('00000000-0000-0000-0000-00000031aaaa') - ago, s::public.trip_status
from (values (1, 'd1', 0, 'scheduled'), (2, 'd1', 1, 'completed'), (3, 'd2', 0, 'scheduled'),
  (4, 'd1', 0, 'cancelled'), (5, 'd3', 0, 'scheduled')) as t (n, d, ago, s);
update public.memberships set active = false where profile_id = '00000000-0000-0000-0000-0000000031d3';

select ok(private.operator_today('00000000-0000-0000-0000-00000031cccc')
  > private.operator_today('00000000-0000-0000-0000-00000031dddd'), 'hoy depende de la zona horaria de la empresa');

-- D
set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-0000000031d1","role":"authenticated"}';
select results_eq('select id from public.trips', $$values ('00000000-0000-0000-0000-0000000314a1'::uuid)$$,
  'chofer ve solo su viaje de hoy no cancelado');
select is_empty($$select 1 from public.trips where id = '00000000-0000-0000-0000-0000000314a2'$$,
  'chofer no ve su viaje de otro día');
select is_empty($$select 1 from public.trips where id = '00000000-0000-0000-0000-0000000314a3'$$,
  'chofer no ve viaje de otro chofer');
update public.trips set status = 'cancelled';
select throws_ok('delete from public.trips', '42501', null, 'chofer no borra viajes');
select throws_ok('select private.operator_today(operator_id) from public.trips', '42501', null,
  'cliente no llama operator_today');
reset role;

-- D2 y DI
set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-0000000031d2","role":"authenticated"}';
select results_eq('select id from public.trips', $$values ('00000000-0000-0000-0000-0000000314a3'::uuid)$$,
  'otro chofer ve solo su viaje');
reset role;
set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-0000000031d3","role":"authenticated"}';
select is_empty('select 1 from public.trips', 'chofer con membresía inactiva no ve su viaje');
reset role;

select is((select status::text from public.trips where id = '00000000-0000-0000-0000-0000000314a1'), 'scheduled',
  'chofer no edita viajes');

-- perfil desactivado
update public.profiles set active = false where id = '00000000-0000-0000-0000-0000000031d1';
set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-0000000031d1","role":"authenticated"}';
select is_empty('select 1 from public.trips', 'chofer con perfil inactivo no ve su viaje');
reset role;

select * from finish();
rollback;

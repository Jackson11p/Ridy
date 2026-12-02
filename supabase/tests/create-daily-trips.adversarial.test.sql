-- ATDE-33 adversariales: chofer con otro rol u otra empresa, viaje manual cancelado, frontera de medianoche,
-- parada histórica, zona horaria inválida al editar, staff sin permiso, aislamiento de lo creado hoy.
-- Empresa A (CR): d1 chofer; d2 owner A + chofer B (chofer A desactivado); 5f staff; c1 padre de K1.
-- RA1 (VA1, d1) K1; RA2 (VA2, d2); RA3 (VA3, d1) K3 con viaje manual cancelado el 9-mar. Empresa B: RB1 (VB1, d3) KB.
begin;
create extension if not exists pgtap with schema extensions;
select plan(17);

insert into auth.users (id, phone)
select ('00000000-0000-0000-0000-0000a33000' || u)::uuid, '50633900' || n
from (values ('d1', 11), ('d2', 12), ('d3', 13), ('5f', 14), ('c1', 15)) as x (u, n);
insert into public.operators (id, name, country, currency, timezone) values
  ('00000000-0000-0000-0000-0000a330aaaa', 'Busetas A', 'CR', 'CRC', 'America/Costa_Rica'),
  ('00000000-0000-0000-0000-0000a330bbbb', 'Busetas B', 'CR', 'CRC', 'America/Costa_Rica');
insert into public.memberships (profile_id, operator_id, role)
select ('00000000-0000-0000-0000-0000a33000' || p)::uuid, ('00000000-0000-0000-0000-0000a330' || o)::uuid,
  r::public.membership_role
from (values ('d1', 'aaaa', 'driver'), ('d2', 'aaaa', 'driver'), ('d2', 'aaaa', 'owner'),
  ('d2', 'bbbb', 'driver'), ('d3', 'bbbb', 'driver'), ('5f', 'aaaa', 'staff')) as m (p, o, r);
insert into public.vehicles (id, operator_id, plate, capacity, default_driver_id)
select ('00000000-0000-0000-0000-0000a33010' || v)::uuid, ('00000000-0000-0000-0000-0000a330' || o)::uuid,
  'V' || v, 20, ('00000000-0000-0000-0000-0000a33000' || d)::uuid
from (values ('a1', 'aaaa', 'd1'), ('a2', 'aaaa', 'd2'), ('a3', 'aaaa', 'd1'), ('b1', 'bbbb', 'd3'))
  as x (v, o, d);
insert into public.schools (id, operator_id, name, location)
select ('00000000-0000-0000-0000-0000a33020' || s)::uuid, ('00000000-0000-0000-0000-0000a330' || o)::uuid,
  'Colegio', extensions.st_setsrid(extensions.st_makepoint(-84.09, 9.93), 4326)::extensions.geography
from (values ('aa', 'aaaa'), ('bb', 'bbbb')) as x (s, o);
insert into public.routes (id, operator_id, school_id, vehicle_id, shift)
select ('00000000-0000-0000-0000-0000a33030' || r)::uuid, ('00000000-0000-0000-0000-0000a330' || o)::uuid,
  ('00000000-0000-0000-0000-0000a33020' || s)::uuid, ('00000000-0000-0000-0000-0000a33010' || r)::uuid, 'am'
from (values ('a1', 'aaaa', 'aa'), ('a2', 'aaaa', 'aa'), ('a3', 'aaaa', 'aa'), ('b1', 'bbbb', 'bb'))
  as x (r, o, s);
insert into public.students (id, operator_id, school_id, full_name)
select ('00000000-0000-0000-0000-0000a33040' || k)::uuid, ('00000000-0000-0000-0000-0000a330' || o)::uuid,
  ('00000000-0000-0000-0000-0000a33020' || s)::uuid, 'Niño'
from (values ('a1', 'aaaa', 'aa'), ('a3', 'aaaa', 'aa'), ('b1', 'bbbb', 'bb')) as x (k, o, s);
-- K1 tiene una parada histórica inactiva y una activa en RA1.
insert into public.route_stops (operator_id, route_id, student_id, location, stop_order, active)
select ('00000000-0000-0000-0000-0000a330' || o)::uuid, ('00000000-0000-0000-0000-0000a33030' || r)::uuid,
  ('00000000-0000-0000-0000-0000a33040' || k)::uuid,
  extensions.st_setsrid(extensions.st_makepoint(-84.1, 9.9), 4326)::extensions.geography, n, a
from (values ('aaaa', 'a1', 'a1', 1, false), ('aaaa', 'a1', 'a1', 2, true), ('aaaa', 'a3', 'a3', 1, true),
  ('bbbb', 'b1', 'b1', 1, true)) as x (o, r, k, n, a);
insert into public.guardians (operator_id, student_id, profile_id, relationship)
values ('00000000-0000-0000-0000-0000a330aaaa', '00000000-0000-0000-0000-0000a33040a1',
  '00000000-0000-0000-0000-0000a33000c1', 'mother');
-- Viaje manual de RA3 el 9-mar, cancelado y con d2 de chofer (válido al crearlo).
insert into public.trips (id, operator_id, route_id, vehicle_id, driver_id, service_date, status) values
  ('00000000-0000-0000-0000-0000a3305a03', '00000000-0000-0000-0000-0000a330aaaa',
   '00000000-0000-0000-0000-0000a33030a3', '00000000-0000-0000-0000-0000a33010a3',
   '00000000-0000-0000-0000-0000a33000d2', '2026-03-09', 'cancelled');
-- d2 deja de ser chofer de A, pero sigue owner de A y chofer activo de B.
update public.memberships set active = false
where profile_id = '00000000-0000-0000-0000-0000a33000d2' and operator_id = '00000000-0000-0000-0000-0000a330aaaa'
  and role = 'driver';

-- 05:59:59 UTC = 9-mar 23:59:59 en Costa Rica.
select is(private.create_daily_trips('2026-03-10 05:59:59+00'), 2,
  'un segundo antes de la medianoche local: RA1 y RB1 del 9-mar (RA2 sin chofer de A, RA3 ya existe)');
select is((select count(*) from public.trips where route_id = '00000000-0000-0000-0000-0000a33030a2'), 0::bigint,
  'chofer que solo es owner de A o chofer de B no arma viaje en A');
select results_eq($$select status::text, driver_id from public.trips
  where route_id = '00000000-0000-0000-0000-0000a33030a3'$$,
  $$values ('cancelled', '00000000-0000-0000-0000-0000a33000d2'::uuid)$$,
  'viaje manual cancelado no se pisa ni se duplica');
select is((select count(*) from public.attendance where trip_id = '00000000-0000-0000-0000-0000a3305a03'),
  0::bigint, 'viaje cancelado no recibe asistencias');
select is((select count(*) from public.attendance where student_id = '00000000-0000-0000-0000-0000a33040a1'),
  1::bigint, 'parada histórica inactiva no duplica la asistencia');
select is(private.create_daily_trips('2026-03-10 06:00:00+00'), 3, 'en la medianoche local exacta: día nuevo');
select is((select count(*) from public.trips where service_date = '2026-03-10'), 3::bigint,
  'los tres viajes son del 10-mar');

-- Zona horaria al editar: solo nombres exactos; staff no la cambia.
set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-0000a33000d2","role":"authenticated"}';
select throws_ok($$update public.operators set timezone = '' where id = '00000000-0000-0000-0000-0000a330aaaa'$$,
  '22023', null, 'zona vacía rechazada');
select throws_ok($$update public.operators set timezone = 'america/costa_rica'
  where id = '00000000-0000-0000-0000-0000a330aaaa'$$, '22023', null, 'zona en minúsculas rechazada');
select throws_ok($$update public.operators set timezone = ' America/Costa_Rica'
  where id = '00000000-0000-0000-0000-0000a330aaaa'$$, '22023', null, 'zona con espacio rechazada');
select throws_ok($$update public.operators set timezone = '+05' where id = '00000000-0000-0000-0000-0000a330aaaa'$$,
  '22023', null, 'desfase suelto rechazado');
set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-0000a330005f","role":"authenticated"}';
update public.operators set timezone = 'Pacific/Kiritimati' where id = '00000000-0000-0000-0000-0000a330aaaa';
select throws_ok($$select private.create_trips_for_day('00000000-0000-0000-0000-0000a330aaaa', '2026-03-11')$$,
  '42501', null, 'staff no arma viajes a mano');
reset role;
select is((select timezone from public.operators where id = '00000000-0000-0000-0000-0000a330aaaa'),
  'America/Costa_Rica', 'staff no cambia la zona horaria');
select is((select bool_or(has_function_privilege('service_role', f, 'execute'))
  from unnest(array['private.create_trips_for_day(uuid, date)', 'private.create_attendance_for_day(uuid, date)',
    'private.create_daily_trips(timestamptz)']) f), false, 'service_role tampoco ejecuta las funciones');

-- Aislamiento de lo creado hoy (las políticas usan el día real).
select private.create_daily_trips(now());
set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-0000a33000d1","role":"authenticated"}';
select is((select count(*) from public.attendance where student_id = '00000000-0000-0000-0000-0000a33040b1'),
  0::bigint, 'chofer de A no ve niños de B');
set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-0000a33000d3","role":"authenticated"}';
select is((select count(*) from public.trips where operator_id = '00000000-0000-0000-0000-0000a330aaaa'), 0::bigint,
  'chofer de B no ve viajes de A');
set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-0000a33000c1","role":"authenticated"}';
select is((select count(*) from public.trips where route_id <> '00000000-0000-0000-0000-0000a33030a1'), 0::bigint,
  'padre de K1 no ve viajes de otras rutas creados hoy');
reset role;

select * from finish();
rollback;

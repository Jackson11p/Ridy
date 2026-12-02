-- ATDE-33-T01: lo inactivo no genera viaje ni asistencia, y una ruta rota no tumba las demás.
-- Empresa A (Costa Rica): r1 sana; r2 inactiva; r3 buseta inactiva; r4 sin chofer habitual;
-- r5 chofer con membresía inactiva; r6 chofer con perfil inactivo; r7 colegio inactivo.
-- Empresa C inactiva con ruta sana. Empresa D con zona horaria inválida (ATDE-33-T03).
begin;
create extension if not exists pgtap with schema extensions;
select plan(3);

insert into auth.users (id, phone)
select ('00000000-0000-0000-0000-0000000033' || u)::uuid, '5063300000' || n
from (values ('a1', 1), ('a5', 5), ('a6', 6), ('c1', 7)) as x (u, n);
insert into public.operators (id, name, country, currency, timezone) values
  ('00000000-0000-0000-0000-00000033aaaa', 'Busetas A', 'CR', 'CRC', 'America/Costa_Rica'),
  ('00000000-0000-0000-0000-00000033cccc', 'Busetas C', 'CR', 'CRC', 'America/Costa_Rica'),
  ('00000000-0000-0000-0000-00000033dddd', 'Busetas D', 'CR', 'CRC', 'Mars/Base');
insert into public.memberships (profile_id, operator_id, role)
select ('00000000-0000-0000-0000-0000000033' || u)::uuid, ('00000000-0000-0000-0000-00000033' || o)::uuid,
  'driver'
from (values ('a1', 'aaaa'), ('a5', 'aaaa'), ('a6', 'aaaa'), ('c1', 'cccc')) as x (u, o);
insert into public.vehicles (id, operator_id, plate, capacity, default_driver_id)
select ('00000000-0000-0000-0000-0000000331' || v)::uuid, ('00000000-0000-0000-0000-00000033' || o)::uuid,
  'V' || v, 20, ('00000000-0000-0000-0000-0000000033' || d)::uuid
from (values ('a1', 'aaaa', 'a1'), ('a3', 'aaaa', 'a1'), ('a5', 'aaaa', 'a5'), ('a6', 'aaaa', 'a6'),
  ('c1', 'cccc', 'c1')) as x (v, o, d);
insert into public.vehicles (id, operator_id, plate, capacity) values
  ('00000000-0000-0000-0000-0000000331a4', '00000000-0000-0000-0000-00000033aaaa', 'Va4', 20);
insert into public.schools (id, operator_id, name, location)
select ('00000000-0000-0000-0000-0000000332' || s)::uuid, ('00000000-0000-0000-0000-00000033' || o)::uuid,
  'Colegio', extensions.st_setsrid(extensions.st_makepoint(-84.09, 9.93), 4326)::extensions.geography
from (values ('a1', 'aaaa'), ('a7', 'aaaa'), ('c1', 'cccc')) as x (s, o);
insert into public.routes (id, operator_id, school_id, vehicle_id, shift)
select ('00000000-0000-0000-0000-0000000333' || r)::uuid, ('00000000-0000-0000-0000-00000033' || o)::uuid,
  ('00000000-0000-0000-0000-0000000332' || o2)::uuid, ('00000000-0000-0000-0000-0000000331' || v)::uuid, 'am'
from (values ('a1', 'aaaa', 'a1', 'a1'), ('a2', 'aaaa', 'a1', 'a1'), ('a3', 'aaaa', 'a1', 'a3'),
  ('a4', 'aaaa', 'a1', 'a4'), ('a5', 'aaaa', 'a1', 'a5'), ('a6', 'aaaa', 'a1', 'a6'),
  ('a7', 'aaaa', 'a7', 'a1'), ('c1', 'cccc', 'c1', 'c1')) as x (r, o, o2, v);
insert into public.students (id, operator_id, school_id, full_name)
select ('00000000-0000-0000-0000-0000000334' || k)::uuid, ('00000000-0000-0000-0000-00000033' || o)::uuid,
  ('00000000-0000-0000-0000-0000000332' || s)::uuid, 'Niño'
from (values ('a1', 'aaaa', 'a1'), ('a2', 'aaaa', 'a1'), ('a3', 'aaaa', 'a1'), ('c1', 'cccc', 'c1'))
  as x (k, o, s);
-- r1: a1 sano, a2 niño inactivo, a3 parada inactiva.
insert into public.route_stops (operator_id, route_id, student_id, location, stop_order)
select ('00000000-0000-0000-0000-00000033' || o)::uuid, ('00000000-0000-0000-0000-0000000333' || r)::uuid,
  ('00000000-0000-0000-0000-0000000334' || k)::uuid,
  extensions.st_setsrid(extensions.st_makepoint(-84.1, 9.9), 4326)::extensions.geography, n
from (values ('aaaa', 'a1', 'a1', 1), ('aaaa', 'a1', 'a2', 2), ('aaaa', 'a1', 'a3', 3), ('cccc', 'c1', 'c1', 1))
  as x (o, r, k, n);

update public.routes set active = false where id = '00000000-0000-0000-0000-0000000333a2';
update public.vehicles set active = false where id = '00000000-0000-0000-0000-0000000331a3';
update public.memberships set active = false where profile_id = '00000000-0000-0000-0000-0000000033a5';
update public.profiles set active = false where id = '00000000-0000-0000-0000-0000000033a6';
update public.students set active = false where id = '00000000-0000-0000-0000-0000000334a2';
update public.route_stops set active = false where student_id = '00000000-0000-0000-0000-0000000334a3';
update public.operators set active = false where id = '00000000-0000-0000-0000-00000033cccc';
update public.schools set active = false where id = '00000000-0000-0000-0000-0000000332a7';

select lives_ok($$select private.create_daily_trips('2026-03-10 12:00+00')$$, 'rutas rotas y zona horaria inválida no tumban el lote');
select results_eq($$select route_id from public.trips$$,
  $$values ('00000000-0000-0000-0000-0000000333a1'::uuid)$$, 'solo la ruta sana de la empresa activa tiene viaje');
select results_eq($$select student_id from public.attendance$$,
  $$values ('00000000-0000-0000-0000-0000000334a1'::uuid)$$, 'solo el niño activo con parada activa');

select * from finish();
rollback;

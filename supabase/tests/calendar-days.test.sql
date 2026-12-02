-- ATDE-31-T04: días sin clases (calendar_days) por empresa o colegio; único activo por día; RLS solo owner/staff.
-- Empresa A: O owner, S staff, D driver, C1 encargado de K1. B: X owner.
begin;
create extension if not exists pgtap with schema extensions;
select plan(15);

insert into auth.users (id, phone)
select ('00000000-0000-0000-0000-0000000034' || u)::uuid, '5063400000' || n
from (values ('a1', 1), ('a2', 2), ('a3', 3), ('c1', 4), ('b1', 5)) as x (u, n);
insert into public.operators (id, name, country, currency, timezone) values
  ('00000000-0000-0000-0000-00000034aaaa', 'Busetas A', 'CR', 'CRC', 'America/Costa_Rica'),
  ('00000000-0000-0000-0000-00000034bbbb', 'Busetas B', 'CR', 'CRC', 'America/Costa_Rica');
insert into public.memberships (profile_id, operator_id, role)
select ('00000000-0000-0000-0000-0000000034' || p)::uuid, ('00000000-0000-0000-0000-00000034' || o)::uuid,
  r::public.membership_role
from (values ('a1', 'aaaa', 'owner'), ('a2', 'aaaa', 'staff'), ('a3', 'aaaa', 'driver'),
  ('b1', 'bbbb', 'owner')) as m (p, o, r);
insert into public.schools (id, operator_id, name, location)
select ('00000000-0000-0000-0000-0000000342' || s)::uuid, ('00000000-0000-0000-0000-00000034' || o)::uuid,
  'Colegio', extensions.st_setsrid(extensions.st_makepoint(-84.09, 9.93), 4326)::extensions.geography
from (values ('a1', 'aaaa'), ('b1', 'bbbb')) as x (s, o);
insert into public.students (id, operator_id, school_id, full_name) values
  ('00000000-0000-0000-0000-0000000345a1', '00000000-0000-0000-0000-00000034aaaa',
   '00000000-0000-0000-0000-0000000342a1', 'K1');
insert into public.guardians (operator_id, student_id, profile_id, relationship) values
  ('00000000-0000-0000-0000-00000034aaaa', '00000000-0000-0000-0000-0000000345a1',
   '00000000-0000-0000-0000-0000000034c1', 'mother');

-- O: owner de A
set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-0000000034a1","role":"authenticated"}';
select lives_ok($$insert into public.calendar_days (operator_id, day, reason) values
  ('00000000-0000-0000-0000-00000034aaaa', '2026-12-25', 'Navidad')$$, 'owner marca feriado de la empresa');
select throws_ok($$insert into public.calendar_days (operator_id, day) values
  ('00000000-0000-0000-0000-00000034aaaa', '2026-12-25')$$, '23505', null, 'un día activo por empresa');
select lives_ok($$insert into public.calendar_days (operator_id, day, school_id) values
  ('00000000-0000-0000-0000-00000034aaaa', '2026-12-25', '00000000-0000-0000-0000-0000000342a1')$$,
  'owner marca el mismo día para un colegio');
select throws_ok($$insert into public.calendar_days (operator_id, day, school_id) values
  ('00000000-0000-0000-0000-00000034aaaa', '2026-12-25', '00000000-0000-0000-0000-0000000342a1')$$,
  '23505', null, 'un día activo por colegio');
select throws_ok($$insert into public.calendar_days (operator_id, day, school_id) values
  ('00000000-0000-0000-0000-00000034aaaa', '2026-12-26', '00000000-0000-0000-0000-0000000342b1')$$,
  '23503', null, 'colegio de otra empresa no se usa');
select lives_ok($$update public.calendar_days set active = false where school_id is null$$,
  'owner desactiva el feriado');
select lives_ok($$insert into public.calendar_days (operator_id, day) values
  ('00000000-0000-0000-0000-00000034aaaa', '2026-12-25')$$, 'desactivado: se puede volver a marcar');
select throws_ok($$update public.calendar_days set day = '2026-12-31'$$, '42501', null, 'el día es fijo');
select throws_ok('delete from public.calendar_days', '42501', null, 'owner no borra días');
reset role;

-- S: staff de A
set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-0000000034a2","role":"authenticated"}';
select is((select count(*) from public.calendar_days), 3::bigint, 'staff ve los días de su empresa');
reset role;

-- X: owner de B
set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-0000000034b1","role":"authenticated"}';
select is_empty('select 1 from public.calendar_days', 'otra empresa no ve días');
select throws_ok($$insert into public.calendar_days (operator_id, day) values
  ('00000000-0000-0000-0000-00000034aaaa', '2026-12-31')$$, '42501', null, 'otra empresa no marca días ajenos');
reset role;

-- D y C1: chofer y padre no ven ni escriben
set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-0000000034a3","role":"authenticated"}';
select is_empty('select 1 from public.calendar_days', 'chofer no ve días');
reset role;
set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-0000000034c1","role":"authenticated"}';
select is_empty('select 1 from public.calendar_days', 'padre no ve días');
reset role;

-- anon
set local role anon;
select throws_ok('select 1 from public.calendar_days', '42501', null, 'anon no ve días');
reset role;

select * from finish();
rollback;

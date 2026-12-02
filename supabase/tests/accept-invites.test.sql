-- ATDE-27-T01: accept_invites vincula por teléfono confirmado; solo service_role la ejecuta.
-- Empresas: A y B activas, C inactiva. OA/OB owners. Teléfonos invitados:
-- P confirmado (encargado en A y B), D confirmado (chofer en A), U sin confirmar, I perfil inactivo,
-- Q vínculo inactivo previo, R vínculo activo previo.
begin;
create extension if not exists pgtap with schema extensions;
select plan(27);

insert into auth.users (id, phone, phone_confirmed_at) values
  ('00000000-0000-0000-0000-0000000027a1', '50627000101', now()),  -- OA
  ('00000000-0000-0000-0000-0000000027b1', '50627000102', now()),  -- OB
  ('00000000-0000-0000-0000-000000002701', '50627000001', now()),  -- P
  ('00000000-0000-0000-0000-000000002704', '50627000004', now()),  -- D
  ('00000000-0000-0000-0000-000000002702', '50627000002', null),   -- U
  ('00000000-0000-0000-0000-000000002703', '50627000003', now()),  -- I
  ('00000000-0000-0000-0000-000000002705', '50627000005', now()),  -- Q
  ('00000000-0000-0000-0000-000000002706', '50627000006', now());  -- R
update public.profiles set active = false where id = '00000000-0000-0000-0000-000000002703';
insert into public.operators (id, name, country, currency, timezone, active) values
  ('00000000-0000-0000-0000-00000027aaaa', 'Busetas A', 'CR', 'CRC', 'America/Costa_Rica', true),
  ('00000000-0000-0000-0000-00000027bbbb', 'Busetas B', 'CR', 'CRC', 'America/Costa_Rica', true),
  ('00000000-0000-0000-0000-00000027cccc', 'Busetas C', 'CR', 'CRC', 'America/Costa_Rica', false);
insert into public.memberships (profile_id, operator_id, role) values
  ('00000000-0000-0000-0000-0000000027a1', '00000000-0000-0000-0000-00000027aaaa', 'owner'),
  ('00000000-0000-0000-0000-0000000027b1', '00000000-0000-0000-0000-00000027bbbb', 'owner'),
  ('00000000-0000-0000-0000-0000000027a1', '00000000-0000-0000-0000-00000027cccc', 'owner');
insert into public.schools (id, operator_id, name, location)
select id::uuid, op::uuid, 'Colegio',
  extensions.st_setsrid(extensions.st_makepoint(-84.09, 9.93), 4326)::extensions.geography
from (values ('00000000-0000-0000-0000-0000000271a1', '00000000-0000-0000-0000-00000027aaaa'),
  ('00000000-0000-0000-0000-0000000271b1', '00000000-0000-0000-0000-00000027bbbb')) as s (id, op);
-- S1..S6 en A (S2 se desactiva tras invitar), SB en B.
insert into public.students (id, operator_id, school_id, full_name)
select ('00000000-0000-0000-0000-0000000272a' || n)::uuid, '00000000-0000-0000-0000-00000027aaaa',
  '00000000-0000-0000-0000-0000000271a1', 'S' || n
from generate_series(1, 6) as n;
insert into public.students (id, operator_id, school_id, full_name) values
  ('00000000-0000-0000-0000-0000000272b1', '00000000-0000-0000-0000-00000027bbbb',
   '00000000-0000-0000-0000-0000000271b1', 'SB');
insert into public.guardians (operator_id, student_id, profile_id, relationship, active) values
  ('00000000-0000-0000-0000-00000027aaaa', '00000000-0000-0000-0000-0000000272a1',
   '00000000-0000-0000-0000-000000002705', 'father', false),  -- Q inactivo
  ('00000000-0000-0000-0000-00000027aaaa', '00000000-0000-0000-0000-0000000272a1',
   '00000000-0000-0000-0000-000000002706', 'mother', true);   -- R activo
insert into public.invitations
  (id, operator_id, phone, role, student_id, relationship, invited_by, expires_at, accepted_at, active)
select id::uuid, op::uuid, phone, role::public.membership_role, student::uuid,
  rel::public.guardian_relationship, '00000000-0000-0000-0000-0000000027a1', now() + exp::interval,
  acc::timestamptz, act
from (values
  ('00000000-0000-0000-0000-0000000273a1', '00000000-0000-0000-0000-00000027aaaa', '50627000001', null, '00000000-0000-0000-0000-0000000272a1', 'mother', '1 day', null, true),  -- 1 P feliz A
  ('00000000-0000-0000-0000-0000000273a2', '00000000-0000-0000-0000-00000027bbbb', '50627000001', null, '00000000-0000-0000-0000-0000000272b1', 'father', '1 day', null, true),  -- 2 P feliz B
  ('00000000-0000-0000-0000-0000000273a3', '00000000-0000-0000-0000-00000027aaaa', '50627000001', null, '00000000-0000-0000-0000-0000000272a3', 'mother', '-1 day', null, true), -- 3 vencida
  ('00000000-0000-0000-0000-0000000273a4', '00000000-0000-0000-0000-00000027aaaa', '50627000001', null, '00000000-0000-0000-0000-0000000272a4', 'mother', '1 day', '2026-01-01', true), -- 4 usada
  ('00000000-0000-0000-0000-0000000273a5', '00000000-0000-0000-0000-00000027aaaa', '50627000001', null, '00000000-0000-0000-0000-0000000272a5', 'mother', '1 day', null, false), -- 5 inactiva
  ('00000000-0000-0000-0000-0000000273a6', '00000000-0000-0000-0000-00000027aaaa', '50627000001', null, '00000000-0000-0000-0000-0000000272a2', 'mother', '1 day', null, true),  -- 6 estudiante inactivo
  ('00000000-0000-0000-0000-0000000273a7', '00000000-0000-0000-0000-00000027cccc', '50627000001', 'driver', null, null, '1 day', null, true),  -- 7 empresa inactiva
  ('00000000-0000-0000-0000-0000000273a8', '00000000-0000-0000-0000-00000027aaaa', '50627000004', 'driver', null, null, '1 day', null, true),  -- 8 D chofer
  ('00000000-0000-0000-0000-0000000273a9', '00000000-0000-0000-0000-00000027aaaa', '50627000002', null, '00000000-0000-0000-0000-0000000272a6', 'other', '1 day', null, true),  -- 9 U sin confirmar
  ('00000000-0000-0000-0000-0000000273b0', '00000000-0000-0000-0000-00000027aaaa', '50627000003', null, '00000000-0000-0000-0000-0000000272a6', 'other', '1 day', null, true),  -- 10 I perfil inactivo
  ('00000000-0000-0000-0000-0000000273b1', '00000000-0000-0000-0000-00000027aaaa', '50627000005', null, '00000000-0000-0000-0000-0000000272a1', 'father', '1 day', null, true),  -- 11 Q vínculo inactivo
  ('00000000-0000-0000-0000-0000000273b2', '00000000-0000-0000-0000-00000027aaaa', '50627000006', null, '00000000-0000-0000-0000-0000000272a1', 'mother', '1 day', null, true),  -- 12 R vínculo activo
  ('00000000-0000-0000-0000-0000000273b3', '00000000-0000-0000-0000-00000027aaaa', '50627000099', null, '00000000-0000-0000-0000-0000000272a6', 'other', '1 day', null, true)   -- 13 otro teléfono
) as v (id, op, phone, role, student, rel, exp, acc, act);
update public.students set active = false where id = '00000000-0000-0000-0000-0000000272a2';

-- forma y permisos
select ok((select prosecdef and proconfig @> array['search_path=""'] from pg_proc
  where oid = 'public.accept_invites(uuid)'::regprocedure),
  'accept_invites es security definer con search_path vacío');
select ok(not has_function_privilege('anon', 'public.accept_invites(uuid)', 'execute'), 'anon sin execute');
select ok(not has_function_privilege('authenticated', 'public.accept_invites(uuid)', 'execute'),
  'authenticated sin execute');
select ok(has_function_privilege('service_role', 'public.accept_invites(uuid)', 'execute'), 'service_role ejecuta');

set local role anon;
select throws_ok($$select public.accept_invites('00000000-0000-0000-0000-000000002701')$$,
  '42501', null, 'anon no acepta');
reset role;

set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-000000002701","role":"authenticated"}';
select throws_ok($$select public.accept_invites('00000000-0000-0000-0000-000000002701')$$,
  '42501', null, 'authenticated no acepta ni para sí');
select throws_ok($$insert into public.guardians (operator_id, student_id, profile_id, relationship)
  values ('00000000-0000-0000-0000-00000027aaaa', '00000000-0000-0000-0000-0000000272a6',
          '00000000-0000-0000-0000-000000002701', 'mother')$$,
  '42501', null, 'authenticated no inserta guardians');
select throws_ok($$insert into public.memberships (profile_id, operator_id, role)
  values ('00000000-0000-0000-0000-000000002701', '00000000-0000-0000-0000-00000027aaaa', 'driver')$$,
  '42501', null, 'authenticated no inserta memberships');
reset role;

set local role service_role;

-- P: encargado en A y B; ignora vencida, usada, inactiva, estudiante inactivo y empresa inactiva
select is(public.accept_invites('00000000-0000-0000-0000-000000002701'), 2, 'P vincula 2 (una por empresa)');
select results_eq($$select operator_id, student_id, relationship, active from public.guardians
  where profile_id = '00000000-0000-0000-0000-000000002701' order by operator_id$$,
  $$values ('00000000-0000-0000-0000-00000027aaaa'::uuid, '00000000-0000-0000-0000-0000000272a1'::uuid,
            'mother'::public.guardian_relationship, true),
           ('00000000-0000-0000-0000-00000027bbbb', '00000000-0000-0000-0000-0000000272b1', 'father', true)$$,
  'P queda encargado de S1 (A) y SB (B) con la relación de cada invitación');
select is((select count(*) from public.invitations where accepted_at is not null and id in
  ('00000000-0000-0000-0000-0000000273a1', '00000000-0000-0000-0000-0000000273a2')), 2::bigint,
  'las dos invitaciones aplicadas quedan aceptadas');
select is((select count(*) from public.invitations where accepted_at is null and id in
  ('00000000-0000-0000-0000-0000000273a3', '00000000-0000-0000-0000-0000000273a5',
   '00000000-0000-0000-0000-0000000273a6', '00000000-0000-0000-0000-0000000273a7')), 4::bigint,
  'vencida, inactiva, de estudiante inactivo y de empresa inactiva siguen sin aceptar');
select is((select accepted_at from public.invitations where id = '00000000-0000-0000-0000-0000000273a4'),
  '2026-01-01'::timestamptz, 'la usada no se toca');
select is((select count(*) from public.memberships
  where profile_id = '00000000-0000-0000-0000-000000002701'), 0::bigint, 'P no queda chofer en la empresa inactiva');

-- idempotencia
select is(public.accept_invites('00000000-0000-0000-0000-000000002701'), 0, 'segunda llamada vincula 0');
select is((select count(*) from public.guardians
  where profile_id = '00000000-0000-0000-0000-000000002701'), 2::bigint, 'sin vínculos duplicados');

-- D: chofer
select is(public.accept_invites('00000000-0000-0000-0000-000000002704'), 1, 'D vincula 1');
select results_eq($$select operator_id, role, active from public.memberships
  where profile_id = '00000000-0000-0000-0000-000000002704'$$,
  $$values ('00000000-0000-0000-0000-00000027aaaa'::uuid, 'driver'::public.membership_role, true)$$,
  'D queda chofer activo en A');

-- U sin confirmar, I perfil inactivo
select is(public.accept_invites('00000000-0000-0000-0000-000000002702'), 0, 'teléfono sin confirmar no vincula');
select is(public.accept_invites('00000000-0000-0000-0000-000000002703'), 0, 'perfil inactivo no vincula');
select is((select count(*) from public.guardians where profile_id in
  ('00000000-0000-0000-0000-000000002702', '00000000-0000-0000-0000-000000002703')), 0::bigint,
  'U e I sin vínculos');
select is((select count(*) from public.invitations where accepted_at is null and id in
  ('00000000-0000-0000-0000-0000000273a9', '00000000-0000-0000-0000-0000000273b0',
   '00000000-0000-0000-0000-0000000273b3')), 3::bigint,
  'invitaciones de U, I y de otro teléfono siguen pendientes');

-- Q vínculo inactivo: no se reactiva; R vínculo activo: se acepta sin duplicar
select is(public.accept_invites('00000000-0000-0000-0000-000000002705'), 0, 'Q vincula 0');
select is((select active from public.guardians where profile_id = '00000000-0000-0000-0000-000000002705'), false,
  'el vínculo inactivo de Q sigue inactivo');
select is((select accepted_at from public.invitations where id = '00000000-0000-0000-0000-0000000273b1'), null,
  'la invitación de Q queda pendiente');
select is(public.accept_invites('00000000-0000-0000-0000-000000002706'), 0, 'R vincula 0');
select isnt((select accepted_at from public.invitations where id = '00000000-0000-0000-0000-0000000273b2'), null,
  'la invitación de R queda aceptada');

reset role;
select * from finish();
rollback;

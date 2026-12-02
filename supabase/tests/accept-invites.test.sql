-- ATDE-27-T01/T04: accept_invites: permisos y vigencia. Vínculos previos y chofer en accept-invites-links.test.sql.
-- Empresas: A y B activas, C inactiva. OA/OB owners. P confirmado, invitado como encargado en A y B.
begin;
create extension if not exists pgtap with schema extensions;
select plan(22);

insert into auth.users (id, phone, phone_confirmed_at) values
  ('00000000-0000-0000-0000-0000000027a1', '50627000101', now()),  -- OA
  ('00000000-0000-0000-0000-0000000027b1', '50627000102', now()),  -- OB
  ('00000000-0000-0000-0000-000000002701', '50627000001', now());  -- P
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
-- S1..S5 en A (S2 se desactiva tras invitar), SB en B.
insert into public.students (id, operator_id, school_id, full_name)
select ('00000000-0000-0000-0000-0000000272a' || n)::uuid, '00000000-0000-0000-0000-00000027aaaa',
  '00000000-0000-0000-0000-0000000271a1', 'S' || n
from generate_series(1, 5) as n;
insert into public.students (id, operator_id, school_id, full_name) values
  ('00000000-0000-0000-0000-0000000272b1', '00000000-0000-0000-0000-00000027bbbb',
   '00000000-0000-0000-0000-0000000271b1', 'SB');
insert into public.invitations
  (id, operator_id, phone, role, student_id, relationship, invited_by, expires_at, accepted_at, active)
select id::uuid, op::uuid, '50627000001', role::public.membership_role, student::uuid,
  rel::public.guardian_relationship, '00000000-0000-0000-0000-0000000027a1', now() + exp::interval,
  acc::timestamptz, act
from (values
  ('00000000-0000-0000-0000-0000000273a1', '00000000-0000-0000-0000-00000027aaaa', null, '00000000-0000-0000-0000-0000000272a1', 'mother', '1 day', null, true),  -- 1 feliz A
  ('00000000-0000-0000-0000-0000000273a2', '00000000-0000-0000-0000-00000027bbbb', null, '00000000-0000-0000-0000-0000000272b1', 'father', '1 day', null, true),  -- 2 feliz B
  ('00000000-0000-0000-0000-0000000273a3', '00000000-0000-0000-0000-00000027aaaa', null, '00000000-0000-0000-0000-0000000272a3', 'mother', '-1 day', null, true), -- 3 vencida
  ('00000000-0000-0000-0000-0000000273a4', '00000000-0000-0000-0000-00000027aaaa', null, '00000000-0000-0000-0000-0000000272a4', 'mother', '1 day', '2026-01-01', true), -- 4 usada
  ('00000000-0000-0000-0000-0000000273a5', '00000000-0000-0000-0000-00000027aaaa', null, '00000000-0000-0000-0000-0000000272a5', 'mother', '1 day', null, false), -- 5 inactiva
  ('00000000-0000-0000-0000-0000000273a6', '00000000-0000-0000-0000-00000027aaaa', null, '00000000-0000-0000-0000-0000000272a2', 'mother', '1 day', null, true),  -- 6 estudiante inactivo
  ('00000000-0000-0000-0000-0000000273a7', '00000000-0000-0000-0000-00000027cccc', 'driver', null, null, '1 day', null, true)  -- 7 empresa inactiva
) as v (id, op, role, student, rel, exp, acc, act);
update public.students set active = false where id = '00000000-0000-0000-0000-0000000272a2';

-- forma y permisos
select ok((select prosecdef and proconfig @> array['search_path=""'] from pg_proc
  where oid = 'public.accept_invites(uuid)'::regprocedure),
  'accept_invites es security definer con search_path vacío');
select ok(not has_function_privilege('anon', 'public.accept_invites(uuid)', 'execute'), 'anon sin execute');
select ok(not has_function_privilege('authenticated', 'public.accept_invites(uuid)', 'execute'),
  'authenticated sin execute');
select ok(has_function_privilege('service_role', 'public.accept_invites(uuid)', 'execute'), 'service_role ejecuta');
select ok(not has_function_privilege('anon', 'private.link_invitation(uuid, public.invitations)', 'execute')
  and not has_function_privilege('authenticated', 'private.link_invitation(uuid, public.invitations)', 'execute'),
  'clientes no ejecutan el helper link_invitation');

set local role anon;
select throws_ok($$select public.accept_invites('00000000-0000-0000-0000-000000002701')$$,
  '42501', null, 'anon no acepta');
select throws_ok($$insert into public.guardians (operator_id, student_id, profile_id, relationship)
  values ('00000000-0000-0000-0000-00000027aaaa', '00000000-0000-0000-0000-0000000272a5',
          '00000000-0000-0000-0000-000000002701', 'mother')$$,
  '42501', null, 'anon no inserta guardians');
select throws_ok($$insert into public.memberships (profile_id, operator_id, role)
  values ('00000000-0000-0000-0000-000000002701', '00000000-0000-0000-0000-00000027aaaa', 'driver')$$,
  '42501', null, 'anon no inserta memberships');
reset role;

set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-000000002701","role":"authenticated"}';
select throws_ok($$select public.accept_invites('00000000-0000-0000-0000-000000002701')$$,
  '42501', null, 'authenticated no acepta ni para sí');
select throws_ok($$insert into public.guardians (operator_id, student_id, profile_id, relationship)
  values ('00000000-0000-0000-0000-00000027aaaa', '00000000-0000-0000-0000-0000000272a5',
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
select is((select accepted_at from public.invitations where id = '00000000-0000-0000-0000-0000000273a3'), null,
  'vencida sigue sin aceptar');
select is((select accepted_at from public.invitations where id = '00000000-0000-0000-0000-0000000273a5'), null,
  'inactiva sigue sin aceptar');
select is((select accepted_at from public.invitations where id = '00000000-0000-0000-0000-0000000273a6'), null,
  'la de estudiante inactivo sigue sin aceptar');
select is((select accepted_at from public.invitations where id = '00000000-0000-0000-0000-0000000273a7'), null,
  'la de empresa inactiva sigue sin aceptar');
select is((select accepted_at from public.invitations where id = '00000000-0000-0000-0000-0000000273a4'),
  '2026-01-01'::timestamptz, 'la usada no se toca');
select is((select count(*) from public.memberships
  where profile_id = '00000000-0000-0000-0000-000000002701'), 0::bigint, 'P no queda chofer en la empresa inactiva');

-- idempotencia
select is(public.accept_invites('00000000-0000-0000-0000-000000002701'), 0, 'segunda llamada vincula 0');
select is((select count(*) from public.guardians
  where profile_id = '00000000-0000-0000-0000-000000002701'), 2::bigint, 'sin vínculos duplicados');

reset role;
select * from finish();
rollback;

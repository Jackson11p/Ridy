-- ATDE-27 adversarial: accept_invites contra roles no invitables, vínculos previos de otro estudiante
-- u otra empresa, límite de vencimiento, perfiles nulos o inexistentes y llamada directa al helper.
-- Empresas A y B. OA owner de A (invitado como chofer en A). G encargado inactivo de S1 y activo de S2,
-- invitado a S1 y S3. F chofer inactivo en A y activo en B, invitado en A. X invitado como staff/owner.
-- Y invitado con vencimiento exactamente ahora.
begin;
create extension if not exists pgtap with schema extensions;
select plan(20);

insert into auth.users (id, phone, phone_confirmed_at) values
  ('00000000-0000-0000-0000-0000000a27a1', '50627100101', now()),  -- OA
  ('00000000-0000-0000-0000-0000000a2702', '50627100002', now()),  -- G
  ('00000000-0000-0000-0000-0000000a2703', '50627100003', now()),  -- F
  ('00000000-0000-0000-0000-0000000a2704', '50627100004', now()),  -- X
  ('00000000-0000-0000-0000-0000000a2705', '50627100005', now());  -- Y
insert into public.operators (id, name, country, currency, timezone) values
  ('00000000-0000-0000-0000-000000a27aaa', 'Busetas A', 'CR', 'CRC', 'America/Costa_Rica'),
  ('00000000-0000-0000-0000-000000a27bbb', 'Busetas B', 'CR', 'CRC', 'America/Costa_Rica');
insert into public.memberships (profile_id, operator_id, role, active) values
  ('00000000-0000-0000-0000-0000000a27a1', '00000000-0000-0000-0000-000000a27aaa', 'owner', true),
  ('00000000-0000-0000-0000-0000000a2703', '00000000-0000-0000-0000-000000a27aaa', 'driver', false),
  ('00000000-0000-0000-0000-0000000a2703', '00000000-0000-0000-0000-000000a27bbb', 'driver', true);
insert into public.schools (id, operator_id, name, location) values
  ('00000000-0000-0000-0000-000000a271a1', '00000000-0000-0000-0000-000000a27aaa', 'Colegio',
   extensions.st_setsrid(extensions.st_makepoint(-84.09, 9.93), 4326)::extensions.geography);
insert into public.students (id, operator_id, school_id, full_name)
select ('00000000-0000-0000-0000-000000a272a' || n)::uuid, '00000000-0000-0000-0000-000000a27aaa',
  '00000000-0000-0000-0000-000000a271a1', 'S' || n
from generate_series(1, 4) as n;
insert into public.guardians (operator_id, student_id, profile_id, relationship, active) values
  ('00000000-0000-0000-0000-000000a27aaa', '00000000-0000-0000-0000-000000a272a1',
   '00000000-0000-0000-0000-0000000a2702', 'father', false),
  ('00000000-0000-0000-0000-000000a27aaa', '00000000-0000-0000-0000-000000a272a2',
   '00000000-0000-0000-0000-0000000a2702', 'father', true);
insert into public.invitations
  (id, operator_id, phone, role, student_id, relationship, invited_by, expires_at)
select id::uuid, op::uuid, phone, role::public.membership_role, student::uuid,
  rel::public.guardian_relationship, '00000000-0000-0000-0000-0000000a27a1', coalesce(exp, now() + interval '1 day')
from (values
  ('00000000-0000-0000-0000-000000a273a1', '00000000-0000-0000-0000-000000a27aaa', '50627100101', 'driver', null, null, null::timestamptz),  -- OA chofer
  ('00000000-0000-0000-0000-000000a273a2', '00000000-0000-0000-0000-000000a27aaa', '50627100002', null, '00000000-0000-0000-0000-000000a272a1', 'father', null),  -- G S1 (inactivo)
  ('00000000-0000-0000-0000-000000a273a3', '00000000-0000-0000-0000-000000a27aaa', '50627100002', null, '00000000-0000-0000-0000-000000a272a3', 'grandparent', null),  -- G S3 nuevo
  ('00000000-0000-0000-0000-000000a273a4', '00000000-0000-0000-0000-000000a27aaa', '50627100003', 'driver', null, null, null),  -- F en A
  ('00000000-0000-0000-0000-000000a273a5', '00000000-0000-0000-0000-000000a27aaa', '50627100004', 'staff', null, null, null),  -- X staff
  ('00000000-0000-0000-0000-000000a273a6', '00000000-0000-0000-0000-000000a27bbb', '50627100004', 'owner', null, null, null),  -- X owner
  ('00000000-0000-0000-0000-000000a273a7', '00000000-0000-0000-0000-000000a27aaa', '50627100005', null, '00000000-0000-0000-0000-000000a272a4', 'mother', now())  -- Y vence ahora
) as v (id, op, phone, role, student, rel, exp);

-- llamada directa al helper (no solo has_function_privilege)
set local role anon;
select throws_ok($$select private.link_invitation('00000000-0000-0000-0000-0000000a2702', null::public.invitations)$$,
  '42501', null, 'anon no llama link_invitation');
reset role;
set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-0000000a2702","role":"authenticated"}';
select throws_ok($$select private.link_invitation('00000000-0000-0000-0000-0000000a2702', null::public.invitations)$$,
  '42501', null, 'authenticated no llama link_invitation');
select throws_ok($$update public.invitations set accepted_at = now()
  where id = '00000000-0000-0000-0000-000000a273a2'$$, '42501', null, 'authenticated no marca aceptada');
reset role;

set local role service_role;

-- perfil nulo o inexistente
select is(public.accept_invites(null), 0, 'perfil nulo vincula 0');
select is(public.accept_invites('00000000-0000-0000-0000-0000000a2799'), 0, 'perfil inexistente vincula 0');

-- OA: owner en A también puede quedar chofer; su owner no cambia
select is(public.accept_invites('00000000-0000-0000-0000-0000000a27a1'), 1, 'OA vincula 1 (chofer)');
select results_eq($$select role::text, active from public.memberships
  where profile_id = '00000000-0000-0000-0000-0000000a27a1' order by role::text$$,
  $$values ('driver', true), ('owner', true)$$, 'OA queda owner y chofer en A');

-- G: vínculo inactivo de S1 no se reactiva aunque tenga otro activo (S2); S3 sí se crea
select is(public.accept_invites('00000000-0000-0000-0000-0000000a2702'), 1, 'G vincula 1 (S3)');
select is((select active from public.guardians where profile_id = '00000000-0000-0000-0000-0000000a2702'
  and student_id = '00000000-0000-0000-0000-000000a272a1'), false, 'vínculo S1 de G sigue inactivo');
select is((select accepted_at from public.invitations where id = '00000000-0000-0000-0000-000000a273a2'), null,
  'invitación S1 de G sigue pendiente pese a su vínculo activo con S2');
select results_eq($$select operator_id, relationship::text, active, receives_notifications from public.guardians
  where profile_id = '00000000-0000-0000-0000-0000000a2702' and student_id = '00000000-0000-0000-0000-000000a272a3'$$,
  $$values ('00000000-0000-0000-0000-000000a27aaa'::uuid, 'grandparent', true, true)$$,
  'vínculo S3 con empresa y relación de la invitación');
select isnt((select accepted_at from public.invitations where id = '00000000-0000-0000-0000-000000a273a3'), null,
  'invitación S3 de G aceptada');

-- F: chofer activo en B no destraba su membership inactiva en A
select is(public.accept_invites('00000000-0000-0000-0000-0000000a2703'), 0, 'F vincula 0');
select is((select accepted_at from public.invitations where id = '00000000-0000-0000-0000-000000a273a4'), null,
  'invitación de F en A sigue pendiente');
select is((select active from public.memberships where profile_id = '00000000-0000-0000-0000-0000000a2703'
  and operator_id = '00000000-0000-0000-0000-000000a27aaa'), false, 'membership de F en A sigue inactiva');

-- X: invitaciones de rol staff/owner se ignoran
select is(public.accept_invites('00000000-0000-0000-0000-0000000a2704'), 0, 'X vincula 0');
select is((select count(*) from public.memberships where profile_id = '00000000-0000-0000-0000-0000000a2704'),
  0::bigint, 'X sin memberships (ni staff ni owner)');
select is((select count(*) from public.invitations where accepted_at is null and id in
  ('00000000-0000-0000-0000-000000a273a5', '00000000-0000-0000-0000-000000a273a6')), 2::bigint,
  'invitaciones staff/owner siguen pendientes');

-- Y: expires_at = now() ya está vencida
select is(public.accept_invites('00000000-0000-0000-0000-0000000a2705'), 0, 'vence exactamente ahora: vincula 0');
select is((select count(*) from public.guardians where profile_id = '00000000-0000-0000-0000-0000000a2705'),
  0::bigint, 'Y sin vínculos');

reset role;
select * from finish();
rollback;

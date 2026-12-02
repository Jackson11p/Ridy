-- ATDE-27-T01/T04: accept_invites con chofer, identidad no válida y vínculos previos (activos o inactivos).
-- Empresa A, owner OA. D chofer nuevo, U sin confirmar, I perfil inactivo, Q encargado inactivo,
-- R encargado activo, E chofer activo, F chofer inactivo. Teléfono 099 invitado sin cuenta.
begin;
create extension if not exists pgtap with schema extensions;
select plan(18);

insert into auth.users (id, phone, phone_confirmed_at) values
  ('00000000-0000-0000-0000-0000000027a1', '50627000101', now()),  -- OA
  ('00000000-0000-0000-0000-000000002704', '50627000004', now()),  -- D
  ('00000000-0000-0000-0000-000000002702', '50627000002', null),   -- U
  ('00000000-0000-0000-0000-000000002703', '50627000003', now()),  -- I
  ('00000000-0000-0000-0000-000000002705', '50627000005', now()),  -- Q
  ('00000000-0000-0000-0000-000000002706', '50627000006', now()),  -- R
  ('00000000-0000-0000-0000-000000002707', '50627000007', now()),  -- E
  ('00000000-0000-0000-0000-000000002708', '50627000008', now());  -- F
update public.profiles set active = false where id = '00000000-0000-0000-0000-000000002703';
insert into public.operators (id, name, country, currency, timezone) values
  ('00000000-0000-0000-0000-00000027aaaa', 'Busetas A', 'CR', 'CRC', 'America/Costa_Rica');
insert into public.memberships (profile_id, operator_id, role, active) values
  ('00000000-0000-0000-0000-0000000027a1', '00000000-0000-0000-0000-00000027aaaa', 'owner', true),
  ('00000000-0000-0000-0000-000000002707', '00000000-0000-0000-0000-00000027aaaa', 'driver', true),   -- E
  ('00000000-0000-0000-0000-000000002708', '00000000-0000-0000-0000-00000027aaaa', 'driver', false);  -- F
insert into public.schools (id, operator_id, name, location) values
  ('00000000-0000-0000-0000-0000000271a1', '00000000-0000-0000-0000-00000027aaaa', 'Colegio',
   extensions.st_setsrid(extensions.st_makepoint(-84.09, 9.93), 4326)::extensions.geography);
insert into public.students (id, operator_id, school_id, full_name) values
  ('00000000-0000-0000-0000-0000000272a1', '00000000-0000-0000-0000-00000027aaaa',
   '00000000-0000-0000-0000-0000000271a1', 'S1'),
  ('00000000-0000-0000-0000-0000000272a6', '00000000-0000-0000-0000-00000027aaaa',
   '00000000-0000-0000-0000-0000000271a1', 'S6');
insert into public.guardians (operator_id, student_id, profile_id, relationship, active) values
  ('00000000-0000-0000-0000-00000027aaaa', '00000000-0000-0000-0000-0000000272a1',
   '00000000-0000-0000-0000-000000002705', 'father', false),  -- Q inactivo
  ('00000000-0000-0000-0000-00000027aaaa', '00000000-0000-0000-0000-0000000272a1',
   '00000000-0000-0000-0000-000000002706', 'mother', true);   -- R activo
insert into public.invitations (id, operator_id, phone, role, student_id, relationship, invited_by)
select id::uuid, '00000000-0000-0000-0000-00000027aaaa', phone, role::public.membership_role,
  student::uuid, rel::public.guardian_relationship, '00000000-0000-0000-0000-0000000027a1'
from (values
  ('00000000-0000-0000-0000-0000000273a8', '50627000004', 'driver', null, null),  -- D
  ('00000000-0000-0000-0000-0000000273a9', '50627000002', null, '00000000-0000-0000-0000-0000000272a6', 'other'),  -- U
  ('00000000-0000-0000-0000-0000000273b0', '50627000003', null, '00000000-0000-0000-0000-0000000272a6', 'other'),  -- I
  ('00000000-0000-0000-0000-0000000273b1', '50627000005', null, '00000000-0000-0000-0000-0000000272a1', 'father'), -- Q
  ('00000000-0000-0000-0000-0000000273b2', '50627000006', null, '00000000-0000-0000-0000-0000000272a1', 'mother'), -- R
  ('00000000-0000-0000-0000-0000000273b3', '50627000099', null, '00000000-0000-0000-0000-0000000272a6', 'other'),  -- otro teléfono
  ('00000000-0000-0000-0000-0000000273b4', '50627000007', 'driver', null, null),  -- E
  ('00000000-0000-0000-0000-0000000273b5', '50627000008', 'driver', null, null)   -- F
) as v (id, phone, role, student, rel);

set local role service_role;

-- D: chofer nuevo
select is(public.accept_invites('00000000-0000-0000-0000-000000002704'), 1, 'D vincula 1');
select results_eq($$select operator_id, role, active from public.memberships
  where profile_id = '00000000-0000-0000-0000-000000002704'$$,
  $$values ('00000000-0000-0000-0000-00000027aaaa'::uuid, 'driver'::public.membership_role, true)$$,
  'D queda chofer activo en A');
select isnt((select accepted_at from public.invitations where id = '00000000-0000-0000-0000-0000000273a8'), null,
  'la invitación de D queda aceptada');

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

-- Q encargado inactivo: no se reactiva; R encargado activo: se acepta sin duplicar
select is(public.accept_invites('00000000-0000-0000-0000-000000002705'), 0, 'Q vincula 0');
select is((select active from public.guardians where profile_id = '00000000-0000-0000-0000-000000002705'), false,
  'el vínculo inactivo de Q sigue inactivo');
select is((select accepted_at from public.invitations where id = '00000000-0000-0000-0000-0000000273b1'), null,
  'la invitación de Q queda pendiente');
select is(public.accept_invites('00000000-0000-0000-0000-000000002706'), 0, 'R vincula 0');
select isnt((select accepted_at from public.invitations where id = '00000000-0000-0000-0000-0000000273b2'), null,
  'la invitación de R queda aceptada');

-- E chofer activo: se acepta sin duplicar; F chofer inactivo: no se reactiva
select is(public.accept_invites('00000000-0000-0000-0000-000000002707'), 0, 'E vincula 0');
select isnt((select accepted_at from public.invitations where id = '00000000-0000-0000-0000-0000000273b4'), null,
  'la invitación de E queda aceptada');
select is((select count(*) from public.memberships
  where profile_id = '00000000-0000-0000-0000-000000002707'), 1::bigint, 'E sin membership duplicada');
select is(public.accept_invites('00000000-0000-0000-0000-000000002708'), 0, 'F vincula 0');
select is((select active from public.memberships where profile_id = '00000000-0000-0000-0000-000000002708'), false,
  'la membership inactiva de F sigue inactiva');
select is((select accepted_at from public.invitations where id = '00000000-0000-0000-0000-0000000273b5'), null,
  'la invitación de F queda pendiente');

reset role;
select * from finish();
rollback;

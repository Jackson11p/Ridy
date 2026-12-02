-- ATDE-27-T04: accept_invites en funciones < 30 líneas. link_invitation crea el vínculo de una invitación
-- (guardians o memberships driver) y dice si aceptarla: vínculo previo inactivo lo decide el transportista.
-- Sin security definer: solo la llama accept_invites (definer); clientes sin execute.
create function private.link_invitation(profile uuid, inv public.invitations, out created int, out accept boolean)
language plpgsql
set search_path = ''
as $$
begin
  if inv.student_id is not null then
    insert into public.guardians (operator_id, student_id, profile_id, relationship)
    values (inv.operator_id, inv.student_id, link_invitation.profile, inv.relationship)
    on conflict (student_id, profile_id) do nothing;
  else
    insert into public.memberships (profile_id, operator_id, role)
    values (link_invitation.profile, inv.operator_id, 'driver')
    on conflict on constraint memberships_profile_id_operator_id_role_key do nothing;
  end if;
  get diagnostics created = row_count;

  accept := created = 1 or exists (
    select 1 from public.guardians g
    where g.student_id = inv.student_id and g.profile_id = link_invitation.profile and g.active
    union all
    select 1 from public.memberships m
    where inv.student_id is null and m.operator_id = inv.operator_id
      and m.profile_id = link_invitation.profile and m.role = 'driver' and m.active
  );
end;
$$;

revoke execute on function private.link_invitation(uuid, public.invitations) from public, anon, authenticated;

create or replace function public.accept_invites(profile uuid)
returns int
language plpgsql
security definer
set search_path = ''
as $$
declare
  inv public.invitations;
  link record;
  linked int := 0;
begin
  -- Solo el teléfono confirmado de un perfil activo; skip locked: dos llamadas no aplican la misma.
  for inv in
    select i.* from public.invitations i
    join auth.users u on u.id = accept_invites.profile and u.phone = i.phone and u.phone_confirmed_at is not null
    join public.profiles p on p.id = u.id and p.active
    join public.operators o on o.id = i.operator_id and o.active
    left join public.students s on s.id = i.student_id
    where i.active and i.accepted_at is null and i.expires_at > now()
      and (s.active or (i.student_id is null and i.role = 'driver'))
    for update of i skip locked
  loop
    select * into link from private.link_invitation(accept_invites.profile, inv);
    continue when not link.accept;
    update public.invitations set accepted_at = now() where id = inv.id;
    linked := linked + link.created;
  end loop;

  return linked;
end;
$$;

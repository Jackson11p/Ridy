-- ATDE-27-T01: aplica las invitaciones vigentes del teléfono confirmado de un perfil.
-- La llama la Edge Function accept-invite con service_role; los clientes no la ejecutan.
create function public.accept_invites(profile uuid)
returns int
language plpgsql
security definer
set search_path = ''
as $$
declare
  verified_phone text;
  inv record;
  inserted int;
  linked int := 0;
begin
  select u.phone into verified_phone
  from auth.users u
  join public.profiles p on p.id = u.id
  where u.id = accept_invites.profile and u.phone_confirmed_at is not null and p.active;
  if verified_phone is null then
    return 0;
  end if;

  -- skip locked: dos llamadas en paralelo nunca aplican la misma invitación.
  for inv in
    select i.id, i.operator_id, i.student_id, i.relationship
    from public.invitations i
    join public.operators o on o.id = i.operator_id and o.active
    left join public.students s on s.id = i.student_id
    where i.phone = verified_phone
      and i.active and i.accepted_at is null and i.expires_at > now()
      and (s.active or (i.student_id is null and i.role = 'driver'))
    for update of i skip locked
  loop
    if inv.student_id is not null then
      insert into public.guardians (operator_id, student_id, profile_id, relationship)
      values (inv.operator_id, inv.student_id, accept_invites.profile, inv.relationship)
      on conflict (student_id, profile_id) do nothing;
    else
      insert into public.memberships (profile_id, operator_id, role)
      values (accept_invites.profile, inv.operator_id, 'driver')
      on conflict on constraint memberships_profile_id_operator_id_role_key do nothing;
    end if;
    get diagnostics inserted = row_count;

    -- Vínculo previo inactivo: lo desactivó el transportista; la invitación queda pendiente.
    continue when inserted = 0 and not exists (
      select 1 from public.guardians g
      where g.student_id = inv.student_id and g.profile_id = accept_invites.profile and g.active
      union all
      select 1 from public.memberships m
      where inv.student_id is null and m.operator_id = inv.operator_id
        and m.profile_id = accept_invites.profile and m.role = 'driver' and m.active
    );

    update public.invitations set accepted_at = now() where id = inv.id;
    linked := linked + inserted;
  end loop;

  return linked;
end;
$$;

revoke execute on function public.accept_invites(uuid) from public, anon, authenticated;
grant execute on function public.accept_invites(uuid) to service_role;

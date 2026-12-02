-- ATDE-31-T01: viajes (trips): ruta concreta con buseta y chofer reales en una fecha de servicio.
create type public.trip_status as enum ('scheduled', 'in_progress', 'completed', 'cancelled');

-- "Hoy" de la empresa: fecha local en su zona horaria. Solo la usan helpers security definer.
create function private.operator_today(op uuid)
returns date
language sql
stable
set search_path = ''
as $$
  select (now() at time zone o.timezone)::date from public.operators o where o.id = op;
$$;
revoke execute on function private.operator_today(uuid) from public, anon, authenticated;

create table public.trips (
  id uuid primary key default gen_random_uuid(),
  operator_id uuid not null references public.operators (id),
  route_id uuid not null,
  vehicle_id uuid not null,
  driver_id uuid not null references public.profiles (id),
  service_date date not null,
  status public.trip_status not null default 'scheduled',
  started_at timestamptz,
  ended_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (route_id, service_date),
  unique (id, operator_id),
  check (ended_at is null or (started_at is not null and ended_at >= started_at)),
  foreign key (route_id, operator_id) references public.routes (id, operator_id),
  foreign key (vehicle_id, operator_id) references public.vehicles (id, operator_id)
);
alter table public.trips enable row level security;
create index trips_operator_id_service_date_idx on public.trips (operator_id, service_date);
create index trips_vehicle_id_idx on public.trips (vehicle_id);
create index trips_driver_id_service_date_idx on public.trips (driver_id, service_date);

create trigger trips_set_updated_at
  before update on public.trips
  for each row execute function private.set_updated_at();

-- Chofer del viaje: perfil activo con membresía driver activa en la empresa (como check_default_driver).
create function private.check_trip_driver()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not exists (
    select 1 from public.memberships m
    join public.profiles p on p.id = m.profile_id
    where m.profile_id = new.driver_id
      and m.operator_id = new.operator_id
      and m.role = 'driver'
      and m.active
      and p.active
  ) then
    raise exception 'trip driver must be an active driver of the operator' using errcode = '23514';
  end if;
  return new;
end;
$$;
revoke execute on function private.check_trip_driver() from public;

create trigger trips_check_driver_on_insert
  before insert on public.trips
  for each row execute function private.check_trip_driver();
create trigger trips_check_driver_on_update
  before update on public.trips
  for each row
  when (old.driver_id is distinct from new.driver_id or old.operator_id is distinct from new.operator_id)
  execute function private.check_trip_driver();

-- security definer: lee trips sin su RLS (lo usan políticas de trips, attendance y trip_events).
create function private.is_trip_driver_today(trip uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.trips t
    where t.id = trip
      and t.driver_id = (select auth.uid())
      and t.status <> 'cancelled'
      and t.service_date = private.operator_today(t.operator_id)
      and private.has_role(t.operator_id, '{driver}')
  );
$$;
revoke execute on function private.is_trip_driver_today(uuid) from public, anon;
grant execute on function private.is_trip_driver_today(uuid) to authenticated;

-- Clientes: sin delete (se cancela); ruta, empresa y fecha fijas.
revoke all on public.trips from anon, authenticated;
grant select on public.trips to authenticated;
grant insert (operator_id, route_id, vehicle_id, driver_id, service_date) on public.trips to authenticated;
grant update (vehicle_id, driver_id, status, started_at, ended_at) on public.trips to authenticated;

create policy "owner/staff ven viajes de su empresa" on public.trips
  for select to authenticated
  using (private.has_role(operator_id, '{owner,staff}'));
create policy "owner/staff crean viajes en su empresa" on public.trips
  for insert to authenticated
  with check (private.has_role(operator_id, '{owner,staff}'));
create policy "owner/staff editan viajes de su empresa" on public.trips
  for update to authenticated
  using (private.has_role(operator_id, '{owner,staff}'))
  with check (private.has_role(operator_id, '{owner,staff}'));
create policy "chofer ve sus viajes de hoy" on public.trips
  for select to authenticated
  using (private.is_trip_driver_today(id));

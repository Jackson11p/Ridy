-- ATDE-32-T01: muestras de ubicación del viaje, particionadas por mes (UTC). Se purgan a los 30 días (T02).
create table public.location_pings (
  id bigint generated always as identity,
  operator_id uuid not null,
  trip_id uuid not null,
  location extensions.geography(Point, 4326) not null,
  created_at timestamptz not null default now(),
  primary key (id, created_at),
  foreign key (trip_id, operator_id) references public.trips (id, operator_id)
) partition by range (created_at);
alter table public.location_pings enable row level security;
create index location_pings_trip_id_created_at_idx on public.location_pings (trip_id, created_at desc);

-- Partición de un mes. RLS activado y sin privilegios: los clientes solo entran por el padre.
create function private.create_location_pings_partition(month_start date)
returns void
language plpgsql
set search_path = ''
as $$
declare
  part text := to_char(month_start, '"location_pings_y"YYYY"m"MM');
begin
  execute format(
    'create table if not exists public.%I partition of public.location_pings for values from (%L) to (%L)',
    part, month_start::timestamp at time zone 'UTC', (month_start + interval '1 month') at time zone 'UTC');
  execute format('alter table public.%I enable row level security', part);
  execute format('revoke all on public.%I from public, anon, authenticated', part);
end;
$$;
revoke execute on function private.create_location_pings_partition(date) from public, anon, authenticated;

create function private.ensure_location_pings_partitions(as_of date default (now() at time zone 'UTC')::date)
returns void
language sql
set search_path = ''
as $$
  select private.create_location_pings_partition(date_trunc('month', as_of)::date);
  select private.create_location_pings_partition((date_trunc('month', as_of) + interval '1 month')::date);
$$;
revoke execute on function private.ensure_location_pings_partitions(date) from public, anon, authenticated;

select private.ensure_location_pings_partitions();

-- security definer: lee trips sin su RLS (lo usan las políticas de location_pings).
create function private.is_trip_in_progress(trip uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (select 1 from public.trips t where t.id = trip and t.status = 'in_progress');
$$;
revoke execute on function private.is_trip_in_progress(uuid) from public, anon;
grant execute on function private.is_trip_in_progress(uuid) to authenticated;

-- Clientes: sin update ni delete; la hora la pone el servidor. Borra solo la purga (T02).
revoke all on public.location_pings from anon, authenticated;
grant select on public.location_pings to authenticated;
grant insert (operator_id, trip_id, location) on public.location_pings to authenticated;

create policy "chofer de hoy escribe en su viaje en curso" on public.location_pings
  for insert to authenticated
  with check (private.is_trip_driver_today(trip_id) and private.is_trip_in_progress(trip_id));
create policy "padre lee el viaje en curso de su hijo" on public.location_pings
  for select to authenticated
  using (private.is_guardian_of_trip(trip_id) and private.is_trip_in_progress(trip_id));

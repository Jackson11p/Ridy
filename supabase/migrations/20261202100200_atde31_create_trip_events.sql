-- ATDE-31-T03: bitácora del viaje (trip_events), solo agregar. Sin coordenadas: la ubicación va en location_pings.
create type public.trip_event_type as enum (
  'started', 'near_stop', 'arrived_at_school', 'ended', 'driver_changed', 'vehicle_changed', 'issue'
);

create table public.trip_events (
  id uuid primary key default gen_random_uuid(),
  operator_id uuid not null references public.operators (id),
  trip_id uuid not null,
  type public.trip_event_type not null,
  student_id uuid,
  -- Nulo cuando lo registra el servidor (cron, edge function) sin usuario.
  created_by uuid references public.profiles (id) default auth.uid(),
  created_at timestamptz not null default now(),
  foreign key (trip_id, operator_id) references public.trips (id, operator_id),
  foreign key (student_id, operator_id) references public.students (id, operator_id)
);
alter table public.trip_events enable row level security;
create index trip_events_trip_id_created_at_idx on public.trip_events (trip_id, created_at);
create index trip_events_operator_id_idx on public.trip_events (operator_id);
create index trip_events_student_id_idx on public.trip_events (student_id);
create index trip_events_created_by_idx on public.trip_events (created_by);

-- Clientes: sin update ni delete (bitácora); el autor lo pone la BD.
revoke all on public.trip_events from anon, authenticated;
grant select on public.trip_events to authenticated;
grant insert (operator_id, trip_id, type, student_id) on public.trip_events to authenticated;

create policy "owner/staff ven la bitácora de su empresa" on public.trip_events
  for select to authenticated
  using (private.has_role(operator_id, '{owner,staff}'));
create policy "owner/staff registran en la bitácora de su empresa" on public.trip_events
  for insert to authenticated
  with check (private.has_role(operator_id, '{owner,staff}'));
create policy "chofer ve la bitácora de su viaje de hoy" on public.trip_events
  for select to authenticated
  using (private.is_trip_driver_today(trip_id));
create policy "padre ve eventos generales o de su hijo en sus viajes" on public.trip_events
  for select to authenticated
  using (
    private.is_guardian_of_trip(trip_id)
    and (student_id is null or private.is_guardian_of(student_id))
  );

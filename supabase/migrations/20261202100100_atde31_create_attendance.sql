-- ATDE-31-T02: asistencia (attendance): estado de cada niño en un viaje. Un registro por niño y viaje.
create type public.attendance_status as enum ('expected', 'absent_notified', 'boarded', 'no_show', 'delivered');

create table public.attendance (
  id uuid primary key default gen_random_uuid(),
  operator_id uuid not null references public.operators (id),
  trip_id uuid not null,
  student_id uuid not null,
  status public.attendance_status not null default 'expected',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (trip_id, student_id),
  foreign key (trip_id, operator_id) references public.trips (id, operator_id),
  foreign key (student_id, operator_id) references public.students (id, operator_id)
);
alter table public.attendance enable row level security;
create index attendance_operator_id_idx on public.attendance (operator_id);
create index attendance_student_id_idx on public.attendance (student_id);

create trigger attendance_set_updated_at
  before update on public.attendance
  for each row execute function private.set_updated_at();

-- security definer: el padre no ve attendance por RLS al evaluar trips (evita recursión trips <-> attendance).
create function private.is_guardian_of_trip(trip uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.attendance a
    where a.trip_id = trip and private.is_guardian_of(a.student_id)
  );
$$;
revoke execute on function private.is_guardian_of_trip(uuid) from public, anon;
grant execute on function private.is_guardian_of_trip(uuid) to authenticated;

-- Clientes: sin delete; viaje y niño fijos. Chofer y padre escribirán por funciones SQL en sus tickets.
revoke all on public.attendance from anon, authenticated;
grant select on public.attendance to authenticated;
grant insert (operator_id, trip_id, student_id, status) on public.attendance to authenticated;
grant update (status) on public.attendance to authenticated;

create policy "owner/staff ven asistencia de su empresa" on public.attendance
  for select to authenticated
  using (private.has_role(operator_id, '{owner,staff}'));
create policy "owner/staff crean asistencia en su empresa" on public.attendance
  for insert to authenticated
  with check (private.has_role(operator_id, '{owner,staff}'));
create policy "owner/staff editan asistencia de su empresa" on public.attendance
  for update to authenticated
  using (private.has_role(operator_id, '{owner,staff}'))
  with check (private.has_role(operator_id, '{owner,staff}'));
create policy "chofer ve asistencia de su viaje de hoy" on public.attendance
  for select to authenticated
  using (private.is_trip_driver_today(trip_id));
create policy "padre ve asistencia de sus hijos activos" on public.attendance
  for select to authenticated
  using (private.is_guardian_of(student_id));

create policy "padre ve viajes de sus hijos activos" on public.trips
  for select to authenticated
  using (private.is_guardian_of_trip(id));

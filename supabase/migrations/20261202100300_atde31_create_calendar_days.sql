-- ATDE-31-T04: días sin clases (calendar_days) de la empresa entera (school_id nulo) o de un colegio.
create table public.calendar_days (
  id uuid primary key default gen_random_uuid(),
  operator_id uuid not null references public.operators (id),
  day date not null,
  school_id uuid,
  reason text,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  foreign key (school_id, operator_id) references public.schools (id, operator_id)
);
alter table public.calendar_days enable row level security;
-- Un día activo por empresa o colegio; los desactivados quedan como historial.
create unique index calendar_days_active_day_idx
  on public.calendar_days (operator_id, school_id, day) nulls not distinct where active;
create index calendar_days_school_id_idx on public.calendar_days (school_id);

create trigger calendar_days_set_updated_at
  before update on public.calendar_days
  for each row execute function private.set_updated_at();

-- Clientes: sin delete (se desactiva); día y colegio fijos.
revoke all on public.calendar_days from anon, authenticated;
grant select on public.calendar_days to authenticated;
grant insert (operator_id, day, school_id, reason, active) on public.calendar_days to authenticated;
grant update (reason, active) on public.calendar_days to authenticated;

create policy "owner/staff ven días sin clases de su empresa" on public.calendar_days
  for select to authenticated
  using (private.has_role(operator_id, '{owner,staff}'));
create policy "owner/staff crean días sin clases en su empresa" on public.calendar_days
  for insert to authenticated
  with check (private.has_role(operator_id, '{owner,staff}'));
create policy "owner/staff editan días sin clases de su empresa" on public.calendar_days
  for update to authenticated
  using (private.has_role(operator_id, '{owner,staff}'))
  with check (private.has_role(operator_id, '{owner,staff}'));

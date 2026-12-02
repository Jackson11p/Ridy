-- ATDE-32-T04: particiones de location_pings en private, fuera de la API y de los tipos generados.
-- Siguen con RLS y sin privilegios: los clientes solo entran por el padre public.location_pings.
create or replace function private.create_location_pings_partition(month_start date)
returns void
language plpgsql
set search_path = ''
as $$
declare
  part text := to_char(month_start, '"location_pings_y"YYYY"m"MM');
begin
  execute format(
    'create table if not exists private.%I partition of public.location_pings for values from (%L) to (%L)',
    part, month_start::timestamp at time zone 'UTC', (month_start + interval '1 month') at time zone 'UTC');
  execute format('alter table private.%I enable row level security', part);
  execute format('revoke all on private.%I from public, anon, authenticated', part);
end;
$$;

-- Busca particiones por pg_inherits y las borra por oid: no depende del schema ni del nombre.
create or replace function private.purge_location_pings(
  as_of timestamptz default now(), out dropped_partitions int, out deleted_rows bigint)
language plpgsql
set search_path = ''
as $$
declare
  cutoff timestamptz := as_of - interval '30 days';
  part regclass;
begin
  dropped_partitions := 0;
  for part in
    select c.oid::regclass from pg_catalog.pg_inherits i
    join pg_catalog.pg_class c on c.oid = i.inhrelid
    where i.inhparent = 'public.location_pings'::regclass
      and substring(pg_catalog.pg_get_expr(c.relpartbound, c.oid) from $r$TO \('([^']+)'\)$r$)::timestamptz <= cutoff
  loop
    execute format('drop table %s', part);
    dropped_partitions := dropped_partitions + 1;
  end loop;
  delete from public.location_pings where created_at < cutoff;
  get diagnostics deleted_rows = row_count;
end;
$$;

do $$
declare
  part regclass;
begin
  for part in
    select i.inhrelid::regclass from pg_catalog.pg_inherits i
    join pg_catalog.pg_class c on c.oid = i.inhrelid
    where i.inhparent = 'public.location_pings'::regclass and c.relnamespace = 'public'::regnamespace
  loop
    execute format('alter table %s set schema private', part);
  end loop;
end;
$$;

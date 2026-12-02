-- ATDE-32-T02: purga a 30 días (Ley 8968). Particiones vencidas enteras: drop; la que cruza el corte: delete.
create function private.purge_location_pings(
  as_of timestamptz default now(), out dropped_partitions int, out deleted_rows bigint)
language plpgsql
set search_path = ''
as $$
declare
  cutoff timestamptz := as_of - interval '30 days';
  part text;
begin
  dropped_partitions := 0;
  for part in
    select c.relname from pg_catalog.pg_inherits i
    join pg_catalog.pg_class c on c.oid = i.inhrelid
    where i.inhparent = 'public.location_pings'::regclass
      and substring(pg_catalog.pg_get_expr(c.relpartbound, c.oid) from $r$TO \('([^']+)'\)$r$)::timestamptz <= cutoff
  loop
    execute format('drop table public.%I', part);
    dropped_partitions := dropped_partitions + 1;
  end loop;
  delete from public.location_pings where created_at < cutoff;
  get diagnostics deleted_rows = row_count;
end;
$$;
revoke execute on function private.purge_location_pings(timestamptz) from public, anon, authenticated;

-- Jobs diarios en UTC (madrugada de Centroamérica): asegurar particiones y purgar.
create extension if not exists pg_cron;
select cron.schedule('location-pings-partitions', '0 3 * * *', 'select private.ensure_location_pings_partitions()');
select cron.schedule('location-pings-purge', '30 3 * * *', 'select private.purge_location_pings()');

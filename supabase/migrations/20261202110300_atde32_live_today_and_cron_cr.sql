-- ATDE-32-T05: escribir y leer muestras solo en un viaje en curso de hoy (fecha local de la empresa).
-- security definer: lee trips sin su RLS (lo usan las políticas de location_pings).
create function private.is_trip_live_today(trip uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.trips t
    where t.id = trip
      and t.status = 'in_progress'
      and t.service_date = private.operator_today(t.operator_id)
  );
$$;
revoke execute on function private.is_trip_live_today(uuid) from public, anon;
grant execute on function private.is_trip_live_today(uuid) to authenticated;

drop policy "chofer de hoy escribe en su viaje en curso" on public.location_pings;
drop policy "padre lee el viaje en curso de su hijo" on public.location_pings;
drop function private.is_trip_in_progress(uuid);

create policy "chofer de hoy escribe en su viaje en curso" on public.location_pings
  for insert to authenticated
  with check (private.is_trip_driver_today(trip_id) and private.is_trip_live_today(trip_id));
create policy "padre lee el viaje en curso de hoy de su hijo" on public.location_pings
  for select to authenticated
  using (private.is_guardian_of_trip(trip_id) and private.is_trip_live_today(trip_id));

-- pg_cron corre en UTC: 09:00 y 09:30 UTC = 03:00 y 03:30 en Costa Rica (UTC-6). Mismo jobname = reprograma.
select cron.schedule('location-pings-partitions', '0 9 * * *', 'select private.ensure_location_pings_partitions()');
select cron.schedule('location-pings-purge', '30 9 * * *', 'select private.purge_location_pings()');

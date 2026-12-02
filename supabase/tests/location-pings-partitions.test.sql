-- ATDE-32-T01: location_pings particionada por mes; ensure crea el mes de as_of y el siguiente, cerrados a clientes.
begin;
create extension if not exists pgtap with schema extensions;
select plan(13);

select is((select relkind::text from pg_class where oid = 'public.location_pings'::regclass), 'p',
  'location_pings es particionada');
select ok(pg_get_indexdef('public.location_pings_trip_id_created_at_idx'::regclass)
  like '%(trip_id, created_at DESC)', 'índice por viaje y hora descendente');
select isnt(to_regclass(to_char(current_date, '"private.location_pings_y"YYYY"m"MM')), null,
  'la migración deja la partición del mes actual');
select isnt(to_regclass(to_char(current_date + interval '1 month', '"private.location_pings_y"YYYY"m"MM')), null,
  'la migración deja la partición del mes siguiente');

set local timezone = 'America/Costa_Rica';
select lives_ok($$select private.ensure_location_pings_partitions('2030-01-15')$$, 'ensure con fecha simulada');
set local timezone = 'UTC';
select is((select array_agg(relname::text order by relname) from pg_class where relkind = 'r' and relname like 'location_pings_y2030%'),
  array['location_pings_y2030m01', 'location_pings_y2030m02'], 'crea el mes de as_of y el siguiente');
select is(pg_get_expr(c.relpartbound, c.oid),
  $$FOR VALUES FROM ('2030-01-01 00:00:00+00') TO ('2030-02-01 00:00:00+00')$$, 'límites del mes en UTC')
from pg_class c where c.relname = 'location_pings_y2030m01';
select lives_ok($$select private.ensure_location_pings_partitions('2030-01-31')$$, 'repetir ensure es idempotente');
select is((select count(*) from pg_class where relkind = 'r' and relname like 'location_pings_y2030%'), 2::bigint,
  'repetir no crea particiones de más');
select ok((select relrowsecurity from pg_class where relname = 'location_pings_y2030m02'),
  'partición nueva con RLS activado');
select ok(not has_table_privilege('authenticated', 'private.location_pings_y2030m02', 'select,insert,update,delete')
  and not has_table_privilege('anon', 'private.location_pings_y2030m02', 'select,insert,update,delete'),
  'partición nueva sin privilegios para anon ni authenticated');

select is_empty($$select 1 from pg_inherits i join pg_class c on c.oid = i.inhrelid
  where i.inhparent = 'public.location_pings'::regclass and c.relnamespace <> 'private'::regnamespace$$,
  'todas las particiones viven en private, fuera de la API');

set local role authenticated;
select throws_ok($$select private.ensure_location_pings_partitions('2031-01-01')$$, '42501', null,
  'cliente no llama ensure');
reset role;

select * from finish();
rollback;

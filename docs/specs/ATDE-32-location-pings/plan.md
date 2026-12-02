# ATDE-32 — Plan

Migraciones nuevas `<ts>_atde32_<nombre>.sql` (timestamp > 20261202100500). Funciones < 30 líneas, archivos < 150 (§4). Patrón ATDE-31: helpers `security definer`, `search_path = ''`, grants por columna.

## Módulo 1: tabla `location_pings`
- `partition by range (created_at)`. Columnas: `id bigint generated always as identity`, `operator_id`, `trip_id`, `location extensions.geography(Point, 4326)`, `created_at timestamptz not null default now()`. PK `(id, created_at)`.
- FK compuesta `(trip_id, operator_id)` → `trips (id, operator_id)`.
- Índice en el padre: `(trip_id, created_at desc)`.
- RLS en el padre. Grants: `revoke all` a anon/authenticated; `grant insert (operator_id, trip_id, location)` y `select` a authenticated. Sin update ni delete.
- Políticas:
  - insert: `private.is_trip_driver_today(trip_id)` y viaje `in_progress` (helper `private.is_trip_in_progress(trip)`).
  - select: `private.is_guardian_of_trip(trip_id)` y `is_trip_in_progress(trip_id)`.

## Módulo 2: particiones
- `private.ensure_location_pings_partitions(as_of date default current_date)`: crea (si no existen) la partición del mes de `as_of` y la del siguiente, en `public`, nombre `location_pings_yYYYYmMM`.
  - Al crear: RLS activado y `revoke all` a public/anon/authenticated. Así nadie entra directo; el acceso solo va por el padre.
- La migración la llama una vez para el mes actual.

## Módulo 3: purga y pg_cron
- `private.purge_location_pings(as_of timestamptz default now())`: corte `as_of - interval '30 days'`.
  - Particiones que terminan antes del corte: `drop table`.
  - Partición que cruza el corte: `delete ... where created_at < corte`.
  - Devuelve filas/particiones afectadas.
- `create extension if not exists pg_cron`.
- Jobs con `cron.schedule`:
  - `location-pings-partitions`: diario, llama `ensure`.
  - `location-pings-purge`: diario, llama `purge`.
- Execute de ambas funciones solo para `postgres` (owner); revocado a public, anon y authenticated.

## Pruebas (pgTAP)
- **RLS:** chofer de hoy con viaje en curso inserta. No insertan:
  - otro chofer;
  - viaje `scheduled` o de ayer;
  - padre.
- **Lectura:**
  - El padre del viaje lee mientras el viaje está en curso. Viaje terminado → 0 filas.
  - Otro padre, staff, owner, el chofer y `anon` no leen.
  - Leer directo de la partición → 42501.
- **Fechas simuladas:**
  - `ensure` con `as_of` fijo crea 2 particiones.
  - `purge` con `as_of` fijo borra justo antes del corte y conserva justo después; dropea el mes vencido.
  - Repetir es idempotente.
- **pg_cron:** `cron.job` tiene los dos jobs con su comando.

## Módulo 4: tipos
- `pnpm db:types` y verificación completa.

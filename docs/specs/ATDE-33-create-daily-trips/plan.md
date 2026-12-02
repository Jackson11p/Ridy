# ATDE-33 — Plan

Migraciones nuevas `<ts>_atde33_<nombre>.sql` (ts > 20261202110300). Funciones < 30 líneas y archivos < 150 (§4). Todas en `private`, `security definer` no hace falta (las corre `postgres` vía pg_cron); `search_path = ''`, execute revocado a public/anon/authenticated.

## Módulo 1: día sin clases
- `private.is_school_day(op uuid, school uuid, day date) returns boolean`: no existe `calendar_days` activo de ese día con `school_id` nulo o igual al de la ruta.

## Módulo 2: viajes de un día
- `private.create_trips_for_day(op uuid, day date) returns int`:
  - `insert into trips (operator_id, route_id, vehicle_id, driver_id, service_date)`;
  - `select` de rutas activas de la empresa con buseta activa y `default_driver_id` que sea perfil activo con membresía driver activa en la empresa (mismo criterio que el trigger, filtrado antes para no lanzar excepción);
  - solo si `is_school_day`;
  - `on conflict (route_id, service_date) do nothing`. Devuelve filas creadas.

## Módulo 3: asistencias de un día
- `private.create_attendance_for_day(op uuid, day date) returns int`: para viajes `scheduled` de ese día, inserta `expected` por cada parada activa de la ruta con estudiante activo; `on conflict (trip_id, student_id) do nothing`.

## Módulo 4: orquestador y pg_cron
- `private.create_daily_trips(as_of timestamptz default now()) returns int`: por cada empresa activa, `day := (as_of at time zone o.timezone)::date`; llama módulos 2 y 3; suma viajes creados.
- Job `create-daily-trips`, `'5 * * * *'` (cada hora), comando `select private.create_daily_trips()`.

## Pruebas (pgTAP, fechas simuladas)
- **Zonas horarias:** dos empresas con zonas distintas (p. ej. `America/Costa_Rica` y `Pacific/Kiritimati`); con un `as_of` fijo, cada una recibe el día local correcto.
- **Calendario:** feriado de empresa → 0 viajes. Feriado de colegio → solo se salta la ruta de ese colegio. Feriado inactivo → no bloquea.
- **Inactivos:** ruta, buseta, chofer (membresía o perfil), estudiante, parada y empresa inactivos no generan viaje ni asistencia. Una ruta rota no impide las demás.
- **Idempotencia:** segunda corrida → 0 viajes y 0 asistencias nuevas. `absent_notified` preexistente queda igual. Viaje `in_progress` no recibe asistencias nuevas.
- **Permisos:** `cron.job` contiene el job; `authenticated` y `anon` no ejecutan las funciones (42501).

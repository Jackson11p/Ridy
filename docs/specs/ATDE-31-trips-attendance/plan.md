# ATDE-31 — Plan

Una migración por tarea (`<ts>_atde31_<nombre>.sql`), cada una con su prueba pgTAP. Patrón de ATDE-9/10/25: FKs compuestas `(x_id, operator_id)`, grants por columna, sin `delete`, `private.set_updated_at`, helpers `security definer` con `search_path = ''`, funciones < 30 líneas y archivos < 150.

## Módulo 1: hoy y chofer del viaje
- `private.operator_today(op uuid) returns date`: `(now() at time zone o.timezone)::date`.
- `trips.driver_id` validado por trigger (reusar la idea de `private.check_default_driver`): perfil activo con membresía driver activa en la empresa; solo cuando cambia.
- `private.is_trip_driver_today(trip uuid)`: `driver_id = auth.uid()`, `has_role(operator,'{driver}')`, `service_date = operator_today(operator)`, estado distinto de `cancelled`. `security definer` para no recursar en RLS.

## Módulo 2: `trips`
- Columnas: route_id, vehicle_id, driver_id (profiles), service_date, status (`trip_status`, default `scheduled`), started_at, ended_at, timestamps. `unique (route_id, service_date)`, `unique (id, operator_id)`.
- Grants: insert (operator_id, route_id, vehicle_id, driver_id, service_date); update (vehicle_id, driver_id, status, started_at, ended_at).
- Políticas: owner/staff select/insert/update; chofer select si `is_trip_driver_today(id)`; padre select si algún hijo suyo tiene `attendance` en el viaje (`private.is_guardian_of_trip(trip)`).

## Módulo 3: `attendance`
- trip_id, student_id (FKs compuestas), status (`attendance_status`, default `expected`), timestamps; `unique (trip_id, student_id)`.
- Grants: insert (operator_id, trip_id, student_id, status); update (status).
- Políticas: owner/staff s/i/u; chofer select del viaje de hoy; padre select si `is_guardian_of(student_id)`.

## Módulo 4: `trip_events`
- trip_id, type (`trip_event_type`), student_id opcional, created_by default `auth.uid()`, created_at. Sin update ni delete (bitácora).
- Políticas: owner/staff select/insert; chofer select del viaje de hoy; padre select si es viaje de su hijo y (`student_id` nulo o hijo suyo).

## Módulo 5: `calendar_days`
- day, school_id opcional (FK compuesta), reason, active, timestamps; único activo por (operator, school, day) `nulls not distinct`.
- Solo owner/staff select/insert/update.

## Módulo 6: chofer ve niños y paradas de su viaje de hoy
- Política select en `students` y `route_stops`: existe `attendance`/viaje de hoy del chofer con ese estudiante (`private.is_student_on_my_trip_today(student)`), parada activa de la ruta del viaje.

## Módulo 7: tipos
- `pnpm db:types`; verificación completa.

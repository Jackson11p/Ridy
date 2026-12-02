# ATDE-33 — Tareas

- [x] **ATDE-33-T01** — `is_school_day`, `create_trips_for_day`, `create_attendance_for_day` y `create_daily_trips(as_of)`; pgTAP con fechas simuladas (zonas, calendario, inactivos, idempotencia, `absent_notified`, permisos).
  - Rojo: 3 archivos `create-daily-trips*.test.sql` fallan con 42883 (funciones inexistentes). Verde: 24/24; `pnpm test:db` 44 archivos, 718 pruebas OK.
- [x] **ATDE-33-T02** — Job pg_cron `create-daily-trips` cada hora; prueba en `cron.job`; `pnpm db:types` (sin cambios esperados), `pnpm typecheck`, `pnpm lint`, `pnpm test`, `pnpm test:db` verdes.
  - Rojo: prueba 15 de `create-daily-trips.test.sql` sin fila en `cron.job`. Verde: `pnpm test:db` 44 archivos, 719 OK; `db:types` sin cambios; typecheck, lint y `pnpm test` (236) OK.
- [x] **ATDE-33-T03** — Corrección de reviwer: excluir rutas de colegio inactivo; una empresa con zona horaria inválida se salta sin tumbar el lote (filtro contra `pg_timezone_names`) y el owner ya no puede guardar una zona inválida al editar su empresa (validación en update).
  - Rojo: `create-daily-trips-inactive` muere con 22023 ("Mars/Base") y, ya filtrada la zona, crea viaje para la ruta del colegio inactivo; `operators-timezone` sin excepción al guardar 'Mars/Base'. Verde: `pnpm test:db` 45 archivos, 722 OK; typecheck, lint y `pnpm test` (236) OK.

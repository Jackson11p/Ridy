# ATDE-33 — Tareas

- [ ] **ATDE-33-T01** — `is_school_day`, `create_trips_for_day`, `create_attendance_for_day` y `create_daily_trips(as_of)`; pgTAP con fechas simuladas (zonas, calendario, inactivos, idempotencia, `absent_notified`, permisos).
- [ ] **ATDE-33-T02** — Job pg_cron `create-daily-trips` cada hora; prueba en `cron.job`; `pnpm db:types` (sin cambios esperados), `pnpm typecheck`, `pnpm lint`, `pnpm test`, `pnpm test:db` verdes.

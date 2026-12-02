# ATDE-31 — Tareas

- [ ] **ATDE-31-T01** — `trips` + `trip_status` + `operator_today`, validación de chofer, `is_trip_driver_today`; RLS owner/staff y chofer de hoy (pgTAP: otro día, otro chofer, membresía inactiva, otra empresa, anon).
- [ ] **ATDE-31-T02** — `attendance` + `attendance_status`; RLS owner/staff, chofer de hoy, padre de su hijo; política padre en `trips` vía asistencia de sus hijos.
- [ ] **ATDE-31-T03** — `trip_events` + `trip_event_type`, solo agregar; RLS owner/staff, chofer de hoy, padre solo eventos generales o de su hijo.
- [ ] **ATDE-31-T04** — `calendar_days` por empresa o colegio; RLS solo owner/staff; único activo por día.
- [ ] **ATDE-31-T05** — Chofer del viaje de hoy ve `students` y `route_stops` activas de ese viaje; nada de otros días ni rutas.
- [ ] **ATDE-31-T06** — `pnpm db:types`; `pnpm typecheck`, `pnpm lint`, `pnpm test`, `pnpm test:db` verdes.

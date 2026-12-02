# ATDE-31 — Tareas

- [x] **ATDE-31-T01** — `trips` + `trip_status` + `operator_today`, validación de chofer, `is_trip_driver_today`; RLS owner/staff y chofer de hoy (pgTAP: otro día, otro chofer, membresía inactiva, otra empresa, anon).
  - Rojo: trips.test.sql y trips-driver.test.sql fallan con `relation "public.trips" does not exist`. Verde: 30/30; `pnpm test:db` 516 OK.
- [x] **ATDE-31-T02** — `attendance` + `attendance_status`; RLS owner/staff, chofer de hoy, padre de su hijo; política padre en `trips` vía asistencia de sus hijos.
  - Rojo: attendance.test.sql y attendance-roles.test.sql fallan con `relation "public.attendance" does not exist`. Verde: 27/27; `pnpm test:db` 543 OK.
- [x] **ATDE-31-T03** — `trip_events` + `trip_event_type`, solo agregar; RLS owner/staff, chofer de hoy, padre solo eventos generales o de su hijo.
  - Rojo: trip-events.test.sql y trip-events-roles.test.sql fallan con `relation "public.trip_events" does not exist`. Verde: 23/23; `pnpm test:db` 566 OK.
- [x] **ATDE-31-T04** — `calendar_days` por empresa o colegio; RLS solo owner/staff; único activo por día.
  - Rojo: calendar-days.test.sql falla con `relation "public.calendar_days" does not exist`. Verde: 15/15; `pnpm test:db` 581 OK.
- [x] **ATDE-31-T05** — Chofer del viaje de hoy ve `students` y `route_stops` activas de ese viaje; nada de otros días ni rutas.
  - Rojo: trip-students-driver.test.sql 4/9 fallan (chofer no ve niños ni paradas). Verde: 9/9; `pnpm test:db` 590 OK (padre y owner/staff sin cambios).
- [x] **ATDE-31-T06** — `pnpm db:types`; `pnpm typecheck`, `pnpm lint`, `pnpm test`, `pnpm test:db` verdes.
  - Tipos regenerados (4 tablas y 3 enums nuevos). typecheck y lint OK; `pnpm test` 236/236; `pnpm test:db` 590/590.
- [x] **ATDE-31-T07** — Corrección de reviwer: chofer de hoy no ve paradas de niños inactivos ni de rutas inactivas (como el padre); prueba de "hoy" que falle si se usa la fecha UTC en vez de la zona de la empresa.
  - Rojo: trip-stops-driver-active.test.sql 2/3 fallan (chofer ve parada de niño inactivo y de ruta inactiva). trips-driver-timezone.test.sql pasó ya en rojo: queda como regresión (la impl usaba la zona de la empresa). Verde: 6/6; `pnpm test:db` 596 OK; typecheck y lint OK; tipos sin cambios.

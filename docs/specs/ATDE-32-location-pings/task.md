# ATDE-32 — Tareas

- [ ] **ATDE-32-T01** — `location_pings` particionada + `ensure_location_pings_partitions` + índice + RLS (chofer de hoy en curso escribe; padre del viaje lee en curso; resto nada; partición directa cerrada).
- [ ] **ATDE-32-T02** — `purge_location_pings` + pg_cron (jobs diarios de particiones y purga); pgTAP con fechas simuladas, corte exacto e idempotencia.
- [ ] **ATDE-32-T03** — `pnpm db:types`; `pnpm typecheck`, `pnpm lint`, `pnpm test`, `pnpm test:db` verdes.

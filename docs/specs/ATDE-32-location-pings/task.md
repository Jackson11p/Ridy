# ATDE-32 — Tareas

- [x] **ATDE-32-T01** — `location_pings` particionada + `ensure_location_pings_partitions` + índice + RLS (chofer de hoy en curso escribe; padre del viaje lee en curso; resto nada; partición directa cerrada).
  - Rojo: `location-pings*.test.sql` 0/30 (relation location_pings does not exist). Verde: 30/30; suite 39 archivos/657 OK.
- [x] **ATDE-32-T02** — `purge_location_pings` + pg_cron (jobs diarios de particiones y purga); pgTAP con fechas simuladas, corte exacto e idempotencia.
  - Rojo: `location-pings-purge.test.sql` 0/10 (purge_location_pings no existe). Verde: 10/10; suite 40 archivos/667 OK.
- [x] **ATDE-32-T03** — `pnpm db:types`; `pnpm typecheck`, `pnpm lint`, `pnpm test`, `pnpm test:db` verdes.
  - Verde: db:types (+location_pings y particiones y2026m12/y2027m01); typecheck, lint OK; test 35 suites/236; test:db 40 archivos/667.
- [x] **ATDE-32-T04** — Particiones en schema `private` (fuera de la API y de los tipos generados): `create_location_pings_partition` crea ahí; las ya creadas se mueven; tipos sin particiones.
  - Rojo: 8 fallos (particiones en public; `private.location_pings_y*` no existe). Verde: test:db 40 archivos/669; tipos sin particiones; typecheck, lint, test 35/236 OK.
- [x] **ATDE-32-T05** — Corrección de reviwer: el padre lee solo si el viaje en curso es **de hoy** (fecha local de la empresa), simétrico al insert; jobs pg_cron reprogramados a la madrugada de Costa Rica (09:00/09:30 UTC) con comentario correcto.
  - Rojo: 4 fallos (padre lee viaje de ayer en curso; cron.job en 03:00/03:30 UTC). Verde: test:db 40 archivos/670; tipos sin cambios; typecheck, lint, test 236 OK.

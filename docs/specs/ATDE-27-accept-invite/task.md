# ATDE-27 — Tareas

- [ ] **ATDE-27-T01** — pgTAP `accept-invites.test.sql` (rojo) + migración `accept_invites(profile)` solo `service_role`: encargado y chofer, vigencia, teléfono confirmado, idempotencia, vínculo inactivo intacto, sin execute/insert para clientes.
- [ ] **ATDE-27-T02** — Edge Function `accept-invite` (pasarela: JWT → `getUser` → RPC con service_role) + `verify_jwt` en `config.toml`; humo local con y sin JWT.
- [ ] **ATDE-27-T03** — `pnpm db:types`; `pnpm typecheck`, `pnpm lint`, `pnpm test`, `pnpm test:db` verdes.

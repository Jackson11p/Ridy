# ATDE-27 — Tareas

- [x] **ATDE-27-T01** — pgTAP `accept-invites.test.sql` (rojo) + migración `accept_invites(profile)` solo `service_role`: encargado y chofer, vigencia, teléfono confirmado, idempotencia, vínculo inactivo intacto, sin execute/insert para clientes.
  - Evidencia: rojo `function "public.accept_invites(uuid)" does not exist`; verde 27/27, `pnpm test:db` 24 archivos / 457 OK.
- [x] **ATDE-27-T02** — Edge Function `accept-invite` (pasarela: JWT → `getUser` → RPC con service_role) + `verify_jwt` en `config.toml`; humo local con y sin JWT.
  - Evidencia: rojo 404 `Function not found`; humo `functions serve`: sin JWT 401, JWT inválido 401, GET 405, chofer invitado `{"linked":1}` y luego `{"linked":0}`; rpc directa anon 401 / authenticated 403 (42501).
- [x] **ATDE-27-T03** — `pnpm db:types`; `pnpm typecheck`, `pnpm lint`, `pnpm test`, `pnpm test:db` verdes.
  - Evidencia: tipos con `accept_invites: { Args: { profile: string }; Returns: number }`; typecheck y lint OK; jest 22 suites / 143 OK; `pnpm test:db` 24 archivos / 457 OK.
- [x] **ATDE-27-T04** — Corrección de reviwer: partir `accept_invites` en funciones < 30 líneas (helper en `private`, execute solo para el owner/service_role) y repartir pruebas en archivos < 150 líneas, sumando chofer con membership driver previa activa (acepta) e inactiva (queda pendiente) e insert de `anon` en `guardians`/`memberships`.
  - Evidencia: rojo `function "private.link_invitation(uuid, public.invitations)" does not exist` (chofer previo activo/inactivo e insert anon ya en verde con T01); verde accept-invites 22/22 (118 líneas) y -links 18/18 (97 líneas); `pnpm test:db` 25 archivos / 470 OK; tipos sin cambios; typecheck, lint OK; jest 22 suites / 143 OK.

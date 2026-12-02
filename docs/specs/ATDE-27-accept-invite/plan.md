# ATDE-27 — Plan

## Módulo 1: función SQL `public.accept_invites(profile uuid)` (migración nueva)
- `security definer`, `search_path = ''`, `plpgsql`. Execute revocado a `public`, `anon`, `authenticated`; concedido solo a `service_role`.
- Identidad: lee `phone` y `phone_confirmed_at` de `auth.users` por `profile`; sin confirmar o perfil inactivo → devuelve 0.
- Selecciona invitaciones `active`, `accepted_at is null`, `expires_at > now()`, `phone` igual, con empresa activa; `for update skip locked` (dos llamadas en paralelo no aplican la misma).
- Estudiante (`student_id` no nulo): solo si el estudiante está activo.
  - Sin vínculo → inserta `guardians` (relación de la invitación) y acepta.
  - Vínculo activo → solo acepta.
  - Vínculo inactivo → no toca nada (decide el transportista).
- Rol (`role = 'driver'`): misma lógica sobre `memberships (profile, operator, role)`. Otros roles se ignoran (solo driver se invita hoy).
- Aceptar = `accepted_at = now()`. Devuelve `int` con vínculos creados.
- Reusa `private.set_updated_at`. Funciones < 30 líneas (§4): la comprobación "vínculo previo" va en un helper `private` (solo `service_role`).

## Módulo 2: Edge Function `supabase/functions/accept-invite/index.ts`
- Deno 2 (edge runtime local ya habilitado). Dep: `npm:@supabase/supabase-js@2` (misma lib aprobada en §2).
- `verify_jwt = true` en `config.toml` → sin sesión, 401 antes del código.
- Obtiene el usuario con `auth.getUser(jwt)`; ignora el cuerpo del pedido.
- Cliente con `SUPABASE_SERVICE_ROLE_KEY` (env del runtime) llama `rpc('accept_invites', { profile: user.id })`.
- Responde `{ linked: n }`; errores → 500 sin detalles internos. Solo `POST`.

## Módulo 3: tipos
- `pnpm db:types` → `accept_invites` en `Database['public']['Functions']`.

## Pruebas
- pgTAP `supabase/tests/accept-invites.test.sql`: guardián y chofer felices, teléfono distinto, sin confirmar, vencida, usada, inactiva, empresa/estudiante/perfil inactivo, idempotencia, vínculo inactivo no reactivado, otra empresa con mismo teléfono (vincula ambas, cada una la suya), `anon`/`authenticated` sin execute ni insert directo.
- Humo local: `supabase functions serve` + curl con JWT de prueba → `{ linked: n }`; sin JWT → 401.

## Riesgos
- Teléfono con `+` en Auth: hoy no ocurre (fixtures y GoTrue guardan dígitos); se compara literal, sin normalizar.
- La función no ejecuta en remoto hasta que el dev la despliegue (nunca Claude).

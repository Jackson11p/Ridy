# ATDE-27 — accept-invite: vínculo automático por teléfono

## Objetivo
Camino A: el padre o chofer invitado solo inicia sesión con el mismo número (verificado por OTP) y queda vinculado sin más pasos.

## Requisitos
- Al llamarla con sesión, la función busca invitaciones vigentes (activas, sin aceptar, no vencidas) del teléfono verificado de esa sesión.
- Invitación de estudiante → crea vínculo de encargado (`guardians`) con su relación. Invitación de chofer → crea `memberships` rol driver.
- Marca cada invitación aplicada como aceptada. Devuelve cuántos vínculos creó.
- Solo vincula si el teléfono confirmado de Auth coincide exactamente con el de la invitación; nunca usa teléfono ni ids enviados por el cliente.
- Idempotente: dos llamadas (o dos en paralelo) no duplican vínculos.

## Restricciones
- `service_role` solo en el entorno de la Edge Function; nunca en el repo ni en la app.
- El usuario no puede crear vínculos directamente ni ejecutar la lógica de aceptación con su rol.
- Invitaciones vencidas, usadas o desactivadas se ignoran; estudiante o empresa inactivos, o perfil inactivo → no vincula.

## Criterios de aceptación
- [ ] Teléfono igual y confirmado → vínculo creado e invitación aceptada; teléfono distinto o sin confirmar → nada.
- [ ] Segunda llamada → 0 vínculos nuevos.
- [ ] Vencida/usada/inactiva → ignorada.
- [ ] `anon` y `authenticated` no ejecutan la aceptación ni insertan `guardians`/`memberships` (pruebas pgTAP).

## Supuestos
- Lógica en una función SQL ejecutable solo por `service_role` (probada con pgTAP); la Edge Function es una pasarela sin reglas (no hay runner Deno, ADR-0001) y se verifica con prueba de humo local.
- Vínculo previo **inactivo** (lo desactivó el transportista): no se reactiva solo; la invitación queda pendiente y el dueño decide.
- Vínculo previo activo → la invitación se marca aceptada sin duplicar.
- Teléfono: dígitos sin `+`, como guardan `auth.users.phone` e `invitations.phone`.
- Llamar a la función desde la app tras el login queda para ATDE-29 (consumidor).

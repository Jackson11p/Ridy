# RIDY-0005 — Archivo `constants.ts` para constantes compartidas

## Objetivo
Que las constantes que usan varios archivos vivan en un solo lugar conocido, para no repetir números mágicos ni importar constantes desde archivos con lógica.

## Requisitos
- Cada feature que comparta constantes tiene `src/features/<f>/constants.ts`.
- Las constantes genéricas (usadas por varios features) van en `src/constants.ts`.
- `constants.ts` solo contiene constantes exportadas: sin funciones, sin lógica, sin imports de I/O.
- Una constante usada por un solo archivo se queda privada en ese archivo (YAGNI).
- La regla queda escrita en `docs/adr/0001-capas-y-runner.md`, que siguen coder y reviwer.

## Restricciones
- Sin cambio de comportamiento: las pruebas existentes siguen verdes.
- No se crea `constants.ts` vacío ni "por si acaso".

## Criterios de aceptación
- [ ] ADR-0001 muestra `constants.ts` en el árbol y la regla en sus decisiones.
- [ ] `CODE_LENGTH` y `RESEND_SECONDS` (auth) salen de `domain/rules.ts` a `features/auth/constants.ts`.
- [ ] `pnpm typecheck`, `pnpm lint` y `pnpm test` verdes.

## Supuestos
- Pedido sin ticket: número `RIDY-0005` (siguiente libre), nombre `constants-ts`.
- "Constantes para otros files" = constantes compartidas; las privadas de un archivo no se mueven.
- Ubicación en la raíz del feature (no en una capa) porque las usan varias capas.

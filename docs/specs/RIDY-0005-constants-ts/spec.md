# RIDY-0005 — Directorio `constants/` para constantes compartidas

## Objetivo
Que las constantes que usan varios archivos vivan en un solo lugar conocido, para no repetir números mágicos ni importar constantes desde archivos con lógica.

## Requisitos
- Todas las constantes compartidas viven en el directorio `src/constants/`, un archivo por feature o tema (`auth.ts`, …).
- Esos archivos solo contienen constantes exportadas: sin funciones, sin lógica, sin imports de I/O.
- Una constante usada por un solo archivo se queda privada en ese archivo (YAGNI).
- La regla queda escrita en `docs/adr/0001-capas-y-runner.md`, que siguen coder y reviwer.

## Restricciones
- Sin cambio de comportamiento: las pruebas existentes siguen verdes.
- No se crea un archivo de constantes vacío ni "por si acaso".

## Criterios de aceptación
- [ ] ADR-0001 muestra `constants/` en el árbol y la regla en sus decisiones.
- [ ] `CODE_LENGTH` y `RESEND_SECONDS` (auth) salen de `domain/rules.ts` a `src/constants/auth.ts`.
- [ ] `pnpm typecheck`, `pnpm lint` y `pnpm test` verdes.

## Supuestos
- Pedido sin ticket: número `RIDY-0005` (siguiente libre), nombre `constants-ts`.
- "Constantes para otros files" = constantes compartidas; las privadas de un archivo no se mueven.
- Un solo directorio `src/constants/` (pedido del usuario); se importa con el alias `@/constants/<archivo>`.

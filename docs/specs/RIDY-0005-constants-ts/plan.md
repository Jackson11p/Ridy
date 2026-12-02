# RIDY-0005 — Plan

## Módulo 1: regla en ADR-0001
- Árbol de capas: agregar el directorio `src/constants/`.
- Decisiones: viñeta "Constantes compartidas" con la regla de la spec (compartida → `src/constants/<tema>.ts`; privada → en su archivo; solo constantes).
- Fecha y origen de la regla (pedido del usuario, RIDY-0005), como la regla de hooks (ATDE-15-T16).

## Módulo 2: auth
- Hoy `domain/rules.ts` exporta `CODE_LENGTH` y `RESEND_SECONDS`; los usan `rules.ts`, `ui/code-field.tsx` y `rules.test.ts`.
- Nuevo `src/constants/auth.ts` con ambas; `rules.ts` y `code-field.tsx` las importan de ahí.
- `MS_PER_SECOND`, `SECONDS_PER_MINUTE`, regex y demás privadas de un archivo se quedan donde están.
- `domain` importa de `@/constants/auth` (archivo puro, sin dependencias): no rompe la regla de capas.

## Módulo 3: resto del repo
- Barrido: ninguna otra constante se comparte hoy entre archivos (las demás son privadas o de pruebas). No se crean más archivos en `src/constants/` hasta que hagan falta.

## Pruebas
- TDD: `src/constants/auth.test.ts` importa del archivo nuevo y fija los valores (rojo: el archivo no existe).
- `rules.test.ts` deja de importar `RESEND_SECONDS` desde `rules`.
- Verificación: `pnpm typecheck`, `pnpm lint`, `pnpm test`.

## Riesgos
- Ninguno de runtime; solo cambian imports.

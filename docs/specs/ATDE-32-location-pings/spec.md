# ATDE-32 — location_pings particionada por mes con purga a 30 días

## Objetivo
Guardar el historial mínimo de ubicación de cada viaje (una muestra cada 30–60 s desde el teléfono del chofer) para que el padre vea la última posición al abrir el mapa, y borrarlo a los 30 días (Ley 8968).

## Requisitos
- Cada muestra: viaje, empresa, punto y hora en que la guarda el servidor (UTC).
- Tabla particionada por mes; las particiones del mes actual y del siguiente se crean solas.
- Un job programado (pg_cron) borra todo lo que tenga más de 30 días, a diario.
- Consulta rápida de "última muestra del viaje".

## Acceso (RLS)
- Escribe solo el chofer asignado a un viaje **de hoy en curso**.
- Leen solo los encargados de un niño de ese viaje y solo mientras el viaje está en curso.
- Nadie más lee: ni dueño/staff, ni el chofer, ni otros padres, ni `anon`; tampoco entrando directo a una partición.
- Sin update; el borrado solo lo hace la purga del servidor.

## Criterios de aceptación
- [ ] Particiones mensuales creadas por función; job pg_cron registrado.
- [ ] Purga con fechas simuladas: borra lo anterior al corte de 30 días y conserva lo posterior.
- [ ] Índice por viaje y hora descendente.
- [ ] pgTAP por rol: chofer de hoy escribe, otro chofer o viaje no en curso no; padre del viaje lee solo en curso; staff/otros/anon nada; partición directa cerrada.

## Supuestos
- pg_cron ya está aprobado en la constitución (§6); no es dependencia nueva.
- La purga a 30 días es el requisito del ticket y de la ley, no un borrado ad hoc.
- Dueño/staff sin acceso al historial: ubicación de menores solo para padres con viaje activo (§6).
- Rama apilada sobre `ATDE-31-trips-attendance` (PR #21 sin mergear).

# ATDE-33 — create-daily-trips: viajes del día automáticos

## Objetivo
Que cada día de clases los viajes existan solos, con buseta, chofer habitual y lista de niños, para que el chofer solo toque "Iniciar ruta".

## Requisitos
- Por cada ruta activa de cada empresa activa se crea el viaje de **hoy en la zona horaria de esa empresa**, con la buseta de la ruta y su chofer habitual.
- Por cada parada activa de esa ruta (niño activo) se crea su asistencia en `expected`.
- Día sin clases en `calendar_days` (de toda la empresa o del colegio de la ruta) → no se crea el viaje.
- Idempotente: correrlo varias veces el mismo día no duplica viajes ni asistencias, y no pisa estados ya registrados (p. ej. `absent_notified`).
- Una ruta que no se puede armar (buseta inactiva, sin chofer habitual o chofer inactivo) se salta sin tumbar las demás.
- Lo dispara pg_cron, sin intervención de nadie.

## Criterios de aceptación
- [ ] Con fechas simuladas: crea viajes y asistencias del día local de cada empresa (dos zonas horarias distintas).
- [ ] Feriado de empresa y de colegio → sin viaje.
- [ ] Segunda corrida → 0 nuevos; `absent_notified` previo se conserva.
- [ ] Rutas/buseta/chofer/niños/paradas inactivos no generan viaje ni asistencia.
- [ ] Job pg_cron registrado; clientes no pueden ejecutar la función.

## Supuestos
- Sin Edge Function: pg_cron llama una función SQL directamente (más simple, sin `service_role` ni red, probada con pgTAP). Si luego hace falta HTTP (p. ej. avisos), se agrega la función.
- "Una vez al día por zona horaria": job cada hora; crea el día local de cada empresa la primera vez que corre tras su medianoche; después no hace nada por la unicidad (ruta, fecha).
- "Hoy no va" anticipado por rango aún no existe; cuando exista, ese ticket lo conecta aquí. Hoy se respeta cualquier asistencia ya registrada.
- Asistencias nuevas solo se agregan a viajes aún `scheduled` (no a viajes ya iniciados).
- Rama apilada sobre `ATDE-32-location-pings` (PR #22) → `ATDE-31` (PR #21).

# ATDE-31 — trips, attendance, trip_events y calendar_days con RLS

## Objetivo
Registrar cada viaje del día (ruta concreta con buseta y chofer reales), el estado de cada niño en él, la bitácora del viaje y los días sin clases, para que "Hoy" del chofer, avisos y "Hoy no va" tengan dónde apoyarse.

## Requisitos
- `trips`: ruta, buseta y chofer reales, fecha de servicio, estado, horas reales de inicio y fin. Un viaje por ruta y fecha.
- `attendance`: estado de cada niño en un viaje: esperado, ausente avisado, abordó, no salió, entregado. Un registro por niño y viaje.
- `trip_events`: bitácora de solo agregar: inicio, cerca de parada, llegada al colegio, fin, cambio de chofer o buseta, problema.
- `calendar_days`: días sin clases por empresa entera o por colegio.
- Todas con `operator_id`, UUID, fechas en UTC y sin borrado físico (se cancela o desactiva).

## Acceso (RLS)
- Dueño/staff: todo lo de su empresa.
- Chofer: solo sus viajes de **hoy** (fecha local de la empresa), su asistencia, su bitácora y los niños y paradas de esos viajes.
- Padre: viajes, asistencia y eventos de sus hijos activos; nunca datos de otros niños.
- Nadie ve ni toca otra empresa; `anon` nada.

## Criterios de aceptación
- [ ] Las 4 tablas existen con RLS y pruebas pgTAP por rol (dueño, staff, chofer, padre, otra empresa, anon).
- [ ] Chofer de otro día, chofer no asignado o con membresía inactiva → no ve el viaje.
- [ ] Chofer del viaje de hoy ve los niños y paradas de ese viaje (lo pendiente de ATDE-25).
- [ ] Solo un chofer activo de la empresa puede quedar asignado a un viaje.

## Supuestos
- Enums en inglés. Asistencia: `expected`, `absent_notified`, `boarded`, `no_show`, `delivered`. Viaje: `scheduled`, `in_progress`, `completed`, `cancelled`.
- "Hoy" = fecha en la zona horaria de la empresa (`operators.timezone`).
- Por ahora solo dueño/staff escriben. Las escrituras del chofer (iniciar, abordó, entregado) y del padre ("Hoy no va") irán por funciones SQL en sus tickets. `create-daily-trips` es ATDE-33.
- `trip_events` no guarda coordenadas (ubicación de menores va en `location_pings`, ATDE-32). El padre solo ve eventos generales del viaje o de su propio hijo.
- Teléfonos de encargados para el chofer: quedan para el ticket de la vista "Hoy" del chofer.
- Jira tenía ATDE-31 como Finalizada sin código en el repo; se reabrió.

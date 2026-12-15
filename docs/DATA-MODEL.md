# Modelo de datos

## SQLite v1

`records` contiene `id` (32 caracteres aleatorios hexadecimales o el ID estable del perfil), `kind`, `recorded_at`, `origin` y `fields` en JSON. Tiene un índice para tipo y fecha. Las fechas de eventos ingresadas manualmente representan días civiles locales. El momento de revisión se guarda por separado como instante UTC.

`documents` relaciona `id` con `records.id` y almacena `original` (BLOB) y `pages` (JSON con número de página, texto y método). El alta del registro y del documento es atómica. El original está limitado a 12 MB y los PDF a 40 páginas. Para una imagen se guarda la página 1. Los documentos de HEALTH02 tienen formato y huella SHA-256 para reconocer copias idénticas dentro del almacén. La revisión preserva el vínculo al original y el índice estable del candidato en la copia versionada de resultados.

| Tipo | Campos principales |
| --- | --- |
| `profile` | Alias, equipamiento habitual y restricciones informadas |
| `weight` | Valor en kg y nota opcional |
| `medication` | Nombre, dosis o toma informada, nota y fecha |
| `history` | Título, tipo de evento y nota |
| `document` | Nombre, cantidad de páginas, versión de parser y candidatos originales |
| `biomarker` | Nombre, resultado literal y numérico, unidad, referencia y laboratorio. Si se revisó, agrega documento, posición del candidato, página, método, evidencia original, rango de líneas cuando está disponible, valor/unidad/fecha/laboratorio/referencia originales y fecha de revisión |
| `routine` | Título, ejercicio, lugar, equipo, aprobación y restricciones consideradas |
| `session` | Rutina, ejercicio, series, repeticiones uniformes, carga, RPE, descanso, duración y dolor |
| `sleep` | Horas, calidad percibida y observaciones declaradas |
| `symptom` | Nombre, intensidad informada (0–10), zona/contexto y nota. No representa diagnóstico |
| `composition` | Nombre de medición, valor y unidad declarados, con método/nota opcional |
| `medicationUse` | Medicamento, cantidad/dosis textual, vía y nota de una toma ya realizada; no es una prescripción |

## Semántica y mapeo

`declared` identifica información ingresada por la persona. `reviewed` identifica transcripción comparada con el original por la persona. `synthetic` identifica todo registro de demostración. El enum reserva `derived` para cálculos persistidos. Actualmente el delta y el número de sesiones se calculan al renderizar. Verificación independiente e inferencias tienen su semántica definida en el roadmap.

Las series de laboratorio agrupan por nombre (normalización de espacios y mayúsculas) y unidad literal. Se preservan las grafías originales y se parsea coma o punto decimal sin convertir entre unidades. Las relaciones futuras deben permitir realinear unidades mediante transformaciones testadas y versionadas.

| Dominio | FHIR R4 | Estado |
| --- | --- | --- |
| Peso y analitos | `Observation` | Adaptador JSON local mínimo. LOINC solo para peso corporal. UCUM para unidades inequívocas. Estado de fuente desconocido |
| Persona | `Patient` | Pendiente de exportación consentida |
| Consultas y antecedentes | `Encounter`, `Condition` o `Observation` según semántica | Pendiente. Evitar mapear una declaración a un diagnóstico confirmado |
| Medicación | `MedicationStatement` o `MedicationAdministration` con la semántica de fuente | Pendiente. El formulario actual conserva texto informado |
| Estudios y originales | `DiagnosticReport`, `DocumentReference`, `Binary` y `Provenance` | Pendiente. Exportación de originales optativa por documento |

La versión del esquema se controla con `user_version`. Versiones futuras del archivo se rechazan al abrir. Para nuevos tipos o campos, definir compatibilidad de lectura, migración bajo transacción y prueba de apertura de una base anterior.

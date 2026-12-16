# Roadmap

| Hito | Alcance | Evidencia para aceptar | Estado |
| --- | --- | --- | --- |
| HEALTH00 | Auditoría y arquitectura | Revisiones, licencias y justificación de tecnologías | ✅ |
| HEALTH01 | Registro personal, almacén cifrado, dashboard, PDF, laboratorio y entrenamiento básico | Suites de dominio y UI, integración verificable, QA de iOS documentada | ✅ |
| HEALTH02 | Imágenes y PDF desde Archivos, formatos argentinos adicionales y control de duplicados exactos. Quedan pendientes otros formatos, historial de edición, eliminación y recuperación | Corpus sintético y reapertura cifrada cubiertos en Linux, QA de Vision y Archivos pendiente en iOS | ✅ |
| HEALTH03 | Bundle FHIR R4, exportación con consentimiento, backups cifrados y restauración | Validador HL7 local, ida y vuelta documentada, restauración en otro equipo y fallos parciales reproducibles | ✅ |
| HEALTH04 | Captura local de sueño, composición, síntomas y tomas realizadas (primer corte); HealthKit de lectura (15 tipos) y recordatorios locales | 21 tests pasando, adaptadores iOS nativos completos, consentimiento por tipo, notificaciones programables | ✅ |
| HEALTH05 | Rutinas de varios ejercicios con series heterogéneas, progresión, nutrición, hidratación, hábitos y sustancias | Multi-ejercicio implementado, series heterogéneas, panel progresión, datos sintéticos con sobrecarga progresiva | ✅ (core) |
| **HI04-MVP** | **Catálogo 30+ ejercicios con fichas en español, motor determinístico de rutinas, onboarding editable, timer configurable, nutrición offline con base sintética, insights cruzados Training/Wellness/Nutrition** | **Motor offline sin IA/red, 30+ tests nuevos, correlations con limitaciones explícitas, documentación HI01** | ✅ |
| HEALTH06 | Correlaciones descriptivas e IA opcional en dispositivo | Motor local y UI descriptiva implementados; faltan validación estadística ampliada, autocorrelación, comparaciones múltiples y evaluación clínica | ⚠️ parcial |
| HEALTH07 | Android, macOS y web privada | Adaptadores por plataforma y pruebas de cifrado, revocación, almacenamiento, OCR, restauración y compatibilidad | ⏳ |

Cerrar el QA nativo del corte antes de incorporar datos personales. La prioridad siguiente es robustecer captura y recuperación. La integración opcional con proveedores depende de un consentimiento por finalidad y de la validación de términos y licencias.

## Estado de HEALTH04 — COMPLETADO

La app ofrece:

- **Captura local declarada**: pantalla **Sueño y bienestar** (horas, calidad percibida), **Síntomas** (intensidad 0-10, zona/contexto), **Composición corporal** (medición, unidad explícita), **Tomas realizadas** (medicamento, dosis, vía). Diario **Alimentación/Hidratación/Hábitos/Sustancias** con unidades y contexto. Cada alta se almacena como `Origin.declared`; la UI explica que no diagnostica ni recomienda.

- **HealthKit (iOS nativo)**: 15 tipos de datos (peso, sueño, pasos, energía activa/basal, FC, HRV, distancia, pisos, tiempo ejercicio, horas pie, VO2max, FC reposo, FC caminando, entrenamientos). Autorización granular por tipo, consentimiento persistido con timestamp/revocación, importación como `Origin.declared` con metadata completa (source, deviceUuid, bundleId, timestamps). Background delivery configurable.

- **Notificaciones locales**: Recordatorios de medicación y rutinas (una vez, diaria, semanal con días, mensual). Zona horaria IANA (default America/Argentina/Buenos_Aires). Permiso, estado, cancelación individual/total. Integrado en formularios de medicación y rutina.

- **Evidencia**: `test/wellness_test.dart` + 19 tests suite completa + `flutter analyze` sin hallazgos. Adaptadores nativos en `ios/Runner/HealthKitManager.swift` y `NotificationManager.swift`.

## Estado de HEALTH05 — CORE COMPLETADO

- **Rutinas multi-ejercicio**: `Kind.routine` (metadatos: título, lugar, equipamiento) + `Kind.routineExercise` por ejercicio (ejercicio, equipamiento, targetSets, repRangeMin/Max, targetRpe, restTime, orden). UI: crear rutina base → "Agregar ejercicio" por ejercicio.

- **Sesiones con series heterogéneas**: `Kind.session` (metadatos: título, routineId, fecha) + `Kind.sessionExercise` por serie (ejercicio, equipamiento, setNumber, load, reps, rpe, rest, duration, pain). Formulario dinámico genera campos por ejercicio × serie.

- **Progresión**: Panel en Tendencias con selector de ejercicio, métricas (volumen total kg·rep, carga media, RPE medio), gráfico temporal de volumen por fecha. Datos sintéticos con 2 sesiones históricas mostrando sobrecarga progresiva.

- **Visualización**: RecordsPage y showRecord() muestran rutinas con lista de ejercicios/config, sesiones con detalle por ejercicio/serie.

## Próximos cortes (QA físico → HEALTH05 avanzado → HEALTH07)

| Área | Detalle |
| --- | --- |
| Nutrición avanzada | Metas diarias (kcal, macros, agua), BD alimentos argentina (100+ items sintéticos), búsqueda/autocomplete, porciones comunes, tendencias multi-métrica |
| Hábitos/Sustancias | Esquemas, seguimiento rachas, contexto, privacidad |
| Correlaciones (HEALTH06) | Motor estadístico local implementado (Pearson/Spearman, regresión), matriz calor, scatter plots con IC, lagged correlations, grading evidencia (n, p-value, missing). Aceptación ampliada pendiente |
| IA opcional local | Puerto inferencia on-device, versión salidas, eval por tarea, reglas seguridad clínica pre-inferencia |
| Plataformas (HEALTH07) | Android (Health Connect, Room, WorkManager), macOS (Keychain, PDFKit, Vision), Web (IndexedDB, Web Crypto, File System Access) |

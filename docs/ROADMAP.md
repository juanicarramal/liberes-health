# Roadmap

| Hito | Alcance | Evidencia para aceptar |
| --- | --- | --- |
| HEALTH00 | Auditoría y arquitectura | Revisiones, licencias y justificación de tecnologías |
| HEALTH01 | Registro personal, almacén cifrado, dashboard, PDF, laboratorio y entrenamiento básico | Suites de dominio y UI, integración verificable, QA de iOS documentada |
| HEALTH02 | Imágenes y PDF desde Archivos, formatos argentinos adicionales y control de duplicados exactos. Quedan pendientes otros formatos, historial de edición, eliminación y recuperación | Corpus sintético y reapertura cifrada cubiertos en Linux, QA de Vision y Archivos pendiente en iOS |
| HEALTH03 | Bundle FHIR R4, exportación con consentimiento, backups cifrados y restauración | Validador HL7 local, ida y vuelta documentada, restauración en otro equipo y fallos parciales reproducibles |
| HEALTH04 | Captura local de sueño, composición, síntomas y tomas realizadas (primer corte); después HealthKit de lectura y recordatorios locales | Análisis sin hallazgos y 19 pruebas aprobadas; queda por verificar todo el ciclo de permisos, revocación, zonas horarias, deduplicación y notificaciones en iPhone |
| HEALTH05 | Rutinas de varios ejercicios con series heterogéneas, progresión, nutrición, hidratación, hábitos y sustancias | Catálogos con procedencia por recurso, escalas y unidades legibles, pruebas offline y permisos |
| HEALTH06 | Correlaciones descriptivas e IA opcional en dispositivo | Calificación de evidencia, falsos positivos, regresiones de privacidad, latencia, batería y RAM, evaluación clínica independiente |
| HEALTH07 | Android, macOS y web privada | Adaptadores por plataforma y pruebas de cifrado, revocación, almacenamiento, OCR, restauración y compatibilidad |

Cerrar el QA nativo del corte antes de incorporar datos personales. La prioridad siguiente es robustecer captura y recuperación. La integración opcional con proveedores depende de un consentimiento por finalidad y de la validación de términos y licencias.

## Estado de HEALTH04

La app ya ofrece una pantalla local de **Sueño y bienestar** para registrar horas y calidad de sueño percibida, síntomas con intensidad declarada y contexto, composición corporal con unidad explícita y tomas de medicamentos que la persona ya realizó. Cada alta se almacena como `Origin.declared`; la pantalla explica que no diagnostica ni recomienda tratamientos. No hay conexión a HealthKit ni creación de notificaciones en este corte. `test/wellness_test.dart` cubre los tipos de registro y su escritura en el almacén de dominio; la suite completa pasó con 19 pruebas y el análisis sin hallazgos al habilitar la escritura del estado temporal del SDK.

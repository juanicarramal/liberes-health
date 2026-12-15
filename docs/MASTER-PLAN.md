# Plan maestro

Liberes Health es una plataforma personal para conservar y consultar información propia de salud. La primera plataforma clínica es iPhone. Los datos se conservan localmente y los ingresos manuales funcionan sin red. La experiencia inicial usa español de Argentina. No requiere una cuenta.

## Misiones

| Misión | Resultado | Evidencia y salida |
| --- | --- | --- |
| HEALTH00 | Auditoría de repositorios, comparación de alternativas, modelo, arquitectura y roadmap | Revisiones fijadas a commits cuando fue posible, decisiones registradas y riesgo por dependencia |
| HEALTH01 | Corte local de perfil, dashboard, peso, medicación, historia, PDF, laboratorio, entrenamiento y tendencias | Pruebas automatizadas Flutter. Aceptación nativa pendiente de Xcode y un iPhone con código configurado |
| HEALTH02 | Ampliar importación local, revisión clínica y resiliencia | Fixtures de imágenes/PDF y pérdida de acceso, migraciones verificadas, pruebas físicas por proveedor de Archivos |
| HEALTH03–06 | Interoperabilidad, captura, actividad diaria y análisis opcional | Criterios acumulativos en el roadmap |

## Alcance de los doce dominios

| Dominio | Entrega inicial | Siguiente corte |
| --- | --- | --- |
| Dashboard integral | Resumen de peso, sesiones, laboratorio, actividad y acciones | Composición personalizable de indicadores |
| Historia clínica | Eventos, síntomas como evento, medicación y laboratorio ordenados | Filtros, edición con historial y exportación |
| Documentos y estudios | PDF, original, texto por página y visor | Fotos, formatos adicionales, reprocesamiento y eliminación |
| Laboratorio | Extracción acotada en español y revisión individual | Unidades UCUM, terminología LOINC y referencias estructuradas versionadas |
| Medicamentos, aplicaciones y síntomas | Medicación, toma declarada y eventos | Esquemas, aplicaciones, recordatorios locales y síntomas estructurados |
| Entrenamiento | Catálogo propio mínimo, rutina de un ejercicio, aprobación y sesiones | Rutinas con varios ejercicios y valores individuales por serie |
| Nutrición e hidratación | Previsto | Diarios locales, hidratación y búsqueda opcional de alimentos |
| Peso y composición | Peso y tendencia | Composición y lectura de Apple Salud con permiso |
| Sueño y recuperación | Previsto | Diario y lectura optativa de agregados autorizados |
| Hábitos y sustancias | Previsto | Eventos declarados con unidades, contexto y privacidad |
| Inteligencia y correlaciones | Tendencias descriptivas | Correlaciones transparentes e IA local opcional |
| Exportaciones y backups | Mapeo preliminar de observaciones FHIR R4 | Exportación por selección, backup cifrado y restauración probada |

## Criterios de aceptación

Los flujos de edición deben escribir en el repositorio y sobrevivir al cierre en el camino clínico. Un fallo criptográfico bloquea el acceso. La UI debe avisar cuándo se explora una demo y preservar la procedencia de cada resultado. Toda extracción requiere aprobación antes de afectar gráficas. Las funciones de captura y OCR se aceptan con fixtures sintéticos. Cada integración externa debe justificar finalidad, datos, alcance, consentimiento y revocación.

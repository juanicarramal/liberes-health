# Liberes Health Intelligence — Documento fundacional v0.1

Origen: entregado por el operador en la sesión de trabajo del 15/12/2026.
Estado: fuente de mandatos HI00, HI01, HI04-MVP y HI-DEMO.

## Mandatos

### HI00 — Integración mínima

Definir puertos pequeños que reutilicen el dominio existente: catálogo, plan/rutina, objetivos, observaciones, evidencia, estado de capacidad y consultas cruzadas. Un vault, sin microservicios, broker, vector DB, runtime de IA o framework de plugins prematuro. Crear fixtures para demostrar objetivos compartidos y un insight Training/Wellness con método, n y limitaciones. No hacer que una correlación sea una recomendación médica. Documentar dónde conectaremos OCR/modelos, visión, nutrición y Wellness posteriormente. Si existe integración ASD Analytics aprovechable, inventariarla, no importar todo el motor.

### HI01 — Selección y reutilización

Inspeccionar upstreams de la fuente fundacional; no instalar aplicaciones completas. Registrar por candidato URL, commit, licencia de código/datos/medios/pesos, dependencias transitivas, evidencia, adopt/adapt/reference/reject y alternativa. Priorizar:

- Free Exercise DB JSON
- Wger media por elemento
- OpenGym UX
- OpenStrap algoritmos Dart
- NeuroKit2 oráculo
- Vision existente
- PaddleOCR laboratorio
- llama.cpp/Qwen pequeño como candidato
- MLX alternativo
- ONNX para visión
- USDA y catálogos regionales
- NutriLens pipeline
- OpenNutriTracker/OpenNutrition UX y snapshots

Verificar repositorios inaccesibles sin confiar en mirrors no oficiales. No copiar GPL/AGPL ni assets de terceros sin autorización/licencia compatible. No instalar modelos pesados ni descargar datasets gigantes sin presupuesto y necesidad comprobados. Crear scripts de importación reproducibles, manifiestos y hashes; no hotlink. Selecciones iniciales no son aprobación de redistribución.

### HI04-MVP — Prioridad absoluta funcional

- **Onboarding editable**: nivel, objetivos, días, duración, equipamiento real, preferencias y restricciones. No asumir salud ni datos del operador.
- **Catálogo offline normalizado**, buscador/filtros, fichas en español con instrucciones, músculos, equipo, alternativas y demostraciones visuales autorizadas o ilustraciones propias revisadas. Incluir al menos todos los ejercicios propuestos por el generador; si no se puede licenciar una imagen, crear guía propia o sustituir ejercicio y registrar limitación. Priorizar movimientos domésticos simples y equipo opcional.
- **Motor Dart determinístico de rutinas** basado en restricciones y disponibilidad; templates de cuerpo completo, 2–3 días no consecutivos para principiante sin restricciones conocidas, edición, sustitución segura, series/reps/descanso, explicación y confirmación del usuario. Sin cargas máximas, anclajes inseguros ni progresión automática ante dolor. No consejo clínico ni inferir enfermedad.
- **Reutilizar HEALTH05**: guardar rutina, iniciar sesión, mostrar ejercicio, registrar series heterogéneas, reps, carga, RPE, dolor y descanso; temporizador configurable, pausa/reanudación, persistencia tras cierre; historial y progreso por ejercicio. No perder datos previos ni introducir duplicación de modelos. El plan no requiere IA ni red.
- **Tests** de selección por equipo, restricciones, sustitución, sesiones, persistencia, catálogo, errores y no regresión. Probar modo avión con catálogo provisionado. Hacer el flujo completo antes de ampliar extras.

### HI-DEMO — Experiencia integral

Construir sobre UI actual, no reescribir. Navegación real, responsive y coherente en iPhone y macOS. Home con objetivos, 4 dominios, accesos e insights. Clinical: timeline, documentos, preview OCR, candidato y evidencia, biomarcadores. Wellness: sueño, hábitos, recuperación, actividad y síntomas. Training: funcional según sección anterior. Nutrition: diario, búsqueda de alimentos, receta, barcode y escáner de plato demo con regiones, porciones editables y cálculo determinístico sobre fixture; mostrar calorías estimadas, incertidumbre e ingredientes faltantes. Plan alimentario demo. Insights: gráficos existentes, ejemplos cruzados, evidencia y limitaciones. Perfil: objetivos, permisos, modelos/catálogos, backup, privacidad. Asistente demo de preguntas predefinidas, no fingir inferencia.

- Usar un modo demo aislado con `Origin.synthetic` o contrato equivalente, sin acceso al vault real. Etiquetar por capacidad functional/demo/experimental/unavailable. Nunca escribir fixtures al almacén personal, enviar notificaciones, leer HealthKit o activar cámara automáticamente. Los adaptadores simulados no pueden ejecutarse en contexto real. No presentar acciones falsas como completadas.
- Priorizar interacciones reales de navegación, edición de parámetros sintéticos y cálculos reproducibles; no botones muertos. Si no hay capacidad implementada, explicar estado. Capturas de pantallas sintéticas y recorrido documentado.

## Definición de hecho prioritaria

**MVP**: seleccionar equipamiento → generar primera rutina → ver instrucciones y medios autorizados → editar → entrenar y registrar series → cerrar/reabrir → consultar historial sin red.

**Demo**: recorrer todos los dominios con datos sintéticos, estados visibles y navegación integrada.

Si no es posible completar todo, entregar primero el ciclo real Training y después los flujos demo; reportar exactamente lo que funciona y lo pendiente.

## Referencias

- Repo: `/Users/juanitoflow/dev/projects/liberes-health`
- Baseline reportado: `c65d0dc` (HEALTH-QA02)
- QA02: PASS WITH LIMITATIONS
- Fecha de recepción: 15/12/2026

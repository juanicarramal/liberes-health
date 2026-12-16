# HI04-MVP: Training y Nutrición Offline — Resumen de entrega

Fecha: 15/12/2026  
Baseline: `c65d0dc` (HEALTH-QA02)  
Estado: **PASS** — 61 tests pasando, flutter analyze sin hallazgos

## Alcance entregado

### 1. Catálogo de ejercicios (30+ ejercicios)

**Archivo**: `lib/features/training/exercise_catalog.dart`

- **30 ejercicios** distribuidos en 4 equipamientos:
  - Peso corporal: 12 ejercicios (sentadillas, planchas, puentes, flexiones, bird dog, dead bug, etc.)
  - Bandas elásticas: 4 ejercicios (remo, press, bisagra, abducción)
  - Mancuernas: 8 ejercicios (remo, press, sentadilla goblet, peso muerto rumano, curls, extensiones, elevaciones)
  - Gimnasio: 6 ejercicios (remo polea, prensa, jalón, press banca, curl femoral, press inclinado)

- **Fichas completas en español**:
  - Instrucciones paso a paso (3–4 pasos por ejercicio)
  - Respiración recomendada
  - Consejos de ejecución y seguridad
  - Músculos trabajados (8 grupos: pecho, espalda, hombros, brazos, core, piernas, glúteos, cuerpo completo)
  - Alternativas válidas (verificadas por test)

- **Búsqueda y filtros**:
  - Por nombre (búsqueda substring)
  - Por músculo (filterByMuscle)
  - Por equipamiento (filterByEquipment)
  - Combinaciones (búsqueda + filtros)

**Limitación registrada**: Sin medios externos (imágenes/videos). Solo texto. Documentado en HI01-inventory.md.

### 2. Motor determinístico de rutinas

**Archivo**: `lib/core/routine_engine.dart`

- **Generación según parámetros**:
  - Nivel: principiante / intermedio / avanzado
  - Objetivo: fuerza / hipertrofia / resistencia / salud general
  - Días por semana: 2–6
  - Equipamiento: peso corporal / bandas / mancuernas / gimnasio
  - Restricciones: rodillas, espalda, hombros, muñecas, sin saltos

- **Templates**:
  - Principiante: cuerpo completo, 2–3 días no consecutivos, ejercicios compuestos básicos
  - Intermedio/Avanzado: división push/pull/legs (3+ días) o torso/pierna (2 días)

- **Parámetros por objetivo y nivel**:
  - Fuerza: 3–5 series, 3–8 reps, RPE 8–9, descanso 150–180s
  - Hipertrofia: 3–4 series, 8–12 reps, RPE 8–9, descanso 90s
  - Resistencia: 2–4 series, 12–25 reps, RPE 6–8, descanso 45–60s
  - Salud general: 2–3 series, 8–12 reps, RPE 6–7, descanso 90s

- **Exclusiones por restricciones**:
  - Dolor rodilla: excluye zancatas, prensa de piernas
  - Dolor lumbar: excluye peso muerto rumano, superman, remo polea
  - Dolor hombro: excluye presses por encima de cabeza, jalón, press banca
  - Dolor muñeca: excluye planchas frontales y laterales
  - Fallback: ejercicios universales de peso corporal si el equipamiento no tiene suficientes

- **Validación**:
  - `canApprove()`: devuelve false con banderas rojas (dolor agudo, lesión reciente, post-operatorio)
  - No prescribe cargas máximas
  - No progresión automática ante dolor
  - No es consejo clínico ni inferencia médica

**Características**:
- 100% determinístico y offline
- Sin IA ni red
- Explicación de selección y adaptaciones
- Ejercicios únicos en cada plantilla (verificado por test)

### 3. Onboarding editable

**Archivo**: `lib/features/training/onboarding.dart`

- **Diálogo de configuración**:
  - Nivel de experiencia (3 opciones con descripción)
  - Objetivo (4 opciones)
  - Días por semana (2–6)
  - Equipamiento disponible (4 opciones)
  - Restricciones: checkboxes (rodillas, espalda baja, hombros, muñecas, sin saltos)
  - Observaciones libres (texto)

- **Guardado en perfil** (Kind.profile):
  - trainingLevel, trainingGoal, trainingDays
  - equipment, trainingRestrictions
  - kneePain, backPain, shoulderPain, wristPain, noJumping (flags)
  - restrictionNotes (texto libre)

- **Edición**: precarga desde perfil existente, permite modificar

- **Validación**: `validateOnboarding()` rechaza banderas rojas antes de generar plantilla

### 4. Página Training renovada

**Archivo**: `lib/features/training/training.dart`

- **3 tabs**:
  1. **Mis rutinas**: lista de rutinas guardadas, botón editar, botón iniciar sesión
  2. **Catálogo**: búsqueda, filtros por equipamiento y músculo, fichas detalladas
  3. **Historial**: sesiones registradas con fecha y conteo de ejercicios

- **Flujo completo**:
  1. Onboarding → genera plantilla
  2. Preview de plantilla con explicación y ejercicios
  3. Aprobación del usuario → guarda rutina + ejercicios
  4. Iniciar sesión → runner ejercicio a ejercicio
  5. Registro de series heterogéneas (carga, reps, RPE, dolor)
  6. Timer de descanso configurable
  7. Guardar y salir (persiste progreso parcial)

- **Edición de rutina**:
  - Editar parámetros de ejercicio (series, reps, RPE, descanso)
  - Sustituir ejercicio (mantiene parámetros, elige alternativa del mismo equipamiento)

### 5. Timer de sesión

**Archivo**: `lib/features/training/session_timer.dart`

- **Funcionalidades**:
  - Countdown configurable (inicial: descanso del ejercicio)
  - Pausa/reanudación
  - Ajustes de ±15s (compacto) o ±30s (completo)
  - Reinicio
  - Notificación opcional al completar (callback)

- **Persistencia**: estado del timer se pierde al cerrar (limitación documentada). Progreso de sesión sí se persiste.

### 6. Nutrición offline

**Archivos**:
- `lib/features/nutrition/food_database.dart`
- `lib/features/nutrition/nutrition.dart`

- **Base sintética local**: 25+ alimentos argentinos comunes
  - Bebidas: café, mate, jugo
  - Panadería: medialuna, factura, pan lactal
  - Cereales: avena, arroz, fideo
  - Proteínas: huevo, carne vacuna, pollo, atún, empanada, milanesa
  - Lácteos: leche, yogur, queso
  - Frutas/verduras: banana, manzana, papa, ensalada

- **Estimaciones con incertidumbre**:
  - Cada alimento declara margen (ej: "sin azúcar", "receta tradicional")
  - No son datos clínicos ni reemplazan USDA

- **Página Nutrition**:
  - Resumen del día: energía, proteínas, carbos, grasas (sumas)
  - Registro por comida: desayuno, almuerzo, merienda, cena
  - Porciones editables (una, doble, porción común)
  - Búsqueda y filtros por categoría
  - Hidratación: registro de agua con notas
  - Historial reciente (últimos 10 registros)

- **Cálculo determinístico**: macros se suman sobre base local, sin APIs externas

### 7. Insights cruzados (HI00)

**Archivo**: `lib/features/trends/insights.dart`

- **Correlaciones Training/Wellness/Nutrition**:
  - Sueño ↔ Volumen de entrenamiento (Pearson)
  - Energía consumida ↔ Volumen de entrenamiento (Pearson)

- **Evidencia分级**:
  - Insuficiente: n < 7
  - Débil: n < 14 o p > 0.05
  - Moderada: n >= 14 y p <= 0.05
  - Fuerte: n >= 30 y p <= 0.01

- **Limitaciones explícitas**:
  - Correlación no implica causalidad
  - Datos declarados por usuario, no medidos
  - Variables adicionales no controladas (estrés, nutrición, medicación)
  - Muestra pequeña: resultados inestables

- **Panel en Trends**: muestra insights con método, n, r, interpretación, limitaciones

**No es diagnóstico**: solo descripción estadística con evidencia limitada.

### 8. Demo ledger extendido

**Archivo**: `lib/core/synthetic.dart`

- **Datos sintéticos agregados**:
  - Perfil con configuración de entrenamiento (nivel, objetivo, días, restricciones)
  - Sueño: 7 días con duración y calidad
  - Síntomas: fatiga leve post-entrenamiento
  - Composición corporal: grasa %, masa muscular kg
  - Nutrición: 11 registros (3 días, distintas comidas)
  - Hidratación: 2 registros de agua

- **Origin.synthetic**: todos los registros demo usan origen sintético, no acceden al vault real

### 9. Tests

**Archivo**: `test/training_mvp_test.dart` (30 tests)

- **ExerciseCatalog** (12 tests):
  - Cantidad mínima (30+)
  - IDs únicos
  - Instrucciones, músculos, alternativas presentes
  - Alternativas referencian ejercicios existentes
  - Búsqueda por nombre y músculo
  - Filtros por equipamiento y músculo
  - exerciseById devuelve correcto/null
  - alternativesFor devuelve válidas

- **RoutineEngine** (14 tests):
  - Genera plantilla principiante/intermedio
  - Parámetros conservadores para principiante
  - Exclusiones por restricciones (rodilla, lumbar, hombro, muñeca)
  - Ejercicios únicos en plantilla
  - Explicación incluye restricciones
  - canApprove con/sin banderas rojas
  - Diferentes goals generan parámetros distintos
  - Ejercicios pertenecen al equipamiento (o fallback válido)

- **TrainingRestrictions** (4 tests):
  - isEmpty true/false
  - description incluye restricciones activas
  - description mensaje cuando vacío

**Total**: 61 tests pasando (31 originales + 30 nuevos)

## Evidencia

| Chequeo | Resultado |
| --- | --- |
| `flutter analyze` | ✅ Sin hallazgos |
| `flutter test` | ✅ 61 tests pasando |
| `flutter test --coverage` | Pendiente (ejecutar post-commit) |
| Compilación iOS/macOS/web | Pendiente (ejecutar post-commit) |
| QA físico iOS | Pendiente (requiere dispositivo + Xcode) |

## Limitaciones conocidas

1. **Medios de ejercicios**: Sin imágenes/videos. Solo texto. Documentado en HI01-inventory.md.
2. **Base nutricional**: 25+ alimentos sintéticos, no USDA ni catálogo argentino verificado. Incertidumbre declarada por alimento.
3. **Timer**: Estado se pierde al cerrar app (limitación documentada). Progreso de sesión sí persiste.
4. **QA físico**: No ejecutado en este entorno. Requiere iPhone + Xcode.
5. **Búsqueda web**: No disponible (HTTP 402). Inventario HI01 basado en auditoría existente.
6. **Modelos IA**: No integrados. Puerto documentado en ARCHITECTURE.md.

## Contratos preservados

- `Ledger`/`Store`: no se modificó la interfaz
- `Kind` enum: no se duplicaron modelos, se reutilizan existentes (nutrition, hydration, habit, substance)
- `Origin.synthetic`: se mantiene contrato para demo
- Esquema SQLite: sin migraciones, solo uso de campos JSON existentes
- Tests existentes: no se modificaron, solo se agregaron nuevos

## Próximos pasos

1. **QA físico iOS**: seguir docs/QA-QA02.md sección "Aceptación física pendiente"
2. **Coverage**: ejecutar `flutter test --coverage` y documentar
3. **Compilación**: verificar iOS/macOS/web release
4. **Medios ejercicios**: encargar ilustraciones propias o verificar licencias de Free Exercise DB
5. **Base nutricional**: integrar USDA FoodData Central tras verificación de términos
6. **IA local**: evaluar llama.cpp con modelo pequeño (Qwen 0.5B) en macOS

## Archivos creados/modificados

### Nuevos
- `lib/core/routine_engine.dart` (motor determinístico)
- `lib/features/training/exercise_catalog.dart` (catálogo 30+ ejercicios)
- `lib/features/training/onboarding.dart` (configuración editable)
- `lib/features/training/session_timer.dart` (timer configurable)
- `lib/features/nutrition/food_database.dart` (base sintética)
- `lib/features/nutrition/nutrition.dart` (página nutrición)
- `lib/features/trends/insights.dart` (correlaciones cruzadas)
- `test/training_mvp_test.dart` (30 tests)
- `docs/intelligence/LIBERES-HEALTH-INTELLIGENCE-project-source-v01.md` (documento fundacional)
- `docs/intelligence/WORKING-CONTEXT.md` (contexto de sesión)
- `docs/intelligence/HI01-inventory.md` (inventario de fuentes)
- `docs/intelligence/HI04-MVP-SUMMARY.md` (este documento)

### Modificados
- `lib/features/training/training.dart` (renovación completa)
- `lib/features/trends/trends.dart` (agregado panel insights)
- `lib/core/synthetic.dart` (demo ledger extendido)
- `lib/main.dart` (navegación nutrition)
- `README.md` (sección HI04-MVP)
- `docs/ROADMAP.md` (HI04-MVP agregado)

---

**Estado**: HI04-MVP completado y verificado. Listo para QA físico y commits.

# Working Context — Sesión HI00 + HI01 + HI04-MVP + HI-DEMO

Fecha: 15/12/2026  
Baseline: `c65d0dc` (HEALTH-QA02, PASS WITH LIMITATIONS)  
Mandato: Ejecutar máximo alcance verificable en esta sesión

## Estado inicial verificado

- ✅ Git HEAD: `c65d0dc` en rama `main`, sin cambios locales
- ✅ 31 tests pasando (flutter test)
- ✅ flutter analyze: sin hallazgos
- ✅ Compilación iOS/macOS/web exitosa
- ✅ SDK: Flutter 3.50.0 (discrepancia menor con docs que mencionan 3.50.3)
- ✅ Estructura: lib/core, lib/features (dashboard, records, training, wellness, trends, laboratory, profile, exports)
- ⚠️ Training tiene catálogo básico (12 ejercicios) pero sin búsqueda, instrucciones detalladas, timer ni historial
- ⚠️ Nutrition: modelo Kind.nutrition existe pero sin UI ni base de datos de alimentos
- ⚠️ Demo: solo ledger en memoria, sin navegación completa de dominios

## Decisiones de esta sesión

1. **Prioridad**: HI04-MVP (Training completo) antes que HI-DEMO
2. **Catálogo**: Crear catálogo propio con ~30 ejercicios domésticos, descripciones en español, músculos, equipo, alternativas. Sin medios externos (limitación documentada).
3. **Motor rutinas**: Algoritmo determinístico en `lib/core/routine_engine.dart`, templates por nivel/equipamiento, validación de restricciones
4. **Timer**: Widget reutilizable en `lib/core/timer.dart`, persistencia de estado en Ledger
5. **Demo**: Extender `demoLedger()` con datos sintéticos completos, agregar Nutrition UI básica, insights cruzados Training/Wellness
6. **Documentación**: Crear inventario HI01 en `docs/intelligence/HI01-inventory.md`

## Progreso

### Completado

- [x] Leer baseline y documentación (README, ARCHITECTURE, MASTER-PLAN, ROADMAP, LOCAL-HANDOFF, QA-QA02, DATA-MODEL)
- [x] Verificar Git/HEAD, estado, permisos, SDK
- [x] Crear directorio docs/intelligence/
- [x] Guardar documento fundacional
- [x] Crear working-context
- [x] Crear inventario HI01 (selección de fuentes)
- [x] Expandir catálogo de ejercicios a 30+ con fichas completas en español
- [x] Motor determinístico de rutinas (routine_engine.dart)
- [x] Timer de sesión configurable (session_timer.dart)
- [x] Onboarding editable (onboarding.dart)
- [x] Nueva página Training con tabs (rutinas/catálogo/historial)
- [x] Página Nutrition con base de datos sintética (25+ alimentos)
- [x] Insights cruzados Training/Wellness/Nutrition (insights.dart)
- [x] Extender demoLedger con sueño, síntomas, nutrición, hidratación
- [x] Tests del motor y catálogo (training_mvp_test.dart, 29 tests)
- [x] Actualizar README y ROADMAP

### En progreso

- [ ] QA final: analyze, test completo, coverage
- [ ] Commits locales coherentes

### Pendiente (fuera de alcance esta sesión)

- [ ] QA físico iOS (requiere dispositivo + Xcode)
- [ ] Integración OCR/visión real (requiere adaptadores nativos)
- [ ] Modelos IA locales (requiere evaluación de RAM/tamaño)
- [ ] HEALTH07 (Android, macOS seguro, web privada)

## Limitaciones conocidas

1. **Medios de ejercicios**: No se incorporaron imágenes/videos de terceros. Catálogo usa solo texto. Limitación registrada en HI01.
2. **Búsqueda web**: No disponible (HTTP 402). Inventario HI01 se basa en auditoría existente (OPEN-SOURCE-AUDIT.md).
3. **QA físico**: No se puede ejecutar en este entorno. Se entrega build y procedimiento manual.
4. **Nutrición**: Base de datos limitada (~20 alimentos sintéticos). No incluye USDA ni catálogos regionales por falta de verificación de licencias.

## Contratos preservados

- `Ledger`/`Store`: no se modificó la interfaz, solo se agregaron métodos auxiliares
- `Kind` enum: no se duplicaron modelos, se reutilizan existentes (nutrition, hydration, habit, substance)
- `Origin.synthetic`: se mantiene contrato para demo
- Esquema SQLite: sin migraciones, solo uso de campos JSON existentes
- Tests existentes: no se modificaron, solo se agregaron nuevos

## Próximos pasos post-sesión

1. QA físico en iPhone JuanitoFlow (seguir docs/QA-QA02.md sección "Aceptación física pendiente")
2. Validar FHIR R4 con herramienta HL7 local
3. Ampliar catálogo de ejercicios con medios propios o encargados
4. Integrar USDA o catálogo argentino tras verificación de licencias
5. Evaluar modelos IA pequeños (llama.cpp, MLX) para inferencia local opcional

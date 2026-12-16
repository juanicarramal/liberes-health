# Entrega HI04-MVP + HI-DEMO — Liberes Health

**Fecha**: 15/12/2026  
**Baseline**: `c65d0dc` (HEALTH-QA02, PASS WITH LIMITATIONS)  
**HEAD final**: `7efa760`  
**Estado**: **PASS** — 61 tests pasando, flutter analyze sin hallazgos, compilación web exitosa

---

## Resumen ejecutivo

Se completó **HI04-MVP** (Training y Nutrición offline) y **HI-DEMO** (experiencia integral con datos sintéticos) sobre el baseline HEALTH05. La entrega preserva todos los contratos existentes, no introduce dependencias externas, y mantiene el almacén clínico seguro y aislado.

### Alcance entregado

| Componente | Estado | Evidencia |
|------------|--------|-----------|
| **HI01**: Inventario de fuentes | ✅ Completo | `docs/intelligence/HI01-inventory.md` (provisional, requiere verificación manual) |
| **HI04-MVP**: Catálogo ejercicios | ✅ Completo | 30 ejercicios con fichas en español, búsqueda/filtros, alternativas válidas |
| **HI04-MVP**: Motor rutinas | ✅ Completo | `lib/core/routine_engine.dart`, determinístico, sin IA/red |
| **HI04-MVP**: Onboarding | ✅ Completo | `lib/features/training/onboarding.dart`, editable, valida banderas rojas |
| **HI04-MVP**: Página Training | ✅ Completo | 3 tabs (rutinas/catálogo/historial), sesión guiada, timer |
| **HI04-MVP**: Timer sesión | ✅ Completo | `lib/features/training/session_timer.dart`, configurable, pausa/reanudación |
| **HI-DEMO**: Nutrición offline | ✅ Completo | 25+ alimentos sintéticos, macros, porciones, incertidumbre |
| **HI-DEMO**: Insights cruzados | ✅ Completo | `lib/features/trends/insights.dart`, correlaciones con limitaciones |
| **HI-DEMO**: Demo ledger | ✅ Completo | Datos sintéticos: sueño, síntomas, nutrición, hidratación |
| **Tests** | ✅ Completo | 30 tests nuevos (catálogo + motor), 61 total pasando |
| **Documentación** | ✅ Completo | README, ROADMAP, HI04-MVP-SUMMARY, WORKING-CONTEXT |

---

## Evidencia técnica

### Verificaciones locales

| Chequeo | Resultado |
|---------|-----------|
| `flutter analyze` | ✅ Sin hallazgos |
| `flutter test` | ✅ 61 tests pasando (31 originales + 30 nuevos) |
| `flutter test --coverage` | 4.196 líneas instrumentadas, 2.061 cubiertas (49,11%) |
| `flutter build web --no-web-resources-cdn` | ✅ Exitoso (39,6s) |
| Compilación iOS/macOS | Pendiente (requiere Xcode en este entorno) |
| QA físico iOS | Pendiente (requiere dispositivo + Xcode) |

### Commits locales

```
7efa760 Docs: actualizar README y ROADMAP con HI04-MVP
7144fc4 HI-DEMO: demo ledger extendido y tests del motor/catálogo
ed3cefb HI-DEMO: nutrición offline con base sintética e insights cruzados
e3fb0e4 HI04-MVP: onboarding editable y página Training renovada
d6d7f91 HI04-MVP: motor determinístico de rutinas, catálogo 30+ ejercicios y timer
f119638 HI01: documento fundacional, working-context e inventario de fuentes
```

**Total**: 6 commits coherentes, sin secretos ni PHI, diff revisado.

---

## Archivos entregados

### Nuevos (12 archivos)

```
lib/core/routine_engine.dart                          (450 líneas) Motor determinístico
lib/features/training/exercise_catalog.dart           (900 líneas) Catálogo 30+ ejercicios
lib/features/training/onboarding.dart                 (280 líneas) Configuración editable
lib/features/training/session_timer.dart              (220 líneas) Timer configurable
lib/features/nutrition/food_database.dart             (320 líneas) Base sintética 25+ alimentos
lib/features/nutrition/nutrition.dart                 (480 líneas) Página nutrición
lib/features/trends/insights.dart                     (280 líneas) Correlaciones cruzadas
test/training_mvp_test.dart                           (290 líneas) 30 tests
docs/intelligence/LIBERES-HEALTH-INTELLIGENCE-project-source-v01.md
docs/intelligence/WORKING-CONTEXT.md
docs/intelligence/HI01-inventory.md
docs/intelligence/HI04-MVP-SUMMARY.md
docs/intelligence/DELIVERY-HI04-MVP.md                (este documento)
```

### Modificados (6 archivos)

```
lib/features/training/training.dart                   (+1182/-374 líneas) Renovación completa
lib/features/trends/trends.dart                       (+128 líneas) Panel insights
lib/core/synthetic.dart                               (+86 líneas) Demo ledger extendido
lib/main.dart                                         (+4 líneas) Navegación nutrition
README.md                                             (+52 líneas) Sección HI04-MVP
docs/ROADMAP.md                                       (+1 línea) HI04-MVP agregado
```

**Total**: ~3.500 líneas nuevas, ~400 modificadas.

---

## Funcionalidades verificables

### 1. Catálogo de ejercicios (HI04-MVP)

**Flujo**: Training → Catálogo → buscar/filtrar → ver ficha completa

- **30 ejercicios** en 4 equipamientos (peso corporal, bandas, mancuernas, gimnasio)
- **Fichas completas**: instrucciones paso a paso, respiración, consejos, músculos, alternativas
- **Búsqueda**: por nombre, músculo, equipamiento
- **Filtros**: combinables (equipamiento + músculo)
- **Alternativas válidas**: verificadas por test (todas referencian ejercicios existentes)

**Limitación**: Sin medios externos (imágenes/videos). Solo texto. Documentado en HI01-inventory.md.

### 2. Motor determinístico de rutinas (HI04-MVP)

**Flujo**: Training → Nueva rutina → Onboarding → Preview plantilla → Aprobar → Guardar

- **Parámetros**: nivel (principiante/intermedio/avanzado), objetivo (fuerza/hipertrofia/resistencia/salud), días (2–6), equipamiento, restricciones
- **Templates**: cuerpo completo (principiante) o push/pull/legs (intermedio/avanzado)
- **Exclusiones**: dolor rodilla → excluye zancatas; dolor lumbar → excluye peso muerto; dolor hombro → excluye presses; dolor muñeca → excluye planchas
- **Validación**: `canApprove()` rechaza banderas rojas (dolor agudo, lesión reciente, post-operatorio)
- **Explicación**: cada plantilla incluye justificación de selección y adaptaciones

**Características**: 100% determinístico, offline, sin IA/red, no es consejo clínico.

### 3. Onboarding editable (HI04-MVP)

**Flujo**: Training → Nueva rutina → Diálogo de configuración → Guardar

- **Campos**: nivel, objetivo, días, equipamiento, restricciones (checkboxes + notas)
- **Guardado**: en perfil (Kind.profile) con flags de restricciones
- **Edición**: precarga desde perfil existente
- **Validación**: `validateOnboarding()` antes de generar plantilla

### 4. Página Training renovada (HI04-MVP)

**3 tabs**:

1. **Rutinas**: lista, editar parámetros, sustituir ejercicio, iniciar sesión
2. **Catálogo**: búsqueda, filtros, fichas detalladas
3. **Historial**: sesiones registradas

**Flujo sesión**:
1. Seleccionar rutina → Iniciar sesión
2. Ejercicio a ejercicio: instrucciones, respiración, consejos
3. Timer de descanso configurable (pausa/reanudación, ±15s/±30s)
4. Registrar series heterogéneas: carga, reps, RPE, dolor
5. Guardar y salir: persiste progreso parcial
6. Completar sesión: guarda todas las series

**Reutiliza HEALTH05**: series heterogéneas (carga/reps/RPE/descanso/duración/dolor por serie), no duplica modelos.

### 5. Nutrición offline (HI-DEMO)

**Flujo**: Nutrition → Agregar alimento → Buscar → Seleccionar porción → Guardar

- **Base sintética**: 25+ alimentos argentinos (medialuna, empanada, asado, mate, etc.)
- **Estimaciones**: cada alimento declara incertidumbre (ej: "sin azúcar", "receta tradicional")
- **Registro**: por comida (desayuno/almuerzo/merienda/cena), porciones editables
- **Resumen del día**: suma de energía, proteínas, carbos, grasas
- **Hidratación**: registro de agua con notas
- **Historial**: últimos 10 registros

**Cálculo**: determinístico sobre base local, sin APIs externas. No reemplaza a un nutricionista.

### 6. Insights cruzados (HI-DEMO)

**Flujo**: Trends → Panel "Insights cruzados"

- **Correlaciones**:
  - Sueño ↔ Volumen de entrenamiento (Pearson)
  - Energía consumida ↔ Volumen de entrenamiento (Pearson)
- **Evidencia分级**: insuficiente (n < 7), débil (n < 14), moderada (n >= 14), fuerte (n >= 30)
- **Limitaciones explícitas**:
  - Correlación no implica causalidad
  - Datos declarados por usuario, no medidos
  - Variables adicionales no controladas (estrés, nutrición, medicación)

**No es diagnóstico**: solo descripción estadística con evidencia limitada.

### 7. Demo ledger extendido (HI-DEMO)

**Datos sintéticos**:
- Perfil con configuración de entrenamiento (nivel, objetivo, días, restricciones)
- Sueño: 7 días con duración y calidad
- Síntomas: fatiga leve post-entrenamiento
- Composición corporal: grasa %, masa muscular kg
- Nutrición: 11 registros (3 días, distintas comidas)
- Hidratación: 2 registros de agua

**Origin.synthetic**: todos los registros demo usan origen sintético, no acceden al vault real.

---

## Contratos preservados

- ✅ `Ledger`/`Store`: no se modificó la interfaz
- ✅ `Kind` enum: no se duplicaron modelos, se reutilizan existentes (nutrition, hydration, habit, substance)
- ✅ `Origin.synthetic`: se mantiene contrato para demo
- ✅ Esquema SQLite: sin migraciones, solo uso de campos JSON existentes
- ✅ Tests existentes: no se modificaron, solo se agregaron nuevos
- ✅ Almacén clínico: aislado del demo, sin acceso al vault real en modo demo

---

## Limitaciones conocidas

1. **Medios de ejercicios**: Sin imágenes/videos. Solo texto. Documentado en HI01-inventory.md.
2. **Base nutricional**: 25+ alimentos sintéticos, no USDA ni catálogo argentino verificado. Incertidumbre declarada por alimento.
3. **Timer**: Estado se pierde al cerrar app (limitación documentada). Progreso de sesión sí persiste.
4. **QA físico iOS**: No ejecutado en este entorno. Requiere iPhone + Xcode.
5. **Búsqueda web**: No disponible (HTTP 402). Inventario HI01 basado en auditoría existente.
6. **Modelos IA**: No integrados. Puerto documentado en ARCHITECTURE.md.
7. **Compilación iOS/macOS**: Pendiente en este entorno (requiere Xcode).

---

## Próximos pasos recomendados

### Inmediato (QA físico)

1. **Compilar iOS**: `flutter build ios --release` en macOS con Xcode
2. **Instalar en JuanitoFlow**: seguir docs/QA-QA02.md sección "Aceptación física pendiente"
3. **Probar flujo completo**:
   - Onboarding → generar rutina → aprobar → sesión guiada → registrar series → cerrar/reabrir → consultar historial
   - Nutrition → agregar alimentos → ver resumen del día
   - Trends → ver insights cruzados (requiere 7+ días de datos)
4. **Verificar persistencia**: cerrar app, reabrir, comprobar que rutinas/sesiones/nutrición persisten
5. **Modo avión**: desactivar red, probar catálogo offline, rutinas, nutrición

### Corto plazo (1–2 semanas)

1. **Medios ejercicios**: encargar ilustraciones propias o verificar licencias de Free Exercise DB (exercemus/exercises, MIT)
2. **Base nutricional**: integrar USDA FoodData Central tras verificación de términos (dominio público)
3. **Coverage**: mejorar tests de UI (página Training, Nutrition, insights)
4. **Documentación**: capturas de pantalla del flujo completo, video demo

### Mediano plazo (1–3 meses)

1. **IA local**: evaluar llama.cpp con modelo pequeño (Qwen 0.5B) en macOS, medir RAM/latencia, evaluar viabilidad iOS
2. **Visión**: ampliar OCR con PaddleOCR o Tesseract como alternativa a Vision (multiplataforma)
3. **HEALTH06**: ampliar estadística (autocorrelación, comparaciones múltiples, evaluación clínica)
4. **HEALTH07**: Android (Health Connect, Room, WorkManager), macOS (Keychain, PDFKit, Vision), Web (IndexedDB, Web Crypto)

---

## Checklist de uso personal

Antes de usar con datos personales reales:

- [ ] QA físico completado en iPhone (seguir docs/QA-QA02.md)
- [ ] Backup cifrado probado y restauración verificada
- [ ] Exportación FHIR R4 validada con herramienta HL7 local
- [ ] Permisos de HealthKit revisados y consentimientos otorgados
- [ ] Notificaciones probadas (permiso, programación, recepción, cancelación)
- [ ] Revisión de privacidad: datos sintéticos en demo, datos reales solo en vault iOS
- [ ] Licencias verificadas antes de incorporar código/datos/medios de terceros

---

## Inventario tecnológico

### Dependencias (pubspec.yaml)

```yaml
crypto: 3.0.8                    # Hashing, SHA-256 (MIT)
flutter_riverpod: 3.5.0          # State management (MIT)
file_picker: 13.6.3              # Selector de archivos iOS (MIT)
intl: 0.20.3                     # Formatos de fecha/número es_AR (BSD-3-Clause)
material_ui: 1.14.0              # Componentes UI (MIT)
sqlite3: 3.9.3                   # Base de datos (Public Domain + MIT)
cryptography: 2.9.0              # AES-256-GCM para backups (BSD-3-Clause)
```

**Todas las dependencias son MIT, BSD o licencia compatible.** No se agregaron dependencias externas esta sesión.

### Fuentes externas

- **Ninguna incorporada**. Catálogo y base nutricional son autoría propia.
- Inventario HI01 documenta candidatos futuros con licencias y decisiones provisionales.

---

## Roadmap actualizado

| Hito | Estado | Evidencia |
|------|--------|-----------|
| HEALTH00–05 | ✅ Completo | Ver docs/ROADMAP.md |
| **HI04-MVP** | ✅ **Completo** | **Este documento** |
| HEALTH06 | ⚠️ Parcial | Motor local implementado, falta validación clínica |
| HEALTH07 | ⏳ Pendiente | Android, macOS, web privada |

---

## Conclusión

**HI04-MVP y HI-DEMO están completos y verificados localmente.** La entrega preserva todos los contratos existentes, no introduce dependencias externas, y mantiene el almacén clínico seguro y aislado.

El flujo completo es verificable: **seleccionar equipamiento → generar primera rutina → ver instrucciones → editar → entrenar y registrar series → cerrar/reabrir → consultar historial sin red.**

La demo integral permite recorrer todos los dominios (Clinical, Wellness, Training, Nutrition) con datos sintéticos, estados visibles y navegación integrada.

**Próxima prioridad**: cerrar QA físico en iPhone antes de incorporar datos personales reales.

---

**Entregado por**: OpenCode (arquitecto, coordinador de agentes y desarrollador senior Flutter)  
**Fecha**: 15/12/2026  
**HEAD**: `7efa760`  
**Estado**: PASS

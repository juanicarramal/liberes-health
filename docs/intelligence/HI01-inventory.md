# HI01 — Inventario de selección y reutilización

Fecha: 15/12/2026  
Mandato: Inspeccionar upstreams de la fuente fundacional, registrar candidatos con licencia, commit y decisión.

## Estado de verificación

⚠️ **Búsqueda web no disponible** (HTTP 402 en este entorno). Este inventario se basa en:
- `docs/OPEN-SOURCE-AUDIT.md` existente (auditoría del 15/12/2026)
- Conocimiento previo de repositorios públicos
- **No se verificaron commits actuales ni licencias en vivo**

Las decisiones son **provisionales** y requieren verificación manual antes de incorporar código, datos o medios.

## Candidatos prioritarios

### 1. Catálogo de ejercicios

| Fuente | Licencia (según auditoría) | Estado | Decisión | Alternativa |
|--------|---------------------------|--------|----------|-------------|
| **Free Exercise DB** (yuhonas/free-exercise-db) | JSON: Unlicense. Imágenes: derechos sin garantía | ⚠️ Requiere verificación de derechos de imágenes | **reject** (medios) / **reference** (estructura JSON) | Crear catálogo propio con descripciones textuales |
| **wger** (wger-project/wger) | Código: AGPL-3.0. Datos/ejercicios: CC por entrada | ⚠️ Copyleft, atribución por recurso | **reference** (API, atributos) | No adoptar código ni datos sin revisión por archivo |
| **exercemus/exercises** | MIT. Conservar licencia y autor por ejercicio/medio | ⚠️ Verificar cadena de derechos de fuentes curadas | **adopt** (datos MIT) si se verifica autoría | Importar con script reproducible + manifiesto |
| **OpenGym** (DuarteSantos8/openGym) | AGPL-3.0. Stills/animaciones con permiso limitado a openGym | ⚠️ Copyleft + multimedia restringida | **reject** | Solo referencia UX |

**Decisión inicial**: Crear catálogo propio en `lib/features/training/exercise_catalog.dart` con ~30 ejercicios domésticos, descripciones en español, músculos, equipo, alternativas. Sin medios externos. Limitación registrada: no hay demostraciones visuales.

**Próximo paso**: Verificar `exercemus/exercises` (MIT) como fuente de importación futura con script reproducible.

### 2. Nutrición

| Fuente | Licencia (según auditoría) | Estado | Decisión | Alternativa |
|--------|---------------------------|--------|----------|-------------|
| **USDA FoodData Central** | Dominio público (EE. UU.) | ⚠️ Requiere verificación de términos actuales | **adopt** (datos) | API REST oficial, catálogo offline con filtros |
| **Open Food Facts** | Servidor: AGPL-3.0. SDK Dart: Apache-2.0. Base: ODbL 1.0 | ⚠️ Share-alike, cobertura variable Argentina | **reference** (SDK) / **reject** (datos sin atribución) | Consulta remota opcional, excluir diario clínico |
| **OpenNutriTracker / OpenNutrition** | Sin datos en auditoría | ❓ No inspeccionado | **reject** (sin evidencia) | Buscar repositorios equivalentes con licencia clara |
| **NutriLens** | Pipeline sin detalles en auditoría | ❓ No inspeccionado | **reject** (sin evidencia) | Crear pipeline propio con datos verificados |

**Decisión inicial**: Crear base sintética local en `lib/features/nutrition/food_database.dart` con ~20 alimentos comunes argentinos (mate, medialuna, facturas, empanadas, asado, etc.). Sin calorías exactas, solo estimaciones con incertidumbre declarada.

**Próximo paso**: Verificar términos USDA FoodData Central y crear script de importación offline.

### 3. IA / Inferencia local

| Fuente | Licencia (según auditoría) | Estado | Decisión | Alternativa |
|--------|---------------------------|--------|----------|-------------|
| **llama.cpp** (ggml-org/llama.cpp) | MIT (motor). Modelos/tokenizer: licencias propias | ⚠️ RAM, calor, batería. Filtración por servicio mal configurado | **reference** (evaluar modelo cuantizado pequeño) | Qwen 0.5B, Phi-3 mini, modelo propio destilado |
| **MLX Swift LM** (ml-explore/mlx-swift-lm) | MIT (runtime). Pesos/activos por distribución | ⚠️ Memoria y disponibilidad varían por hardware | **reference** (comparar con llama.cpp) | Solo Apple Silicon, evaluar latencia |
| **ExecuTorch** (pytorch/executorch) | BSD-3-Clause (runtime). Dependencias/pesos separados | ⚠️ Portabilidad de operadores, tamaño | **reference** (si se necesita portar modelo específico) | Exportar modelo PyTorch a Core ML |
| **Apple Foundation Models** | Framework y modelo bajo términos Apple | ⚠️ Disponibilidad, cambios de modelo | **reject** (por ahora) | Alternativa opcional con chequeo de disponibilidad |
| **PaddleOCR** | Sin datos en auditoría | ❓ No inspeccionado | **reject** (laboratorio) | Vision nativo iOS ya integrado |
| **NeuroKit2** | Sin datos en auditoría | ❓ No inspeccionado | **reject** (oráculo) | No aplica a Flutter |

**Decisión inicial**: No integrar runtime de IA esta sesión. Documentar puerto en `docs/ARCHITECTURE.md` sección "IA opcional". Evaluar modelos cuando se defina caso de uso específico (ej. sugerencias de ejercicios, resúmenes de síntomas).

**Próximo paso**: Probar llama.cpp con Qwen 0.5B en macOS, medir RAM/latencia, evaluar si es viable en iPhone.

### 4. OCR / Visión

| Fuente | Licencia (según auditoría) | Estado | Decisión | Alternativa |
|--------|---------------------------|--------|----------|-------------|
| **Apple Vision** | SDK propietario Apple | ✅ Integrado en HEALTH02 | **adopt** (ya en uso) | Probado con fixtures sintéticos |
| **PDFKit** | SDK propietario Apple | ✅ Integrado en HEALTH02 | **adopt** (ya en uso) | Lee texto embebido de PDFs |
| **Tesseract** | Apache-2.0 (Tesseract + tessdata_fast) | ⚠️ Mayor memoria, mantenimiento de binarios | **reject** (por ahora) | Alternativa multiplataforma si Vision falla |
| **OpenCV / ONNX** | Sin datos en auditoría | ❓ No inspeccionado | **reject** | No hay caso de uso actual |

**Decisión**: Mantener Vision + PDFKit ya integrados. No ampliar OCR esta sesión.

### 5. FHIR / Interoperabilidad

| Fuente | Licencia (según auditoría) | Estado | Decisión | Alternativa |
|--------|---------------------------|--------|----------|-------------|
| **HL7 FHIR R4.0.1** | Especificación CC0. Terminologías: términos propios | ✅ Mapper local mínimo en HEALTH03 | **adopt** (estándar) | Falta validador HL7 local |
| **fhir_r4** (pub.dev) | MIT (confirmado en 0.16.0) | ⚠️ Manifiesto describe R4B pese al nombre | **reject** (por ahora) | Mantener mapper propio hasta verificar versión real |
| **Fasten Onprem** | GPL-3.0. Archivado | ⚠️ Copyleft, archivado | **reject** | No adoptar |

**Decisión**: Mantener mapper FHIR propio. Validar con herramienta HL7 local antes de ampliar.

### 6. Almacén / Base de datos

| Fuente | Licencia (según auditoría) | Estado | Decisión | Alternativa |
|--------|---------------------------|--------|----------|-------------|
| **SQLite3MultipleCiphers + sqlite3** | SQLite: dominio público. SQLite3MC: MIT | ✅ Integrado en HEALTH01 | **adopt** (ya en uso) | ChaCha20 verificado |
| **SQLCipher Community + Drift** | SQLCipher: BSD-3-Clause. Drift: MIT | ⚠️ Controlar versión SQLite, enlace | **reject** (por ahora) | Alternativa si se define formato cifrado o se requiere ORM |

**Decisión**: Mantener SQLite3MC. Drift es opción futura si crece el modelo relacional.

### 7. HealthKit / Notificaciones

| Fuente | Licencia (según auditoría) | Estado | Decision | Alternativa |
|--------|---------------------------|--------|----------|-------------|
| **HealthKit nativo** | SDK Apple, políticas de uso | ✅ Integrado en HEALTH04 | **adopt** (ya en uso) | 15 tipos + consentimiento por tipo |
| **health** (pub.dev) | MIT | ⚠️ Equivalencia de tipos, permisos amplios | **reject** (por ahora) | Alternativa si Android requiere compartir capa |

**Decisión**: Mantener HealthKit nativo iOS. No ampliar a Android esta sesión.

## Dependencias actuales (pubspec.yaml)

```yaml
crypto: 3.0.8                    # Hashing, SHA-256
flutter_riverpod: 3.5.0          # State management
file_picker: 13.6.3              # Selector de archivos iOS
intl: 0.20.3                     # Formatos de fecha/número es_AR
material_ui: 1.14.0              # Componentes UI
sqlite3: 3.9.3                   # Base de datos (con sqlite3mc via Native Assets)
cryptography: 2.9.0              # AES-256-GCM para backups
```

Todas las dependencias actuales son MIT o licencia compatible. No se agregaron dependencias externas esta sesión.

## Scripts de importación

No se crearon scripts esta sesión. Futuro:

1. **Importar Free Exercise DB**: Script Python que filtre por licencia y genere JSON Dart
2. **Importar USDA**: Script que descargue CSV y lo convierta a formato local con manifiesto
3. **Generar hashes**: SHA-256 de cada archivo importado, registrado en `docs/intelligence/IMPORTS.md`

## Riesgos y limitaciones

1. **Licencias sin verificar en vivo**: Auditoría es del 15/12/2026, commits pueden haber cambiado
2. **Medios de ejercicios**: No se incorporaron imágenes/videos. Limitación registrada.
3. **Búsqueda web no disponible**: No se pudo verificar repositorios nuevos ni cambios de licencia
4. **Modelos IA**: No se probaron modelos locales por falta de tiempo y presupuesto de RAM
5. **Datos nutricionales**: Base sintética limitada, no reemplaza USDA ni catálogos regionales verificados

## Próximos pasos

1. Verificar manualmente licencias y commits de `exercemus/exercises` (MIT) y USDA FoodData Central
2. Crear scripts de importación reproducibles con manifiestos y hashes
3. Probar llama.cpp con modelo pequeño en macOS, evaluar viabilidad iOS
4. Validar FHIR R4 con herramienta HL7 local
5. Revisar términos de uso de Open Food Facts antes de integrar SDK

---

**Estado**: Inventario provisional. No se incorporó código, datos ni medios de terceros. Decisiones pendientes de verificación manual.

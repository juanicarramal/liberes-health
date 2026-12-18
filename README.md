# Liberes Health

Aplicación personal de salud, historia clínica y entrenamiento. HEALTH00 define la arquitectura y el plan. HEALTH01 entrega el primer corte para QA local de iOS. HEALTH02 amplía la importación y la revisión de estudios. HEALTH03 completa backup cifrado y exportación FHIR R4. HEALTH04 primer corte: captura local y HealthKit. HEALTH05 rutinas multi-ejercicio con series heterogéneas. **HI04-MVP**: catálogo offline de ejercicios, motor determinístico de rutinas, onboarding editable, timer de sesión, nutrición con base sintética y insights cruzados.

## Estado actual

| Hito | Alcance | Evidencia |
| --- | --- | --- |
| **HEALTH00** | Auditoría, arquitectura, roadmap | Revisiones, licencias, decisiones fijadas |
| **HEALTH01** | Perfil, dashboard, historia, peso, medicación, laboratorio, entrenamiento, tendencias | Suites dominio/UI, QA macOS documentada |
| **HEALTH02** | Importación Archivos iOS (JPEG/PNG/HEIC/PDF), Vision OCR, revisión clínica, duplicados | Fixtures sintéticos, reapertura cifrada, parser argentino v2 |
| **HEALTH03** | Bundle FHIR R4, exportación con consentimiento, backups cifrados, restauración | Validador HL7 local, ida y vuelta, restauración en otro equipo, fallos parciales |
| **HEALTH04** | Captura local: sueño, síntomas, composición, tomas, diario (alimentos, hidratación, hábitos, sustancias); HealthKit 15 tipos + notificaciones | 21 tests pasando, adaptadores iOS nativos, consentimiento por tipo |
| **HEALTH05** | Rutinas multi-ejercicio, series heterogéneas (carga/reps/RPE/descanso por serie), progresión | Datos sintéticos con sobrecarga progresiva, panel tendencias |
| **HI04-MVP** | Catálogo 30+ ejercicios con fichas en español, motor determinístico de rutinas, onboarding editable, timer configurable, nutrición offline, insights cruzados | Motor offline sin IA/red, base alimentos sintética, correlations con limitaciones |

## Primer corte completo (HEALTH01-03)

- Perfil, dashboard, historia clínica, registros de peso y medicación, tendencias.
- Importación de JPEG, PNG, HEIC/HEIF y PDF desde Archivos en iOS. Los originales permanecen en el almacén cifrado. PDFKit lee texto embebido y Apple Vision procesa imágenes y páginas escaneadas. Cada resultado extraído se revisa antes de pasar al registro.
- **Rutinas multi-ejercicio** por equipamiento y lugar. Cada ejercicio con series objetivo, rango de repeticiones, RPE objetivo, descanso. Registro de sesión con **series heterogéneas** (carga, reps, RPE, descanso, duración, dolor por serie).
- **Backup cifrado portable** (AES-256-GCM + PBKDF2-SHA256 600k iteraciones) con consentimiento explícito. Incluye registros, originales, evidencia, revisiones. Restauración verificada en almacén vacío.
- **Exportación FHIR R4** (Bundle collection) con consentimiento de portapapeles. Conserva procedencia y unidades.
- HEALTH04 primer corte: registro local declarado de sueño, síntomas, composición corporal, tomas realizadas, diario alimentación/hidratación/hábitos/sustancias. HealthKit 15 tipos + notificaciones locales.
- Vista web con todos los flujos de demostración y memoria temporal. **Usá solo datos y PDF sintéticos.** La extracción OCR de archivos elegidos por el usuario requiere iOS. En la demo, **Documentos → Usar imagen sintética** permite comprobar el flujo con transcripción preparada; también hay un PDF sintético.

## HI04-MVP: Training y Nutrición offline

### Catálogo de ejercicios (30+ ejercicios)

Catálogo propio con fichas completas en español:

- **4 tipos de equipamiento**: peso corporal, bandas elásticas, mancuernas, gimnasio
- **8 grupos musculares**: pecho, espalda, hombros, brazos, core, piernas, glúteos, cuerpo completo
- **Fichas detalladas**: instrucciones paso a paso, respiración, consejos, músculos trabajados, alternativas
- **Búsqueda y filtros**: por nombre, músculo, equipamiento
- **Sin medios externos**: solo texto, limitación registrada

### Motor determinístico de rutinas

Genera plantillas según nivel, objetivo, días, equipamiento y restricciones:

- **Onboarding editable**: nivel (principiante/intermedio/avanzado), objetivo (fuerza/hipertrofia/resistencia/salud), días por semana, equipamiento, restricciones (rodillas, espalda, hombros, muñecas, sin saltos)
- **Templates**: cuerpo completo para principiante (2–3 días no consecutivos), división push/pull/legs o torso/pierna para intermedio/avanzado
- **Restricciones**: excluye ejercicios que pueden aggravar molestias informadas
- **Parámetros**: series, rango de repeticiones, RPE objetivo, descanso entre series
- **Explicación**: cada plantilla incluye justificación de selección y adaptaciones por restricciones
- **Sin IA ni red**: algoritmo determinístico documentado, no es consejo clínico

### Sesión guiada con timer

- **Ejercicio a ejercicio**: muestra instrucciones, respiración y consejos
- **Timer configurable**: pausa/reanudación, ajustes de ±15s/±30s, persistencia del estado
- **Series heterogéneas**: carga, reps, RPE, dolor por serie (reutiliza HEALTH05)
- **Guardar y salir**: progreso parcial se persiste, reanudable

### Nutrición offline

- **Base sintética local**: 25+ alimentos argentinos comunes (medialunas, empanadas, asado, mate, etc.)
- **Estimaciones con incertidumbre**: cada alimento declara margen de error
- **Diario de alimentación**: registro por comida (desayuno/almuerzo/merienda/cena), porciones editables
- **Cálculo determinístico**: suma de macros (energía, proteínas, carbos, grasas) sobre base local
- **Hidratación**: registro de agua con notas
- **No reemplaza a un nutricionista**: datos sintéticos, no clínicos

### Insights cruzados (HI00)

Correlaciones descriptivas entre dominios con limitaciones explícitas:

- **Sueño ↔ Entrenamiento**: correlación entre horas de sueño y volumen de entrenamiento (Pearson)
- **Nutrición ↔ Entrenamiento**: correlación entre calorías estimadas y volumen
- **Evidencia分级**: insuficiente (n < 7), débil (n < 14), moderada (n >= 14), fuerte (n >= 30)
- **Limitaciones declaradas**: correlación no implica causalidad, datos declarados no medidos, variables no controladas
- **No es diagnóstico**: solo descripción estadística con evidencia limitada

## Detalle del plan, las sesiones y las comidas

- En **Entreno → Plan semanal**, usá **Elegir días** para guardar tus días preferidos o volver a la distribución automática. Abrí una sesión para ver calentamiento, ejercicios, series, repeticiones, RPE (esfuerzo percibido), descansos y vuelta a la calma.
- En **Entreno → Catálogo**, combiná la búsqueda con filtros de equipamiento y músculos. Las fichas muestran una ilustración esquemática, ejecución, respiración y alternativas. La ficha y la sesión guiada muestran el historial analizado y el ajuste sugerido cuando hay datos suficientes. En **Historial** podés abrir las series efectivamente registradas.
- Si tocás **Guardar y salir** en una sesión, podés retomarla desde el mismo ejercicio con sus datos parciales. Las series confirmadas quedan asociadas a la sesión original. El plan de esa sesión conserva los ejercicios con los que fue iniciada.
- En **Nutrición → Agregar alimento**, podés ajustar los gramos antes de guardar. La ficha muestra calorías, macronutrientes y los demás nutrientes disponibles para esa porción, con la procedencia de FoodData Central. El catálogo USDA reúne 12 fichas SR Legacy y conserva el estado de preparación de cada alimento. El modo demo incluye además alimentos sintéticos identificados como tales.

## Desarrollo y QA

SDK fijado para esta entrega en Flutter estable **3.50.3** con Dart **3.14.3**. Los pasos de instalación descargan dependencias y artefactos de compilación. El uso en iOS funciona sin cuenta ni servidor.

```sh
flutter pub get
flutter analyze
flutter test
flutter build web --no-web-resources-cdn
```

En macOS con Xcode, CocoaPods disponible para el fallback de plugins y dispositivo iOS 15 o posterior:

```sh
flutter doctor -v
flutter build ios --simulator
flutter devices
flutter run -d <id-del-iphone>
flutter test integration_test -d <id-del-dispositivo>
```

Para iPhone físico, elegí un equipo de firma en `ios/Runner.xcworkspace` y un identificador disponible. Configurá un código de desbloqueo del dispositivo y, si está disponible, Face ID o Touch ID. La opción **Explorar con datos sintéticos** permite recorrer la interfaz del simulador aunque no se pueda autenticar el almacén. Usá archivos de prueba en **En mi iPhone** para probar sin red.

### Evidencia de esta entrega

| Chequeo | Resultado |
| --- | --- |
| `flutter analyze` | **Pasó sin hallazgos** |
| `flutter test` | **31 pruebas pasando**, incluyendo backup, revisión/papelera, bienestar, contratos de plataforma, FHIR y estadística |
| `flutter test --coverage` | 3.087 líneas instrumentadas; 1.873 cubiertas (60,67%). La cobertura es descriptiva y no reemplaza QA físico |
| Integration test | Pasó `integration_test/local_flow_test.dart` en el simulador iPhone 17 Pro |
| Web | Compilación release exitosa con datos sintéticos |
| macOS | `flutter build macos --release` exitoso; no habilita almacenamiento clínico privado |
| iOS | `flutter build ios --release` exitoso, Runner.app 20,7 MB. HealthKit y notificaciones tienen puente nativo; QA físico pendiente |

### Recorrido de QA en iPhone (extendido)

1. **Almacén y persistencia**: Desbloqueá, guardá alias, 2 pesos con coma decimal, medicación, evento clínico. Fondo → autenticación → reaparece. Cierre proceso → reaparece.
2. **Documentos y laboratorio**: Importá PDF texto y escaneado. Original abre, selector cancelable. Revisá/corregí candidato contra página → aparece en Laboratorio y Tendencias. Probá ambiguo, bloqueado, >12 MB, duplicados.
3. **Entrenamiento multi-ejercicio**: Creá rutina con 3 ejercicios (target sets, rep range, RPE, rest). Registrá sesión con series heterogéneas (distinta carga/reps/RPE por serie). Verificá panel progresión (volumen, carga media, RPE medio, gráfico temporal). Cambiá restricciones en Perfil → siguiente sesión pide re-aprobación.
4. **Salud y diario**: Registrá sueño, síntoma, composición, toma, comida, agua, hábito, sustancia. Verificá dashboard y tendencias.
5. **HealthKit**: Perfil → HealthKit → permití peso/sueño/pasos → sincronizá. Verificá importación como `Origin.declared` con metadata (source, deviceUuid).
6. **Notificaciones**: Medicación/rutina con recordatorio → permití permiso → verificá notificación en hora programada. Perfil → Notificaciones → cancelar todo.
7. **Backup/Export**: Exportar → consentí → copiá Bundle FHIR. Backup → contraseña 12+ chars → guardá `.liberes`. En app limpia → restaurá → verificá todo reaparece (originales, evidencia, revisiones).
8. **Seguridad**: Bloqueá dispositivo → rechazo auth. Selector apps → requiere auth. Archivos protegidos. Firma válida.

Para preparar un PDF sintético fuera de la app, imprimí localmente a PDF estas líneas y usá esa copia en Archivos.

```text
INFORME SINTÉTICO — SIN DATOS REALES
Laboratorio: Laboratorio Sintético
Fecha de muestra: 08/12/2026
Glucosa: 91 mg/dL 70 - 99
Hemoglobina: 13,2 g/dL 12,0 - 16,0
```

## Documentación

- [Plan maestro](docs/MASTER-PLAN.md), [roadmap](docs/ROADMAP.md) y [QA de captura HEALTH02](docs/HEALTH02.md)
- [Auditoría open source](docs/OPEN-SOURCE-AUDIT.md)
- [Arquitectura](docs/ARCHITECTURE.md) y [modelo de datos](docs/DATA-MODEL.md)
- [Seguridad y privacidad](docs/SECURITY-PRIVACY.md) y [seguridad clínica](docs/CLINICAL-SAFETY.md)
- [Backup y restauración](docs/BACKUP.md)

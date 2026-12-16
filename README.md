# Liberes Health

Aplicación personal de salud, historia clínica y entrenamiento. HEALTH00 define la arquitectura y el plan. HEALTH01 entrega el primer corte para QA local de iOS. HEALTH02 amplía la importación y la revisión de estudios. HEALTH03 completa backup cifrado y exportación FHIR R4. HEALTH04 primer corte: captura local y HealthKit. HEALTH05 rutinas multi-ejercicio con series heterogéneas.

## Estado actual

| Hito | Alcance | Evidencia |
| --- | --- | --- |
| **HEALTH00** | Auditoría, arquitectura, roadmap | Revisiones, licencias, decisiones fijadas |
| **HEALTH01** | Perfil, dashboard, historia, peso, medicación, laboratorio, entrenamiento, tendencias | Suites dominio/UI, QA macOS documentada |
| **HEALTH02** | Importación Archivos iOS (JPEG/PNG/HEIC/PDF), Vision OCR, revisión clínica, duplicados | Fixtures sintéticos, reapertura cifrada, parser argentino v2 |
| **HEALTH03** | Bundle FHIR R4, exportación con consentimiento, backups cifrados, restauración | Validador HL7 local, ida y vuelta, restauración en otro equipo, fallos parciales |
| **HEALTH04** | Captura local: sueño, síntomas, composición, tomas, diario (alimentos, hidratación, hábitos, sustancias); HealthKit 15 tipos + notificaciones | 21 tests pasando, adaptadores iOS nativos, consentimiento por tipo |
| **HEALTH05** | Rutinas multi-ejercicio, series heterogéneas (carga/reps/RPE/descanso por serie), progresión | Datos sintéticos con sobrecarga progresiva, panel tendencias |

## Primer corte completo (HEALTH01-03)

- Perfil, dashboard, historia clínica, registros de peso y medicación, tendencias.
- Importación de JPEG, PNG, HEIC/HEIF y PDF desde Archivos en iOS. Los originales permanecen en el almacén cifrado. PDFKit lee texto embebido y Apple Vision procesa imágenes y páginas escaneadas. Cada resultado extraído se revisa antes de pasar al registro.
- **Rutinas multi-ejercicio** por equipamiento y lugar. Cada ejercicio con series objetivo, rango de repeticiones, RPE objetivo, descanso. Registro de sesión con **series heterogéneas** (carga, reps, RPE, descanso, duración, dolor por serie).
- **Backup cifrado portable** (AES-256-GCM + PBKDF2-SHA256 600k iteraciones) con consentimiento explícito. Incluye registros, originales, evidencia, revisiones. Restauración verificada en almacén vacío.
- **Exportación FHIR R4** (Bundle collection) con consentimiento de portapapeles. Conserva procedencia y unidades.
- HEALTH04 primer corte: registro local declarado de sueño, síntomas, composición corporal, tomas realizadas, diario alimentación/hidratación/hábitos/sustancias. HealthKit 15 tipos + notificaciones locales.
- Vista web con todos los flujos de demostración y memoria temporal. **Usá solo datos y PDF sintéticos.** La extracción OCR de archivos elegidos por el usuario requiere iOS. En la demo, **Documentos → Usar imagen sintética** permite comprobar el flujo con transcripción preparada; también hay un PDF sintético.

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

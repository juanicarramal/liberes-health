# HEALTH-QA02 · Consolidación técnica

Fecha: 15/12/2026  
Estado: **PASS WITH LIMITATIONS**

## Estado reproducible

| Verificación | Resultado |
| --- | --- |
| Checkout | `main`, HEAD inicial `1666a30`, sin remoto configurado |
| Datos sensibles versionados | No se encontraron bases, claves privadas, certificados, documentos clínicos ni backups |
| `flutter analyze` | ✅ Sin hallazgos |
| `flutter test` | ✅ 31 tests pasando |
| `flutter test --coverage` | 3.087 líneas instrumentadas; 1.873 cubiertas (60,67%). La cifra es descriptiva, no criterio único de aceptación |
| Integration test | ✅ `local_flow_test.dart` en simulador iPhone 17 Pro |
| iOS Release | ✅ `build/ios/iphoneos/Runner.app`, 20,7 MB, identidad Apple Development `3THFB9QL62` |
| macOS Release | ✅ `build/macos/Build/Products/Release/liberes_health.app` |
| Web Release | ✅ `build/web` |
| iPhone físico JuanitoFlow | Release compilado e instalado previamente; lanzamiento CLI requiere Xcode y prueba manual pendiente |
| Validador FHIR HL7 offline | No instalado/disponible en este entorno; no se declara conformidad integral |

## Correcciones aplicadas

- Spearman ahora calcula Pearson sobre rangos promedio; los empates ya no usan la fórmula simplificada sin corrección.
- Una serie constante devuelve un resultado marcado `defined: false`, con motivo; no se presenta como asociación válida `r=0`.
- La regresión calcula `r` directamente y conserva su signo.
- Se agregaron oráculos de prueba para CDF/inversa t, beta incompleta y log-gamma.
- Se agregaron tests sintéticos de Pearson, Spearman con empates, constantes, regresión, Fisher, lag y oráculos numéricos.
- El Bundle FHIR agrega `fullUrl` UUID a cada Observation.
- HealthKit tiene ahora un adaptador MethodChannel iOS real, contratos de fecha/unidad y persistencia local de consentimientos.
- `appleStandTime` se expresa como minutos, no horas.
- Notificaciones semanales con varios días crean una solicitud por día; cancelar/reprogramar resuelve los identificadores hijos.
- Las notificaciones nativas muestran texto genérico en pantalla bloqueada; el contexto completo queda en el payload local.
- El build iOS se reparó para las firmas Flutter MethodChannel actuales.

## Conciliación de QA01

- **Almacén**: el proyecto usa `sqlite3` con Native Assets `sqlite3mc`, configura `PRAGMA cipher = chacha20` y valida el motor. No es SQLCipher AES; la documentación debe describir ChaCha20/SQLite3MultipleCiphers.
- **Backup**: AES-256-GCM, nonce 12 B, tag 16 B, salt 16 B, AAD fija y PBKDF2-HMAC-SHA256 con 600.000 iteraciones. La restauración es transaccional y exige almacén vacío.
- **HealthKit**: antes del QA02 el adapter Dart iOS no estaba conectado y los consentimientos eran siempre vacíos. Ahora el puente está conectado y los consentimientos viven en el perfil cifrado. La revocación de lectura de HealthKit sigue requiriendo comprobarse en Ajustes del dispositivo.
- **FHIR**: Patient + Observation + Bundle collection son un mapper mínimo local. No se declara conformidad completa R4 sin ejecutar el validador oficial offline.
- **macOS**: no hay almacén clínico nativo seguro equivalente implementado; `supportsPrivateVault` solo habilita el almacén privado en iOS. macOS/web continúan siendo demo o plataforma sin datos clínicos reales.
- **Tests**: 31 tests actuales; cubren persistencia, documentos, backup, revisión/papelera, UI, bienestar, contratos de plataforma y estadística básica. No sustituyen QA físico.

## Auditoría matemática

El motor es determinístico y local. Se documentan estas convenciones:

- Pearson y Spearman requieren datos pareados por día civil.
- Spearman usa rangos promedio para empates.
- `lag +1` significa que X del día `t` se compara con Y del día `t+1`; no implica causalidad.
- Series constantes producen asociación indefinida, no cero.
- `n < 7` no se marca como estadísticamente confiable en la UI.
- Los IC de Fisher son intervalos para el coeficiente; la regresión mantiene por separado el error de estimación. No se presenta banda de predicción como IC.
- Se informa `n`, rango temporal y datos faltantes. Correlación no significa causalidad ni diagnóstico.

Los oráculos SciPy usados para fixtures no son una dependencia de runtime. La validación de distribuciones propias tiene tolerancias explícitas en `test/statistics_test.dart`; queda pendiente ampliar casos de autocorrelación y comparaciones múltiples antes de aceptar HEALTH06 clínicamente.

## FHIR R4

Implementado y verificable localmente:

- `Patient` sintético con alias opcional.
- `Observation` para peso y biomarcadores.
- `Bundle` tipo `collection`, referencias de sujeto, `fullUrl` UUID para entradas.
- UCUM solo cuando la unidad está en la lista inequívoca local.
- Procedencia en `note` y semántica personal en `meta.tag`.

No implementados por falta de semántica suficiente: `DocumentReference`, `DiagnosticReport`, `MedicationStatement`, `MedicationAdministration`, `Provenance` formal. No se inventan equivalencias clínicas. Falta ejecutar el validador HL7 FHIR R4 en una herramienta local.

## Seguridad y privacidad

El almacén iOS usa clave de Keychain protegida por `WhenPasscodeSetThisDeviceOnly` + `userPresence`, LocalAuthentication y Data Protection `complete`. Los backups no contienen la clave del almacén. No se hallaron secretos ni PHI en Git. Las pruebas usan fixtures sintéticos.

Limitaciones: memoria de ejecución y proveedores de Archivos quedan fuera de la garantía; web/macOS no son almacenes clínicos privados; la autenticación, revocación HealthKit, selector de archivos y notificaciones requieren operador físico.

## Aceptación física pendiente

1. Abrir `ios/Runner.xcworkspace` y ejecutar en JuanitoFlow sin desinstalar.
2. Verificar Face ID/passcode, bloqueo al fondo, persistencia y privacy cover.
3. Importar fixtures sintéticos desde Archivos; probar Vision, duplicados, revisión y originales.
4. Autorizar parcialmente HealthKit, revocar desde Ajustes, sincronizar offline y comprobar deduplicación.
5. Probar notificaciones multi-día, reprogramación, cancelación, zona horaria y reinicio.
6. Crear/restaurar backup en dos almacenes sintéticos sin tocar datos personales.
7. Copiar Bundle FHIR sintético y validarlo con un validador FHIR R4 local.

## Puntos de extensión para Health Intelligence

- `Ledger`/`Store`: eventos persistidos, procedencia, revisión, papelera y consultas.
- `LabCandidate`/document adapter: evidencia por página y candidatos pendientes.
- `HealthKitPlatform` y `NotificationService`: adaptadores locales con consentimiento.
- `statistics.dart`: reglas descriptivas, alineación temporal y límites de evidencia.
- `fhir_r4.dart`: mapper de intercambio aislado.
- Catálogo de ejercicios propio y registros nutricionales: fuentes, unidades y origen preservables.

No se creó framework federado, plugin de IA ni dependencia externa. Próxima fase recomendada: cerrar QA físico y validación HL7 local; no iniciar HEALTH07 ni nuevas capacidades de Intelligence todavía.

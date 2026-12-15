# Liberes Health

Aplicación personal de salud, historia clínica y entrenamiento. HEALTH00 define la arquitectura y el plan. HEALTH01 entrega el primer corte para QA local de iOS. HEALTH02 amplía la importación y la revisión de estudios.

## Primer corte

- Perfil, dashboard, historia clínica, registros de peso y medicación, y tendencias.
- Importación de JPEG, PNG, HEIC/HEIF y PDF desde Archivos en iOS. Los originales permanecen en el almacén cifrado. PDFKit lee texto embebido y Apple Vision procesa imágenes y páginas escaneadas. Cada resultado extraído se revisa antes de pasar al registro.
- Rutinas de un ejercicio por equipamiento y lugar. Cada ejercicio requiere aprobación. El registro de sesión admite series uniformes, repeticiones, carga, RPE, descanso, duración y dolor informado.
- HEALTH04 primer corte: registro local declarado de sueño, síntomas, composición corporal y tomas ya realizadas. No conecta todavía con HealthKit ni programa recordatorios.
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
| `flutter analyze` | Pasó sin hallazgos |
| `flutter test` | 18 pruebas pasaron en la validación previa a HEALTH04. Incluye parser argentino, canal simulado, preservación del PNG sintético y del PDF original, deduplicación, compatibilidad con documentos previos, atomicidad y revisión humana tras reabrir el almacén cifrado |
| Web | Compilación de release y recorrido en Chromium a 1440 px. Se abrió el PNG original, se confirmó un resultado que estaba pendiente y se verificó el alta en Laboratorio. Los recursos se sirvieron desde el mismo origen |
| iOS | El host de esta entrega es Linux sin Xcode. `flutter build ios` no está disponible en este host. Compilación, firma, Keychain, Archivos y Vision quedan para QA en macOS y dispositivo |

Validación actual de HEALTH04: `flutter analyze` sin hallazgos y `flutter test --no-pub` con **19 pruebas aprobadas**. La ejecución requirió permitir al SDK escribir su configuración temporal fuera del workspace. El acceso a iOS continúa pendiente de macOS/Xcode.

### Recorrido de QA en iPhone

1. Desbloqueá el almacén, guardá un alias, dos pesos con coma decimal, una medicación de prueba y un evento clínico. Llevá la app al fondo, volvé a autenticarte y verificá que todo reaparece, también después de cerrar el proceso.
2. Importá un PDF generado con texto y otro escaneado. Confirmá que el original abre y que el selector se puede cancelar. Revisá y corregí un candidato contra su página, y verificá que recién entonces aparece en Laboratorio y Tendencias. Probá un informe ambiguo, un archivo bloqueado y otro de más de 12 MB.
3. Creá una rutina, aprobá el ejercicio y registrá una sesión. Cambiá las restricciones en Perfil y verificá que la sesión siguiente vuelve a pedir aprobación.
4. Bloqueá el dispositivo y probá el rechazo de autenticación. Revisá la vista del selector de apps, la protección de archivos y la persistencia en un dispositivo con firma válida.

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

# Continuación local en macOS

Destino pedido: `~/dev/projects/liberes-health`. El entorno Cloud no tiene acceso al sistema de archivos del Mac. El paquete de traslado contiene el código versionado y `.git` con todos los commits; excluye builds, cachés, bases y dependencias descargadas. No requiere GitHub.

Descargar `liberes-health-local.tar.gz` desde la conversación. Estos comandos asumen que se guardó en Descargas y evitan extraer sobre un proyecto existente:

```sh
mkdir -p ~/dev/projects
if [ -e ~/dev/projects/liberes-health ]; then
  echo 'El destino ya existe. Revisarlo antes de combinar proyectos.'
else
  tar -xzf ~/Downloads/liberes-health-local.tar.gz -C ~/dev/projects
fi
```

Abrir `~/dev/projects/liberes-health` como proyecto local en Codex. Verificar `git status` y `git log -5 --oneline`. El repositorio no tiene remoto configurado. El SDK Flutter no se incluye: instalar Flutter estable 3.50.3 / Dart 3.14.3 y Xcode según README.

```sh
cd ~/dev/projects/liberes-health
flutter pub get
flutter analyze
flutter test
flutter build ios --simulator
```

## Estado actual QA02 (15/12/2026)

- **flutter analyze**: Sin hallazgos
- **flutter test**: 31 pruebas pasando
- **flutter test --coverage**: 60,67% de líneas instrumentadas (descriptivo)
- **Integration test**: pasó en simulador iPhone 17 Pro
- **Adaptadores iOS**: HealthKit MethodChannel, Notificaciones, Keychain, Archivos y Vision compilados; prueba física pendiente
- **Compilación iOS**: `flutter build ios --release` exitoso (20,7 MB)
- **Compilación macOS/Web**: release exitosa

## Hitos completados

| Hito | Estado | Evidencia |
| --- | --- | --- |
| HEALTH00 | ✅ Completo | Auditoría, arquitectura, roadmap |
| HEALTH01 | ✅ Completo | Perfil, dashboard, historia, peso, meds, lab, entrenamiento, tendencias |
| HEALTH02 | ✅ Completo | Importación Archivos, Vision OCR, revisión, duplicados, parser AR v2 |
| HEALTH03 | ✅ Completo | **Backup cifrado portable, FHIR R4 export, restauración verificada** |
| HEALTH04 | ✅ Primer corte | Captura local (sueño, síntomas, composición, tomas, diario), **HealthKit 15 tipos + notificaciones** |
| HEALTH05 | ✅ Multi-ejercicio | Rutinas multi-ejercicio, series heterogéneas, panel progresión |

## Pendientes para QA nativo

1. **Compilar** `flutter build ios --simulator` y ejecutar `flutter test integration_test -d <simulador>`.
2. **En iPhone con datos sintéticos**: recorrido completo README (autenticación, reapertura, bloqueo fondo, privacidad, archivos).
3. **HealthKit + Archivos + Vision**: importar fixtures desde Archivos, comprobar Vision, orientación, cancelación, duplicados, página evidencia, revisión antes de tendencias.
4. **Notificaciones**: permiso, programación, recepción, cancelación, zonas horarias.
5. **Backup/Restauración**: crear `.liberes`, restaurar en app limpia, verificar originales/evidencia/revisiones.
6. **Firma y persistencia**: dispositivo con firma válida, Keychain, protección archivos.

## Punto de continuación

HEALTH04 completo (captura local + HealthKit + notificaciones). HEALTH05 completo (multi-ejercicio + series heterogéneas + progresión). HEALTH03 completo (backup + FHIR + restauración).

**Siguiente prioridad según ROADMAP.md**: cerrar QA físico, validar FHIR R4 con herramienta local y ampliar estadística; no iniciar HEALTH07 ni nuevas capacidades de Intelligence sin autorización.

Para QA visual, abrir la demo en el panel integrado y recorrer altas, cancelaciones, errores, historia y tendencias con datos sintéticos. Registrar evidencia por plataforma; las pruebas web no validan Keychain, Vision ni HealthKit.

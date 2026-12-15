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

## Punto de continuación

HEALTH04 tiene formularios de sueño, síntomas, composición y tomas realizadas, actividad e historial y tendencias. La demo web conserva datos solo en memoria; el almacén clínico cifrado es el camino nativo iOS. HEALTH04 aún requiere permisos y adaptador HealthKit, recordatorios y QA de iPhone. HEALTH03 conserva pendiente backup cifrado y restauración; completar antes de dar por aceptado el hito. HEALTH05–07 continúan según ROADMAP.md, sin omitir nutrición, hidratación, hábitos, rutinas con series individuales, correlaciones, IA opcional y soporte por plataforma.

Para QA visual, abrir la demo en el panel integrado de la conversación y recorrer altas, cancelaciones, errores, historia y tendencias con datos sintéticos. Registrar evidencia por plataforma; las pruebas web no validan Keychain, Vision ni HealthKit. La versión de Cloud puede usarse como referencia mientras la sesión local valida iOS.

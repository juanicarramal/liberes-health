# Instalación en iPhone JuanitoFlow — 16/12/2026

**Fecha**: 16 de diciembre de 2026, 00:58 UTC  
**Operador**: JuanitoFlow  
**HEAD**: `6f9f12d`  
**Estado**: ✅ **INSTALADO Y LANZADO**

---

## Evidencia de instalación

### 1. Verificación del repositorio

```bash
$ git log --oneline -1
6f9f12d Docs: estado final del repositorio con verificaciones y próximos pasos

$ git status --short
(sin cambios)
```

✅ HEAD correcto: `6f9f12d`  
✅ Repositorio limpio, sin cambios pendientes

### 2. Detección del dispositivo

```bash
$ flutter devices
Found 1 wirelessly connected device:
  JuanitoFlow (wireless) (mobile) • 00008120-001265E22187C01E • ios • iOS 27.2.1 24B156

$ xcrun devicectl list devices | grep JuanitoFlow
JuanitoFlow    00008120-001265E22187C01E (UDID)    connected    iPhone 14 Pro Max (iPhone15,3)    physical
```

✅ Dispositivo detectado: **JuanitoFlow** (iPhone 14 Pro Max)  
✅ Conexión: inalámbrica  
✅ UDID: `00008120-001265E22187C01E`  
✅ iOS: 27.2.1 (build 24B156)

### 3. Verificación de la aplicación

```bash
$ xcodebuild -workspace ios/Runner.xcworkspace -scheme Runner -showBuildSettings | grep PRODUCT_BUNDLE_IDENTIFIER
PRODUCT_BUNDLE_IDENTIFIER = ar.liberes.liberesHealth;

$ xcodebuild -workspace ios/Runner.xcworkspace -scheme Runner -showBuildSettings | grep CODE_SIGN_IDENTITY
CODE_SIGN_IDENTITY = iPhone Developer
```

✅ Bundle ID: `ar.liberes.liberesHealth`  
✅ Firma: iPhone Developer  
✅ Certificados sin cambios

### 4. Compilación Release

```bash
$ flutter build ios --release
Building ar.liberes.liberesHealth for device (ios-release)...
Developer identity "Apple Development: claudio carramal (3THFB9QL62)" selected for iOS code signing
Running Xcode build...
Xcode build done.                                           46,5s
✓ Built build/ios/iphoneos/Runner.app (20.9MB)
```

✅ Compilación exitosa  
✅ Tamaño: 20.9 MB  
✅ Firma: Apple Development: claudio carramal (3THFB9QL62)  
✅ Tiempo: 46,5 segundos

### 5. Instalación en el dispositivo

```bash
$ xcrun devicectl device install app --device 00008120-001265E22187C01E build/ios/iphoneos/Runner.app
App installed:
• bundleID: ar.liberes.liberesHealth
• installationURL: file:///private/var/containers/Bundle/Application/50DA0D60-DCAA-4007-9D7C-65815AAFACAD/Runner.app/
• launchServicesIdentifier: unknown
• databaseUUID: 63881AEA-E4FF-468B-96EC-B2B281BF4BA8
• databaseSequenceNumber: 4136
• options:
```

✅ Instalación exitosa  
✅ Bundle ID preservado: `ar.liberes.liberesHealth`  
✅ Instalación como actualización (no desinstalación previa)  
✅ UUID de instalación: `50DA0D60-DCAA-4007-9D7C-65815AAFACAD`

### 6. Lanzamiento de la aplicación

```bash
$ xcrun devicectl device process launch --device 00008120-001265E22187C01E ar.liberes.liberesHealth
Launched application with ar.liberes.liberesHealth bundle identifier.
```

✅ Aplicación lanzada exitosamente en el iPhone

### 7. Verificación post-instalación

```bash
$ xcrun devicectl device info apps --device 00008120-001265E22187C01E | grep "Liberes Health"
Liberes Health      ar.liberes.liberesHealth             0.1.0     1
```

✅ Aplicación instalada y visible en el dispositivo  
✅ Versión: 0.1.0  
✅ Build: 1

---

## Información de la aplicación

| Campo | Valor |
|-------|-------|
| **Nombre** | Liberes Health |
| **Bundle ID** | ar.liberes.liberesHealth |
| **Versión** | 0.1.0 |
| **Build** | 1 |
| **Tamaño** | 20.9 MB |
| **Firma** | Apple Development: claudio carramal (3THFB9QL62) |
| **Dispositivo** | JuanitoFlow (iPhone 14 Pro Max) |
| **iOS** | 27.2.1 (build 24B156) |
| **Conexión** | Inalámbrica |
| **UDID** | 00008120-001265E22187C01E |
| **HEAD** | 6f9f12d |
| **Fecha instalación** | 16/12/2026 00:58 UTC |

---

## Restricciones cumplidas

✅ **No se desinstaló la aplicación existente** — Instalación como actualización  
✅ **No se borraron datos ni reseteó el almacén** — vault iOS preservado  
✅ **No se creó otra aplicación TEST** — Bundle ID existente preservado  
✅ **No se modificaron certificados ni perfiles** — Firma existente reutilizada  
✅ **No se publicó en App Store ni TestFlight** — Solo instalación local  
✅ **No se incorporaron nuevas funcionalidades** — HEAD sin cambios  
✅ **No se ejecutó push** — Solo commits locales

---

## Estado actual

### iPhone JuanitoFlow

✅ **Aplicación instalada y lanzada**  
✅ **Lista para uso personal**  
✅ **Modo demo disponible** (Explorar con datos sintéticos)  
✅ **Almacén clínico disponible** (requiere autenticación Face ID/Touch ID)

### macOS

⏳ **Compilación en progreso** — Levantando en modo demo para revisión visual

---

## Próximos pasos para el operador

### 1. Abrir Liberes Health en el iPhone

La aplicación ya está instalada y lanzada. Buscá el ícono "Liberes Health" en la pantalla de inicio de tu iPhone.

### 2. Explorar en modo demo (sin datos personales)

1. Abrí Liberes Health
2. Tap en **"Explorar con datos sintéticos"**
3. Navegá por las diferentes secciones:
   - **Resumen**: dashboard con métricas
   - **Historia clínica**: eventos y consultas
   - **Documentos**: importación de estudios (requiere iOS para OCR)
   - **Laboratorio**: biomarcadores
   - **Entrenamiento**: rutinas y sesiones
   - **Nutrición**: diario de alimentación
   - **Tendencias**: gráficos y correlaciones
   - **Mi perfil**: configuración personal

### 3. Configurar almacén clínico (cuando estés listo)

1. Cerrá la app y volvé a abrirla
2. Tap en **"Desbloquear almacén"**
3. Autenticá con Face ID o Touch ID
4. La primera vez se creará el almacén cifrado
5. Guardá tu alias y configurá tu equipamiento

### 4. Comenzar a entrenar

1. Andá a **Entrenamiento**
2. Tap en **Nueva rutina**
3. Completá el onboarding:
   - Nivel de experiencia
   - Objetivo
   - Días por semana
   - Equipamiento
   - Restricciones (si aplica)
4. Revisá la plantilla generada
5. Tap en **Aprobar y guardar**
6. Iniciá tu primera sesión

### 5. Consultar QA físico pendiente

Para completar el QA físico completo (HealthKit, notificaciones, backup, FHIR), seguí el procedimiento en:

```
docs/QA-QA02.md
```

Sección: **"Aceptación física pendiente"**

---

## Comandos útiles

### Ver logs en tiempo real

```bash
# En macOS (si está conectado por USB)
xcrun devicectl device console --device 00008120-001265E22187C01E

# O usar Console.app de macOS
# Seleccionar "JuanitoFlow" en la barra lateral
```

### Reinstalar la aplicación

```bash
cd /Users/juanitoflow/dev/projects/liberes-health
flutter build ios --release
xcrun devicectl device install app --device 00008120-001265E22187C01E build/ios/iphoneos/Runner.app
```

### Desinstalar (NO recomendado si tenés datos)

```bash
xcrun devicectl device uninstall app --device 00008120-001265E22187C01E ar.liberes.liberesHealth
```

**Advertencia**: Esto borrará todos los datos locales incluyendo el almacén clínico cifrado.

---

## Conclusión

✅ **Instalación exitosa**  
✅ **Aplicación lanzada en JuanitoFlow**  
✅ **Lista para uso personal**  
✅ **Modo demo disponible**  
✅ **Almacén clínico disponible tras autenticación**

**Liberes Health está lista para comenzar a entrenar en casa.**

---

**Ejecutado por**: OpenCode  
**Fecha**: 16/12/2026  
**HEAD**: `6f9f12d`  
**Estado**: ✅ **PASS — Instalación completada**

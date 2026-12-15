# Arquitectura

## Estructura

```mermaid
flowchart LR
    UI["Flutter / features"] --> S["Riverpod y Ledger"]
    S --> R["Puerto Store"]
    R --> N["SQLite3MultipleCiphers"]
    R --> W["Memoria de demostración"]
    UI --> P["Adaptador Dart de plataforma"]
    P --> IOS["iOS · Keychain, PDFKit, ImageIO, Vision y Archivos"]
    S --> F["Mapeo local FHIR R4"]
```

- `lib/features` divide el código por dashboard, registros, laboratorio, perfil, entrenamiento y tendencias.
- `lib/core` contiene el contrato de persistencia, tipos y procedencia, formularios compartidos, selección de implementaciones y estilo. Riverpod inyecta el almacén en la sesión autenticada. El prototipo usa un `ChangeNotifier` para invalidar vistas después del commit y limita el acoplamiento de Riverpod a la capa de composición.
- Se eligió el paquete SQLite3 con una variante cifrada seleccionada por Native Assets. El esquema de dos tablas puede revisarse sin generación de código. Drift es una opción cuando crezcan el modelo relacional, el volumen de consultas y las migraciones.
- La clave se genera en iOS y se obtiene de Keychain al autenticar mediante LocalAuthentication. El puente de plataforma mantiene la captura, el OCR y la visualización de documentos en iOS. Flutter recibe bytes y texto para persistencia y revisión.
- El importador toma texto embebido de los PDF y usa OCR local para imágenes y páginas sin texto. ImageIO aplica la orientación a la representación para Vision y el visor. El almacén conserva el original, el texto y el método por página, y un snapshot de los candidatos producido por la versión del parser.
- El mapper FHIR R4 produce JSON local de `Observation` para peso y biomarcadores. El esquema interno conserva semántica de registro personal y evidencia completa. La composición de bundles, la validación de perfiles y la transferencia quedan para HEALTH03.
- La demo web inicia en memoria con datos sintéticos. Android y macOS tienen runners y muestran la entrada de demostración. Para datos clínicos en esas plataformas se requieren adaptadores equivalentes de clave, autenticación, archivos y OCR. La web clínica requiere validar almacenamiento persistente, protección de clave y comportamiento de borrado por navegador.
- La UI usa controles de Flutter, locale `es_AR`, un formato de entrada para fecha y soporte de coma decimal. Los textos propios se organizan por feature. Se extraerán a ARB cuando se incorpore el siguiente idioma.

## Ampliaciones de plataforma

- **HealthKit.** Puerto de lectura por tipo y ventana temporal. Selección explícita y consulta de peso en primera integración. Cada muestra conserva UUID, tipo, unidad, fuente y fecha. Denegación y ausencia se representan sin deducir si existe un valor. Health Connect se adapta en Android.
- **Notificaciones.** Puerto de programación/revocación sobre UserNotifications. Contenido genérico, consentimiento, zonas horarias y horarios cancelables. El registro de medicación sigue siendo manual.
- **IA opcional.** Puerto de inferencia que recibe datos mínimos, preserva evidencia y devuelve candidatos. Selección de modelo y modo local, versionado de salidas y evaluación por tarea. Las reglas de seguridad clínica se aplican antes de mostrar cualquier inferencia.
- **Copias y exportación.** Dos flujos con selección y confirmación visible. Un backup cifrado y autenticado es distinto de un archivo FHIR interoperable. Se prueba restauración antes de habilitar backups.

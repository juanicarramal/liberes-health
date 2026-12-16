# Validación local en macOS · 15/12/2026

Se retomó el checkout local en el commit `1666a30`, sin cambios previos. Las pruebas usaron únicamente fixtures sintéticos; no se abrió el almacén personal ni se transfirieron documentos.

## Entorno observado

| Componente | Versión |
| --- | --- |
| Host | macOS 27.2.1, arm64 |
| Flutter | stable 3.50.0, revisión `ab2912035e` |
| Dart | 3.14.0 |
| Xcode | 27.3, build `27C47` |
| CocoaPods | 1.17.0 |

El SDK local difiere de Flutter 3.50.3 / Dart 3.14.3 usados en la entrega anterior. No se actualizó el SDK. `flutter doctor -v` reconoce Xcode; informa licencias de Android pendientes, fuera del alcance de este corte.

## Resultados

| Verificación | Evidencia |
| --- | --- |
| `flutter analyze` | Sin hallazgos |
| `flutter test` | 19 pruebas en la base inicial; 23 pruebas aprobadas después de agregar backup e historial recuperable |
| Persistencia cifrada en el host | La suite aprobó reapertura, rechazo de clave incorrecta, preservación de originales y atomicidad; también la reapertura del perfil y peso ingresados por UI |
| Canal de documentos | Contrato Dart aprobado con respuestas simuladas; no ejecuta Archivos ni Vision |
| `flutter build ios --simulator` | Primera compilación aprobada, 222,6 s, antes de integrar los nuevos adaptadores HealthKit y notificaciones. Se volvió a solicitar compilación del conjunto ampliado |
| Pruebas de integración en iOS | Intentadas sin resultado confirmado; la instalación por `simctl` falló con Mach -308, servicio del simulador terminado |
| QA visible en navegador integrado | Resumen y Exportar datos abiertos con datos sintéticos. Se comprobó consentimiento inicial desactivado y rechazo de contraseñas distintas. La generación/descarga no quedó confirmada: expiró la sesión de control visual |

Flutter necesitó acceso fuera del sandbox para escribir su caché; el análisis y las pruebas se ejecutaron con ese acceso. La primera compilación acredita el corte previo a los adaptadores nuevos; ninguna prueba del host o navegador acredita Keychain, permisos, Vision ni ejecución en iPhone.

## Pendientes para cerrar QA nativo

1. Compilar con `flutter build ios --simulator` y ejecutar `flutter test integration_test -d <id-del-simulador>`. La prueba actual usa una base temporal con clave sintética y no valida Keychain.
2. En iPhone con datos sintéticos, completar el recorrido del README: autenticación aceptada y rechazada, reapertura, bloqueo al pasar a segundo plano, cubierta de privacidad y protección de archivos.
3. Importar los fixtures desde Archivos y comprobar Vision, orientación, cancelación, duplicados, página de evidencia y revisión antes de tendencias, también sin red.
4. Conservar HEALTH03 abierto hasta validar HL7 y restauración en otro equipo físico. El backup ya tiene pruebas de ida y vuelta en otra base cifrada local; ver [formato y límites](BACKUP.md). Los adaptadores nuevos de HEALTH04 requieren compilación y QA propios antes de aceptarse.

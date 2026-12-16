# Copia cifrada portable

En **Exportar datos → Copia cifrada y restauración** se puede guardar una copia `.liberes` y verificar otra antes de restaurarla. Funciona sin cuenta. El destino se elige en el selector de archivos después de consentir; un proveedor de archivos puede sincronizar el archivo cifrado.

La copia contiene todos los registros, originales, páginas con texto y método de extracción, candidatos y decisiones de revisión. No incluye la clave del almacén ni una credencial de desbloqueo del dispositivo. La restauración conserva los resultados pendientes sin incorporarlos a tendencias.

## Formato 1

- Sobre JSON con identificador de formato fijo, sal de 16 bytes, nonce de 12 bytes, ciphertext y tag de 16 bytes, codificados en Base64.
- AES-256-GCM con el identificador completo de formato como datos autenticados adicionales.
- Clave derivada con PBKDF2-HMAC-SHA256, 600.000 iteraciones y sal aleatoria independiente por copia. La contraseña requiere al menos 12 caracteres; conviene una frase larga y exclusiva. No se guarda ni permite recuperación.
- Límite del contenido serializado: 32 MiB; del archivo de entrada: 64 MiB. Límites adicionales de 50.000 registros, 1.000 originales y los límites habituales de cada documento.
- Procesamiento criptográfico en un isolate en plataformas nativas. En web se usa la implementación disponible del paquete; la demo sigue siendo temporal.

La dependencia fijada es `cryptography 2.9.0`, bajo [Apache-2.0](https://pub.dev/packages/cryptography/versions/2.9.0/license). Se revisaron la [API de cifrado y derivación](https://pub.dev/packages/cryptography/versions/2.9.0) y la licencia antes de incorporarla. No se incorporaron datos ni imágenes externos.

## Restauración y límites

Primero se autentica el contenido y se comprueban versión, identificadores, originales, huellas, páginas y vínculos de revisión. Luego se muestra la cantidad de registros y originales. La persona confirma la restauración por separado; solo se habilita con el almacén vacío. No se borra ni reemplaza el almacén actual para habilitarla. El alta de registros y originales usa una sola transacción del almacén.

Un error de contraseña o autenticidad no escribe nada. Un error de escritura mantiene el cierre seguro y no cambia a memoria. Las copias no garantizan borrado de contraseñas o contenido de todas las representaciones temporales de memoria; se evita registrar o escribir el contenido en claro a archivos temporales desde este flujo.

## Evidencia y aceptación pendiente

`test/backup_test.dart` comprueba una copia con perfil sintético y PDF, una revisión confirmada y otra pendiente; restaura en otra base con una clave de dispositivo distinta, cierra y reabre, y compara originales y decisiones. Rechaza contraseña incorrecta, ciphertext alterado, versiones incompatibles, IDs duplicados, originales ausentes y vínculos rotos.

La prueba en otra base local no sustituye la restauración en otro equipo físico. Quedan por comprobar el selector de guardado y lectura en iOS, cancelación, comportamiento al pasar a segundo plano y restauración en otro dispositivo. HEALTH03 no se considera aceptado hasta completar esa evidencia y la validación HL7 del flujo FHIR.

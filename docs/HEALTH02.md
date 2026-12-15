# HEALTH02 · Captura de estudios

## Importación y revisión

En **Documentos → Importar estudio**, Archivos de iOS permite elegir un PDF, JPEG, PNG o una imagen HEIC/HEIF. La app guarda los bytes originales y el texto extraído en el almacén cifrado. Una imagen ocupa la página 1. El visor nativo permite ampliar la imagen y abre el PDF en la página elegida desde la revisión. En **Texto por página** se puede consultar la transcripción guardada de cada página.

El parser v2 reconoce etiquetas argentinas de glucemia, hemograma, perfil lipídico, función renal y hepática, electrolitos y tiroides. Agrupa por línea visual los fragmentos producidos por Vision y admite columnas, etiquetas de resultado o referencia, y hasta tres líneas contiguas para nombre, valor y unidad. Conservar las grafías y la unidad impresas ayuda a revisar casos como `8.450 /mm³`. Si un punto aislado podría indicar miles o decimales, el formulario deja el resultado numérico vacío. Los valores faltantes, los comparadores y las unidades desconocidas quedan en el texto de origen para revisión manual. Entre fechas etiquetadas se prioriza una fecha de muestra o extracción inequívoca. Si dos fechas de muestra difieren, la fecha se deja vacía.

La pantalla de revisión muestra página, método y texto de evidencia y permite corregir los datos antes de confirmar. La corrección conserva el texto reconocido, los campos originales y el rango de líneas en el registro. Un archivo idéntico reabre el registro existente aunque se lo seleccione con otro nombre. Las extracciones anteriores conservan su propia versión, evidencia y estado de revisión.

La selección tiene un límite de 12 MB por archivo. Los PDF admiten hasta 40 páginas. ImageIO aplica la orientación de la imagen, comprueba sus dimensiones y genera una versión de hasta 3.000 px para Vision. El visor abre una representación ampliable derivada del original en memoria. El procesamiento se hace en el dispositivo y nunca modifica el archivo fuente.

## QA con datos sintéticos

- En la demo, **Usar imagen sintética** combina el PNG incluido con una transcripción sintética fija. Sirve para comprobar la visualización, la revisión y el manejo de decimales. El OCR nativo se comprueba importando el archivo con Archivos. [PNG sintético](../assets/synthetic/laboratorio.png)
- En un iPhone con código, copiá el PNG sintético a **En mi iPhone**. Importalo en modo avión, abrí la imagen con zoom, revisá un resultado y comprobá que aparece en Laboratorio recién al confirmarlo. Cerrá y volvé a abrir la app para comprobar el original y la evidencia. Repetí la importación con el mismo archivo renombrado y verificá que conserva las revisiones existentes.
- Repetí con JPEG rotado según EXIF y con HEIC exportado de una captura sintética. Probá un PDF escaneado de dos páginas, un PDF bloqueado, un archivo dañado y la cancelación del selector. Comprobá que se puede comparar cada candidato con la página correcta y que volver del selector de apps requiere autenticación.
- Pasaron `flutter analyze`, las 16 pruebas de `flutter test` y el recorrido de imagen sintética en Chromium. La suite de Linux cubre el contrato del canal de plataforma con respuestas simuladas, el parser, el visor y el flujo Flutter, y la reapertura de la base SQLite cifrada. Para ejecutar Vision, validar las orientaciones HEIC/JPEG y ejercer Archivos con proveedores de iOS hacen falta macOS/Xcode y un dispositivo iOS.

La edición histórica posterior a la confirmación, la eliminación administrada, la recuperación del almacén y los formatos de documentos adicionales siguen en el roadmap.

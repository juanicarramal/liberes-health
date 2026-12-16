# Seguridad y privacidad

| Riesgo | Control actual |
| --- | --- |
| Extracción del archivo local | `sqlite3` con Native Assets `sqlite3mc`, configurado explícitamente con ChaCha20. Apertura segura ante fallos del motor y verificación del esquema después de aplicar la clave |
| Acceso al dispositivo sin autorización | LocalAuthentication exige autenticación del dueño. Keychain usa `WhenPasscodeSetThisDeviceOnly` y `userPresence`. Se requiere un código configurado |
| Originales y temporales | Originales PDF o imagen y páginas en la misma base cifrada, sin copia de importación de la app en texto claro. Directorio en Application Support con Data Protection `complete`, excluido de backup. SQLite usa rollback journal y temporales en memoria |
| Exposición al cambiar de app | Cubierta nativa al perder actividad, cierre de presentaciones nativas y bloqueo del almacén al pasar a segundo plano. La clave pasa por memoria para abrir SQLite |
| Acceso remoto o telemetría | Sin servicio de sincronización, telemetría, SDK de analítica ni proveedor obligatorio. La demo web es una sesión de memoria temporal; macOS/web no habilitan almacén clínico privado |
| Documentos hostiles o grandes | Selección explícita, validación de PDF o imagen, límite de 12 MB por archivo, 40 páginas por PDF y límites de resolución de imagen en iOS. Resolución de OCR acotada, trabajo en cola y errores sin contenido clínico |
| Clave ausente con datos existentes | La apertura falla. La app conserva el archivo y evita crear otra clave contra el mismo almacén |

El autenticador puede aceptar el código del dispositivo según la política de iOS. La autenticación se valida por sesión. La app usa el PDF abierto por el gestor Archivos. Un proveedor de Archivos puede descargar una copia a petición de la persona, con las garantías de ese proveedor. El PDF se visualiza desde memoria.

El alcance del cifrado se probó en Linux con reapertura de archivo y clave correcta, rechazo con clave incorrecta, cabecera no SQLite, ausencia de marcadores sintéticos en la lectura cruda y recuperación del BLOB. Son pruebas del motor empaquetado en Linux. El acceso físico a Keychain, el cifrado enlazado en iOS, los atributos de archivo y la cubierta del selector de apps se validarán en dispositivo iOS con datos sintéticos. Un dispositivo comprometido, memoria en ejecución, capturas activas y copias existentes fuera de la app quedan fuera de las garantías actuales.

Precondiciones antes de usar información real fuera de QA: comprobar borrado y recuperación, importar documentos de prueba de múltiples proveedores, revisar el manifiesto de privacidad de distribución y verificar que la app sigue operativa sin red. Quitar el código o perder el dispositivo puede volver inaccesibles los datos. El backup portable cifrado existe, pero no ofrece recuperación de contraseña ni backup automático.

Toda transferencia futura debe identificar destino, campos y motivo, obtener consentimiento explícito y permitir cancelar. Cualquier integración con terceros debe considerar la Ley argentina 25.326 y las obligaciones aplicables al contexto de distribución. Las pruebas y registros usan fixtures sintéticos y errores genéricos.

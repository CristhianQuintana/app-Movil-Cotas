# Permisos y privacidad

**Objetivo:** inventariar permisos y datos a partir de manifiestos y código.  
**Fecha:** 23 de noviembre de 2026.

## Android (`android/app/src/main/AndroidManifest.xml`)

| Permiso | Para qué | Cuándo se usa |
| --- | --- | --- |
| `INTERNET` | API, Xtream, imágenes, Google | Desde el primer uso de red |
| `ACCESS_NETWORK_STATE` | Saber si hay red | Descargas y comprobaciones |
| `FOREGROUND_SERVICE` y `FOREGROUND_SERVICE_DATA_SYNC` | Descarga visible | Al descargar una película |
| `WAKE_LOCK` | No dormir el aparato durante la descarga | Durante la transferencia |
| `POST_NOTIFICATIONS` | Avisos de descarga y recordatorios | Android 13+: el sistema pide el permiso al programar notificaciones |
| `RECEIVE_BOOT_COMPLETED` | Retomar descarga o reprogramar avisos | Tras reiniciar |
| `VIBRATE` | Aviso | Con la notificación |
| `SCHEDULE_EXACT_ALARM`, `USE_EXACT_ALARM`, `USE_FULL_SCREEN_INTENT` | Recordatorios a una hora | Al crear un recordatorio de guía |

No está `CAMERA` en este manifiesto.

## iOS (`ios/Runner/Info.plist`)

| Clave | Texto | Observación |
| --- | --- | --- |
| `NSCameraUsageDescription` | Cámara para escanear el QR del televisor | La UI de escaneo no está. El texto quedaría obsoleto si se publica iOS así |
| `NSAllowsLocalNetworking` | Red local | Permite hablar con hosts de la red local |

No hay claves de fotos, micrófono ni ubicación en el plist leído.

## Datos

| Dato | Dónde se guarda | Para qué | ¿Sale del teléfono? |
| --- | --- | --- | --- |
| Correo, nombre, foto de perfil | Memoria de sesión; la foto es una URL | Mostrar la cuenta | El perfil lo envía el backend en `/me`. La app no sube la foto por su cuenta |
| Contraseña de cuenta | No se guarda | Login o enlace Google | Solo en el cuerpo HTTPS de esa llamada |
| Tokens de cuenta | Almacén seguro | Llamadas a la API | El access va en `Authorization` |
| Usuario, contraseña y URL Xtream | Almacén seguro, por cuenta | Volver a conectar y armar el stream | Solo hacia el panel que escribió la persona |
| Tokens de línea | Dentro del enlace seguro | Catálogo LOGIN | Hacia la API en el origen de línea |
| ID token de Google | Solo memoria, hasta canjearlo | `POST /auth/google` | Una vez, hacia la API |
| Identificador de dispositivo | Generado y guardado para el login | El backend registra el aparato | En el cuerpo de login |
| Descargas | Archivos de la app e índice sin URL | Ver sin red | No se reenvían |
| Recordatorios y bandeja | Preferencias locales y, los recordatorios, la API | Avisar un programa | El recordatorio se crea en la API de cuenta |
| Progreso de reproducción | API de cuenta | Continuar viendo | Sí, en LOGIN |

No hay analítica de terceros en `pubspec.yaml`.

## Qué no se registró

Política de privacidad publicada, plazo de retención y base legal: `Pendiente de confirmación`. No están en el código.

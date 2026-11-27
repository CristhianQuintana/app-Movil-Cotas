# Servicios del dispositivo

**Objetivo:** listar APIs nativas que el manifiesto y el código usan.  
**Fecha:** 23 de noviembre de 2026.

| Servicio | Quién lo usa | Permiso o pieza |
| --- | --- | --- |
| Red | `http`, `DnsNetworkProbe` | `INTERNET`, `ACCESS_NETWORK_STATE` |
| Almacén seguro | `flutter_secure_storage` | Almacén del sistema (Keystore / Keychain). No pide un permiso en el manifiesto |
| Archivos de la app | `path_provider`, descargas | Directorio de documentos de la app. No pide almacenamiento amplio |
| Descarga en primer plano | `CotasDownloadService` (Kotlin, `HttpURLConnection`) | `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_DATA_SYNC`, `WAKE_LOCK` |
| Reanudar descarga al arrancar | `CotasDownloadBootReceiver` | `RECEIVE_BOOT_COMPLETED` |
| Notificaciones locales | `flutter_local_notifications` | `POST_NOTIFICATIONS`, `VIBRATE`, receptores del plugin |
| Alarmas de recordatorio | Plugin de notificaciones | `SCHEDULE_EXACT_ALARM`, `USE_EXACT_ALARM`, `USE_FULL_SCREEN_INTENT` |
| Identidad del aparato | `device_info_plus` | Sin permiso peligroso adicional en el manifiesto |
| Versión de la app | `package_info_plus` | — |
| Abrir enlaces | `url_launcher` | Consulta de actividades en el manifiesto |
| Audio del reproductor | `audio_session`, `media_kit` | Bibliotecas nativas de `media_kit_libs_video` |
| Google | `google_sign_in` | Play Services en el dispositivo. No es un permiso del manifiesto de la app |
| Cámara | Texto en `ios/Runner/Info.plist` (`NSCameraUsageDescription`) | No hay escáner en la UI ni `mobile_scanner` en dependencias. En Android el manifiesto principal no declara `CAMERA` |

Canal de descargas Android: `com.cotasperu.iptv/downloads`. El snapshot que vuelve a Dart no incluye la URL ni las cabeceras (`native_download_bridge.dart`).

Canal de notificaciones de descarga: `cotas_downloads`. El servicio usa `START_STICKY`.

Orientación: iOS permite vertical y horizontal (`Info.plist`). Android no fija `screenOrientation` en la actividad.

No se usa geolocalización, contactos, micrófono ni calendario del sistema. Esos permisos no están en el manifiesto Android principal.

# Diseño, descargas y retiro del QR

Actualización sobre la app existente. No cambia el canje de Google, el login de línea XUI ni la conexión Xtream.

## Identidad

El logo interno es `assets/branding/logo_cotas.png`, copiado de `Document/02_Design/mockups/cotastv.png`. El icono de lanzamiento sale de ese mismo logo sobre un fondo negro cuadrado (`assets/branding/app_icon.png`).

## Pantallas

- Login de cuenta: fondo `login_backdrop.png`, velo oscuro, título «Tu entretenimiento comienza aquí», botón Comenzar, separador O, botón Google y Registrarme.
- Registrarme llama a `POST /auth/register` con `email`, `password`, `displayName`, `deviceId` y `platform: android`. La sesión que responde el backend se guarda igual que el login.
- Selector: STREAM CODE arriba y LOGIN COTAS abajo, cada uno a la mitad de la altura segura. Las imágenes son `stream_code_backdrop.png` y `cotas_access_backdrop.png`. Detrás siguen los formularios Xtream y de línea que ya existían.

## Descargas

Módulo `lib/features/downloads`, compartido por los modos `cotas` y `xtream` y separado por cuenta. Solo películas con extensión `mp4`, `mkv`, `avi`, `mov`, `m4v` o `webm`. Un manifiesto HLS o un `content-type` de playlist se rechaza y no se guarda. El índice no almacena la URL ni la contraseña. Los archivos viven en el directorio de documentos de la app. Al abrir la app se recupera el índice. Una descarga que quedó a medias se borra para poder empezarla de nuevo. Sin internet, el reproductor no abre contenido en línea y una película ya descargada se reproduce desde el archivo local. El espacio libre se consulta con `df -k` en el dispositivo.

Dependencia añadida: `path_provider`, para la carpeta persistente de descargas. Se retiró `mobile_scanner` junto con la vinculación por QR.

## QR

Se eliminó la pantalla, el escáner y los accesos de vincular televisor en la cuenta, el perfil y los dispositivos. La lista de sesiones, el cierre remoto y el resto de la autenticación COTAS siguen igual. El permiso de cámara salió del manifiesto porque solo lo usaba el escáner.

## Pruebas

`flutter test` terminó con 132 pruebas en verde. Cubren el contrato de registro, el selector 50/50, el login con Comenzar, Google y Registrarme, el guardado y el aislamiento de descargas, el rechazo de HLS, la falta de espacio, la cancelación y la recuperación al reabrir. La reproducción real sin internet, el panel Xtream y el selector de cuenta de Google quedan para el teléfono.

## Archivos

Nuevos: `lib/features/downloads/`, `lib/core/network/network_probe.dart`, `lib/features/session/presentation/cotas_register_page.dart`, `lib/features/session/presentation/google_mark.dart`, `test/design_updates_test.dart` y los fondos en `assets/branding/`.

Quitado: `lib/features/account/presentation/link_tv_page.dart` y la dependencia `mobile_scanner`.

Dependencia nueva: `path_provider` ^2.1.5. Justificación: directorio de documentos de la app para las películas descargadas.

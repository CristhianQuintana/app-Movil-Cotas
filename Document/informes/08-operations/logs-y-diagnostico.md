# Logs y diagnóstico

**Objetivo:** decir qué se registra y qué no debe pedirse en un ticket.  
**Fecha:** 23 de noviembre de 2026.  
**Código:** `lib/core/logging/safe_logger.dart`, `lib/core/diagnostics/startup_clock.dart`.

## Qué hay

- `SafeLogger` redacta campos sensibles (incluye `idToken`) antes de imprimir.
- `StartupClock` guarda marcas de arranque en memoria para diagnóstico de inicio. No escribe un archivo de log.
- No hay niveles tipo debug/info/warn configurables ni un archivo de log rotativo.
- No hay Crashlytics ni un backend de logs.

Los `debugPrint` que quedan en desarrollo salen al log del dispositivo solo en builds de depuración de Flutter. El reproductor no debe imprimir la ruta del stream (restricción del propio código de `player_page.dart`).

## Qué no debe recopilar soporte

- Contraseña de cuenta, de línea o de Xtream.
- Access token, refresh token o ID token de Google.
- URL completa de un stream (lleva usuario y contraseña del panel).
- Contenido de `flutter_secure_storage`.

## Qué sí ayuda a un reporte

| Dato | Dónde mirarlo |
| --- | --- |
| Versión `1.0.0+1` o la que muestre el paquete | `pubspec.yaml` o el sistema |
| Android o iOS y versión del sistema | Ajustes del teléfono |
| Modo: STREAM CODE o LOGIN | Lo que eligió la persona |
| Texto exacto en pantalla | La app ya lo tradujo (`UiText` o `app_failure.dart`) |
| Si era cuenta, línea o panel | El formulario que falló |
| Hora aproximada | Para cruzar con el backend, si el servidor guarda correlación |

La app no muestra un id de correlación en la interfaz. Si el backend lo tiene, no sale de este cliente.

## Fallos ya descritos por el código

| Mensaje | Origen habitual |
| --- | --- |
| Credenciales incorrectas. | Login de línea rechazado, incluida la restricción de red, y timeout de esa conexión |
| No se pudo validar el usuario o la contraseña. | 401 u otro rechazo de credenciales |
| El servidor no está disponible. Inténtalo nuevamente. | Red o 5xx traducido |
| No se pudo interpretar la respuesta del servidor. | Cuerpo Xtream ilegible |

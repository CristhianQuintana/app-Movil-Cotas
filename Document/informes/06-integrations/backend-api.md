# API COTAS

**Objetivo:** listar las llamadas que el cliente sí tiene en código.  
**Fecha:** 23 de noviembre de 2026.  
**Cliente:** `lib/core/network/api_client.dart`. **Rutas:** `lib/core/config/api_paths.dart`.

## Base

El origen no incluye `/api/v1`. El cliente antepone ese prefijo. Por defecto el origen público es HTTPS (`AppConfig.publicApiOrigin`). El login de línea sustituye el origen por `AppConfig.cotasLineLoginOrigin` solo en esa llamada.

Headers habituales: `Accept: application/json` y, si la ruta es autenticada, `Authorization: Bearer` con el token de cuenta o, si la línea está activa, el de la línea. No se documentan tokens reales.

`followRedirects` está en falso en el envío que usa la línea. Timeouts: los de `AppConfig`. Reintento: parámetro `allowRetry` en lecturas marcadas así (catálogo, dispositivos, suscripción). No hay una cola genérica de reintentos infinitos.

## Auth

| Método y ruta | Cuerpo / notas | Código |
| --- | --- | --- |
| `POST /api/v1/auth/login` | `username`, `password`, `deviceId`, `platform` (por defecto `android`) | `AuthApi.login` |
| `POST /api/v1/auth/register` | Registro de cuenta | `AuthApi` |
| `POST /api/v1/auth/google` | `idToken`, `deviceId`, `platform` | `AuthRepository` |
| `POST /api/v1/auth/google/link` | Enlace si la cuenta ya existe (409) | `AuthRepository` |
| `POST /api/v1/auth/refresh` | Refresh token | `ApiClient` |
| `POST /api/v1/auth/logout` | Cierre | `AuthRepository` |
| `GET /api/v1/auth/me` | Perfil. Usa el token de **cuenta**, no el de línea | `AuthRepository.currentProfile` |
| `POST /api/v1/auth/device-link/approve` | `linkCode`, `deviceName` | `AccountApi.approveDeviceLink`. Sin UI |

El login de cuenta exige `@` en el usuario para no tratarlo como línea (`AuthRepository`).

## Catálogo y playback (modo LOGIN)

| Método y ruta | Uso |
| --- | --- |
| `GET /api/v1/catalog/live/categories` y `/streams` | Canales |
| `GET /api/v1/catalog/live/streams/{id}/epg` y `/epg` | Guía |
| `GET /api/v1/catalog/live/epg/search` | Búsqueda de programas |
| `GET /api/v1/catalog/vod/categories` y `/streams` y `/streams/{id}` | Películas |
| `GET /api/v1/catalog/series/categories`, `/series`, `/series/{id}`, temporadas y episodios | Series |
| `POST /api/v1/playback/authorizations` | URL de reproducción |
| `GET /api/v1/catalog/announcements` | Novedades |

## Cuenta

| Método y ruta | Uso |
| --- | --- |
| `GET/PUT /api/v1/account/preferences` | Preferencias |
| `GET /api/v1/account/subscription` | Suscripción |
| `GET/PUT/DELETE /api/v1/account/playback-progress` | Progreso |
| `GET/POST /api/v1/account/reminders` y `DELETE /{id}` | Recordatorios |
| `GET /api/v1/support/config`, `/faq`, `POST /reports` | Soporte. La pantalla de reportar un problema no está en el menú |
| `GET /api/v1/devices`, `DELETE /api/v1/devices/{id}` | Dispositivos |
| `POST /api/v1/devices/push-token` | Token push declarado. No hay SDK FCM en `pubspec.yaml`. Uso real del token: `Pendiente de confirmación` |
| `GET /api/v1/health/live` y `/ready` | Declarados en `ApiPaths`. Quién los llama al arrancar: `No identificado` como flujo de usuario |

## Errores

`app_failure.dart` traduce códigos. `LOGIN_NETWORK_RESTRICTED` se muestra como «Credenciales incorrectas.». 401 y otros 403 de validación usan «No se pudo validar el usuario o la contraseña.» cuando el controlador de LOGIN no los reescribe.

Los cuerpos de ejemplo no se inventan. El contrato más cercano en el repo para dispositivos es `Document/04_Entrega/informe_movil_escaneo_qr_dispositivos.md`.

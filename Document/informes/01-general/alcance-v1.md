# Alcance V1

**Objetivo:** separar lo planificado en los documentos de análisis de lo que el código hace hoy.  
**Fecha:** 23 de noviembre de 2026. **Versión de app:** 1.0.0+1.

## Alcance planificado

Fuente: `Document/01_Analisis/Historias de usuario.md` y `Document/01_Analisis/Requerimientos funcionales.md`.

Incluido en el plan inicial: sesión, catálogo autenticado, canales, películas, series, detalle, reproducción autorizada, errores de red, estados de carga/vacío/error y protección de sesión.

Marcado «por validar» en el plan: búsqueda (HU-MOV-007, RF-MOV-009) y perfil básico (RF-MOV-018).

Fuera del alcance inicial, salvo aprobación posterior (texto literal de las historias): casting, descargas, favoritos, historial, perfil, control parental, pagos y reproducción en segundo plano.

## Alcance implementado

| Función | Estado | Evidencia |
| --- | --- | --- |
| Login de cuenta con correo | Implementada | `CotasAccountLoginPage`, `AuthRepository.login` |
| Registro en la misma pantalla | Implementada | `_registering` en `cotas_account_login_page.dart`, `POST /auth/register` |
| Google Sign-In | Implementada | `google_sign_in_client.dart`, `POST /auth/google` y `/auth/google/link` |
| Cierre de sesión de cuenta | Implementada | `SessionController.logout`, `POST /auth/logout` |
| Renovación de access token | Implementada | `ApiClient` y `POST /auth/refresh` |
| Selector STREAM CODE / LOGIN | Implementada | `IptvMethodPage` |
| Varios servidores STREAM CODE | Implementada | `SavedXtreamServer`, `IptvConnectionStore.readXtreams` |
| LOGIN de línea sin pisar la cuenta | Implementada | `AuthRepository.openLine` |
| Catálogo LOGIN | Implementada | `CatalogHomePage`, `CatalogApi` |
| Catálogo STREAM CODE | Implementada | `XtreamHomePage`, `XtreamClient` |
| Reproductor | Implementada | `PlayerPage`, `media_kit` |
| Búsqueda en catálogo | Implementada | Campos de búsqueda en inicio LOGIN y en Xtream |
| Perfil | Implementada | `ProfilePage`, `GET /auth/me` |
| Descargas de películas | Implementada | `DownloadController`, `CotasDownloadService` |
| Dispositivos de la cuenta | Implementada | `DevicesPage`, `GET /devices` |
| Recordatorios EPG | Implementada | `ScheduleController`, `POST/GET /account/reminders` |
| Soporte y FAQ | Implementada | `SupportPage` |
| Intro de marca (mínimo 5 s) | Implementada | `BrandIntroOverlay.minimumOnScreen` |
| Vinculación por QR | Parcial | Endpoint en `AccountApi.approveDeviceLink`; no hay UI de escáner |
| Favoritos | Pendiente | No hay módulo de favoritos en `lib/` |
| Control parental | Pendiente | No identificado en `lib/` |
| Pagos | Pendiente | No identificado en `lib/` |
| Casting | Pendiente | No identificado en `lib/` |
| Reproducción en segundo plano como producto | No verificada | `audio_session` está en dependencias; no se documenta un modo background de video |
| iOS en dispositivo | No verificada | Proyecto presente; sin evidencia de corrida en este informe |

## Restricciones verificadas

- Android mínimo API 24 (`minSdk = 24`).
- Tema forzado a oscuro en la app (`ThemeMode` en `cotas_app.dart`; ajustes envueltos en `CotasTheme.dark()`).
- Cleartext Android solo para el host interno declarado en `network_security_config.xml`. El manifiesto principal tiene `usesCleartextTraffic="false"`.
- Release Android firmado con la config debug.
- Contraseñas Xtream en almacenamiento seguro, no en el índice de descargas.

## Plataformas y versiones

| Ítem | Plan | Implementado |
| --- | --- | --- |
| Android e iOS | Historias | Android es el objetivo con código nativo propio. iOS compila en CI sin firma (`codemagic.yaml`) |
| Versión de tienda | RF-MOV-020 | `1.0.0+1`. Publicación en Play/App Store: `Pendiente de confirmación` |
| SDK Dart | No fijado en las historias | `sdk: ^3.13.3` |

## Dependencias externas

API COTAS, panel Xtream indicado por el usuario, Google Play Services para Sign-In en Android, y el servicio de notificaciones locales del sistema. No hay Firebase en `pubspec.yaml`. El envío de token push está declarado en `ApiPaths.pushToken`; si el cliente lo usa sin un SDK FCM, el registro push queda `Pendiente de confirmación` como canal real de mensajería.

## Pendientes respecto del plan

Dispositivos físicos de referencia, objetivos numéricos de arranque, política de telemetría y distribución en tiendas siguen abiertos en `Document/01_Analisis/Requerimientos no funcionales.md`, sección 8. Esta auditoría no los cierra.

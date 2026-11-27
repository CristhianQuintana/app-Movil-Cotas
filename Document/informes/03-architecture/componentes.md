# Componentes

**Objetivo:** inventario de piezas reales, con ruta y de qué dependen.  
**Fecha:** 23 de noviembre de 2026.

## Arranque y composición

| Pieza | Ruta | Responsabilidad | Depende de |
| --- | --- | --- | --- |
| `main` | `lib/main.dart` | Binding, barras de sistema, caché de imágenes, config | `AppConfig`, `AppDependencies` |
| `CotasApp` | `lib/app/cotas_app.dart` | Tema, intro, sesión y shell | controladores de `AppDependencies` |
| `AppDependencies` | `lib/app/app_dependencies.dart` | Construye clientes y controladores | config |
| `ServiceShell` | `lib/features/iptv/presentation/service_shell.dart` | Elige selector, inicio LOGIN o inicio STREAM CODE | `IptvConnectionController` |
| `UiText` | `lib/app/ui_text.dart` | Cadenas visibles | — |
| `CotasTheme` | `lib/app/cotas_theme.dart` | Colores y tema oscuro | — |

## Sesión

| Pieza | Ruta | Responsabilidad |
| --- | --- | --- |
| `CotasAccountLoginPage` | `lib/features/session/presentation/cotas_account_login_page.dart` | Login, registro y Google |
| `SessionController` | `lib/features/session/application/session_controller.dart` | Fase de sesión y perfil |
| `AuthRepository` | `lib/features/session/data/auth_repository.dart` | Login, registro, Google, línea, logout, `/me` |
| `AuthApi` | `lib/features/session/data/auth_api.dart` | Cuerpos HTTP de auth |
| `GoogleSignInClient` | `lib/features/session/data/google_sign_in_client.dart` | `google_sign_in` |
| `SecureSessionStore` | `lib/core/security/secure_session_store.dart` | Tokens de cuenta |

## IPTV

| Pieza | Ruta | Responsabilidad |
| --- | --- | --- |
| `IptvMethodPage` | `lib/features/iptv/presentation/iptv_connect_pages.dart` | Tarjetas STREAM CODE y LOGIN |
| `IptvConnectionController` | `lib/features/iptv/application/iptv_connection_controller.dart` | Conectar, salir, desconectar, lista de servidores |
| `IptvConnectionStore` | `lib/features/iptv/data/iptv_connection_store.dart` | Persistencia del enlace y de la lista |
| `XtreamClient` | `lib/features/iptv/data/xtream_client.dart` | `player_api.php` y URL de stream |
| `XtreamCatalogController` | `lib/features/iptv/application/xtream_catalog_controller.dart` | Listas live, VOD y series |
| `XtreamHomePage` | `lib/features/iptv/presentation/xtream_home_page.dart` | UI STREAM CODE |
| `XtreamSeriesPage` | `lib/features/iptv/presentation/xtream_series_page.dart` | Episodios |

## Catálogo LOGIN y reproducción

| Pieza | Ruta | Responsabilidad |
| --- | --- | --- |
| `CatalogHomePage` | `lib/features/catalog/presentation/catalog_home_page.dart` | Inicio LOGIN |
| `CatalogController` | `lib/features/catalog/application/catalog_controller.dart` | Rails, búsqueda, EPG |
| `CatalogApi` | `lib/features/catalog/data/catalog_api.dart` | HTTP de catálogo |
| `ContentDetailPage` | `lib/features/catalog/presentation/content_detail_page.dart` | Película o serie LOGIN |
| `ChannelDetailPage` | `lib/features/catalog/presentation/channel_detail_page.dart` | Canal y guía |
| `PlayerPage` | `lib/features/playback/presentation/player_page.dart` | `media_kit` |
| `PlaybackController` | `lib/features/playback/application/playback_controller.dart` | Autorización |

## Cuenta, descargas y sistema

| Pieza | Ruta | Responsabilidad |
| --- | --- | --- |
| `AccountSheet` | `lib/features/account/presentation/account_sheet.dart` | Menú lateral inferior |
| `DevicesPage` | `lib/features/account/presentation/devices_page.dart` | Dispositivos y conexiones STREAM CODE locales |
| `ProfilePage` | `lib/features/account/presentation/profile_page.dart` | Perfil |
| `SettingsPage` | `lib/features/account/presentation/settings_page.dart` | Ajustes |
| `SupportPage` | `lib/features/account/presentation/support_page.dart` | FAQ |
| `DownloadsPage` | `lib/features/downloads/presentation/downloads_page.dart` | Descargas |
| `DownloadController` | `lib/features/downloads/application/download_controller.dart` | Cola y estados |
| `CotasDownloadService` | `android/app/src/main/kotlin/com/cotasperu/iptv/CotasDownloadService.kt` | Descarga en primer plano |
| `ApiClient` | `lib/core/network/api_client.dart` | HTTP común, refresh, errores |
| `SafeLogger` | `lib/core/logging/safe_logger.dart` | Log con redacción |

## Modelos que conviene no confundir

| Modelo | Significado |
| --- | --- |
| `StoredSession` | Tokens de la cuenta |
| `StoredIptvLink` | Enlace activo: modo `cotas` o `xtream` |
| `SavedXtreamServer` | Un servidor de la lista. `toString` no incluye la contraseña |
| `LinkedDevice` | Aparato devuelto por `GET /devices` |
| `DownloadRecord` | Ítem descargado. Sin URL de stream |

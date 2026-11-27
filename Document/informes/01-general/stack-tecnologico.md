# Stack tecnológico

**Objetivo:** inventariar lo que el repositorio declara, con la versión de `pubspec.yaml`. No se proponen cambios.  
**Fecha:** 23 de noviembre de 2026.

## Lenguaje y framework

| Pieza | Versión declarada | Uso |
| --- | --- | --- |
| Dart | `sdk: ^3.13.3` | Lenguaje de la app |
| Flutter | SDK del entorno (no pineado en el repo; Codemagic usa `flutter: stable`) | UI |
| Kotlin | JVM 17 en `android/app/build.gradle.kts` | Descargas nativas y `MainActivity` |
| Android minSdk | 24 | `android/app/build.gradle.kts` |
| compileSdk / targetSdk | Los que traiga el Flutter instalado (`flutter.compileSdkVersion`, `flutter.targetSdkVersion`) | No están fijos en el repo |

La versión exacta del SDK Flutter del puesto de desarrollo no está en el repositorio. `Pendiente de confirmación` en cada máquina (`flutter --version`).

## Dependencias de producción

| Paquete | Versión | Para qué se usa |
| --- | --- | --- |
| `http` | ^1.6.0 | Cliente HTTP de la API y de Xtream |
| `flutter_secure_storage` | ^11.2.0 | Tokens de cuenta y credenciales IPTV |
| `shared_preferences` | ^2.5.6 | Preferencias y almacenes no secretos |
| `cached_network_image` | ^4.0.5 | Pósters y fondos |
| `flutter_cache_manager` | ^3.4.5 | Caché de imágenes |
| `google_sign_in` | ^6.3.0 | Selector de cuenta Google |
| `media_kit` | ^1.2.6 | Motor de reproducción |
| `media_kit_video` | ^2.0.1 | Superficie de video |
| `media_kit_libs_video` | ^1.0.7 | Bibliotecas nativas del reproductor |
| `audio_session` | ^0.2.4 | Sesión de audio del reproductor |
| `path_provider` | ^2.1.5 | Directorio de descargas |
| `flutter_local_notifications` | ^22.3.3 | Notificaciones locales y recordatorios |
| `timezone` | ^0.11.2 | Programación de recordatorios |
| `device_info_plus` | ^13.3.0 | Identidad del aparato |
| `package_info_plus` | ^10.2.2 | Versión mostrada |
| `url_launcher` | ^6.3.3 | Enlaces externos (soporte) |
| `intl` | ^0.20.3 | Fechas |
| `flutter_localizations` | SDK | Localización Material |

No hay paquete de rutas con nombre (`go_router` no está). La navegación es `Navigator` + `MaterialPageRoute`.

## Estado

No hay un paquete de estado global. Cada flujo usa `ChangeNotifier` (`SessionController`, `IptvConnectionController`, `CatalogController`, `DownloadController`, `DevicesController`, etc.) creado en `AppDependencies` e inyectado por constructor. La UI escucha con `ListenableBuilder`.

## Persistencia

| Dato | Mecanismo | Archivo |
| --- | --- | --- |
| Tokens de cuenta | `flutter_secure_storage` | `lib/core/security/secure_session_store.dart` |
| Enlace IPTV activo y lista Xtream | `flutter_secure_storage`, claves por cuenta | `lib/features/iptv/data/iptv_connection_store.dart` |
| Índice de descargas | JSON en documentos de la app, sin URL ni contraseña | `lib/features/downloads/data/download_store.dart` |
| Archivos descargados | `cotas_downloads/{cuenta}/{modo}/{id}.ext` | `DownloadController` |
| Preferencias, insignia «nuevo», bandeja | `shared_preferences` | features `preferences`, `catalog`, `notifications` |

## Pruebas y análisis

| Herramienta | Versión | Uso |
| --- | --- | --- |
| `flutter_test` | SDK | 37 archivos en `test/` |
| `flutter_lints` | ^6.0.0 | `analysis_options.yaml` |
| `flutter_launcher_icons` | ^0.14.4 | Icono desde `assets/branding/app_icon.png` |

No hay `integration_test/` ni pruebas de instrumento Android en el repo.

## CI

`codemagic.yaml` define un solo workflow: `ios-cotas`. Hace `flutter pub get`, `pod install` y `flutter build ios --release --no-codesign`. No hay job de Android ni de `flutter test` en ese archivo.

## Lo que no está

No hay Sentry, Firebase, Crashlytics ni cliente de analítica en `pubspec.yaml`. Telemetría de producto: `No identificado`.

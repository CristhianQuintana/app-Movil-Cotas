# Informe de la aplicación

**Objetivo:** describir qué es COTAS TV, a quién sirve y qué hace el cliente móvil, separado de lo que hacen el backend y el panel Xtream.  
**Versión documentada:** 1.0.0+1. **Fecha:** 23 de noviembre de 2026.

## Identidad

| Dato | Valor verificado | Fuente |
| --- | --- | --- |
| Nombre visible Android | COTAS TV | `android:label` en `android/app/src/main/AndroidManifest.xml` |
| Nombre visible iOS | COTAS IPTV | `CFBundleDisplayName` en `ios/Runner/Info.plist` |
| Texto de marca en código | COTAS TV | `UiText.appName` en `lib/app/ui_text.dart` |
| Paquete Dart | `appcotasiptv` | `pubspec.yaml` |
| Descripción del paquete | Cliente móvil IPTV de COTAS PERU S.A.C. | `pubspec.yaml` |
| Application ID Android | `com.cotasperu.iptv` | `android/app/build.gradle.kts` |
| Versión | 1.0.0+1 | `pubspec.yaml` |

## Problema que resuelve

El cliente permite a una persona con cuenta COTAS entrar al entretenimiento IPTV desde el teléfono: iniciar sesión, elegir STREAM CODE o LOGIN, ver canales, películas y series, reproducir lo autorizado y, en películas compatibles, descargar para ver sin red.

La autorización del contenido de LOGIN la decide la API COTAS. La validez de un STREAM CODE la decide el panel Xtream al que apunta la persona. La app no administra usuarios, líneas ni el catálogo maestro.

## Público y actores

| Actor | Relación verificada |
| --- | --- |
| Cliente de cuenta | Inicia sesión con correo/contraseña o Google (`CotasAccountLoginPage`, `AuthRepository`) |
| Usuario de línea | Credenciales de LOGIN, distintas de la cuenta (`openLine` en `AuthRepository`) |
| Usuario de panel Xtream | Usuario, contraseña y URL de STREAM CODE (`XtreamConnectPage`, `XtreamClient`) |
| Backend COTAS | API `https://api.cotasperu.com` por defecto (`AppConfig.publicApiOrigin`) |
| Panel Xtream/XUI | Servidor que indica la persona; no está fijo en la app |

Público objetivo comercial más allá de «cliente de COTAS»: `Pendiente de confirmación`. Las historias originales dicen «cliente de COTAS» (`Document/01_Analisis/Historias de usuario.md`).

## Plataformas

| Plataforma | Estado en el repo |
| --- | --- |
| Android | Proyecto completo. `minSdk` 24. Servicio de descargas en primer plano. |
| iOS | Proyecto Runner, `Info.plist` y workflow Codemagic sin firma. No hay evidencia en este repositorio de una ejecución en dispositivo iOS. |
| Web, escritorio | Carpetas `web/`, `windows/`, `linux/`, `macos/` generadas por Flutter. No son el producto descrito en las historias (Android e iOS). Estado: `No verificada` como producto. |

## Módulos

Organizados en `lib/features/`:

| Módulo | Responsabilidad |
| --- | --- |
| `session` | Cuenta: login, registro en la misma pantalla, Google, perfil, tokens |
| `iptv` | Selector STREAM CODE / LOGIN, clientes Xtream, catálogo Xtream |
| `catalog` | Catálogo LOGIN (vivo, películas, series, EPG, inicio) |
| `playback` | Autorización y reproductor `media_kit` |
| `downloads` | Descargas de películas compatibles y servicio Android |
| `account` | Perfil, dispositivos, ajustes, soporte, términos |
| `notifications` | Bandeja local y anuncios de catálogo |
| `schedule` | Recordatorios de guía |
| `preferences` | Preferencias locales y sincronizadas |
| `progress` | Progreso de reproducción |
| `onboarding` | Intro de marca al arranque |
| `support` | FAQ y configuración de soporte |

## Métodos de acceso

1. **Cuenta.** `POST /api/v1/auth/login` si el usuario contiene `@`. Si no contiene `@`, el mismo formulario no inicia la cuenta: el código de línea vive en LOGIN. Registro en la misma pantalla (`_registering` en `cotas_account_login_page.dart`). Google envía un ID token a `POST /api/v1/auth/google`.
2. **STREAM CODE.** Tras la cuenta, credenciales Xtream. Varios servidores por cuenta en almacenamiento seguro. La sesión activa es una. Salir conserva el servidor en la lista. Desconectar servicio lo elimina de esa lista.
3. **LOGIN.** Credenciales de línea contra un origen distinto del de la cuenta (`AuthRepository.openLine` usa `AppConfig.cotasLineLoginOrigin`). Esa sesión no reemplaza los tokens de la cuenta.

## Relación con otros sistemas

```mermaid
flowchart LR
  Usuario[Persona en el telefono]
  App[COTAS TV]
  Api[API COTAS]
  Xtream[Panel Xtream elegido]
  Google[Google Sign-In]
  Usuario --> App
  App -->|cuenta catalogo playback dispositivos| Api
  App -->|STREAM CODE| Xtream
  App -->|ID token| Google
  Google -->|token hacia la app| App
  App -->|POST auth google| Api
```

La app no publica catálogo, no cobra y no administra el panel. Esas funciones no se le atribuyen.

## Límites

- Un enlace IPTV activo a la vez (`StoredIptvLink` por cuenta).
- Descargas solo de extensiones progresivas (`mp4`, `mkv`, `avi`, `mov`, `m4v`, `webm`). Rechaza HLS (`#EXTM3U` / `mpegurl`). En Xtream, vivo y series no se descargan (`xtream_home_page.dart`).
- El listado de dispositivos (`GET /api/v1/devices`) no trae el método STREAM CODE. Las conexiones Xtream guardadas son locales al aparato.
- Firma de release Android sigue en debug (`android/app/build.gradle.kts`).
- QR de vinculación: el cliente aún tiene `POST /api/v1/auth/device-link/approve`, pero no hay escáner en la interfaz actual. Estado: `Parcial`.

## Estado general

El cliente implementa acceso, catálogo, reproducción, descargas de películas, dispositivos, soporte y notificaciones locales. Las historias originales cubren solo el núcleo (acceso, catálogo, reproducción y seguridad). El resto es evolución posterior sin historia original en `Document/01_Analisis/Historias de usuario.md`.

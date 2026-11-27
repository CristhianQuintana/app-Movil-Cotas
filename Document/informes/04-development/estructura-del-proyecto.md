# Estructura del proyecto

**Objetivo:** ubicar dónde cambiar cada cosa. El árbol es el del repositorio, recortado a lo que importa para mantener la app.  
**Fecha:** 23 de noviembre de 2026.

```text
cotasiptv/
├── pubspec.yaml                 # nombre, versión 1.0.0+1, dependencias, assets
├── analysis_options.yaml        # lints
├── codemagic.yaml               # CI iOS sin firma
├── lib/
│   ├── main.dart
│   ├── app/                     # tema, textos, dependencias, shell de la app
│   ├── core/
│   │   ├── config/              # AppConfig, ApiPaths, Google OAuth
│   │   ├── network/             # ApiClient, probe, reescritura de medios
│   │   ├── error/               # AppFailure
│   │   ├── logging/             # SafeLogger
│   │   ├── security/            # almacén seguro de sesión
│   │   ├── performance/         # perfiles high / balanced / low
│   │   └── diagnostics/         # StartupClock
│   └── features/
│       ├── session/             # cuenta, Google, perfil de sesión
│       ├── iptv/                # STREAM CODE, LOGIN, Xtream
│       ├── catalog/             # catálogo del modo LOGIN
│       ├── playback/            # reproductor y autorización
│       ├── downloads/           # descargas
│       ├── account/             # menú, perfil, dispositivos, ajustes, soporte
│       ├── notifications/
│       ├── schedule/
│       ├── preferences/
│       ├── progress/
│       ├── onboarding/          # intro de marca
│       └── support/
├── android/app/src/main/
│   ├── AndroidManifest.xml
│   ├── kotlin/com/cotasperu/iptv/
│   │   ├── MainActivity.kt
│   │   ├── CotasDownloadService.kt
│   │   └── CotasDownloadBootReceiver.kt
│   └── res/xml/network_security_config.xml
├── ios/Runner/Info.plist
├── assets/branding/             # logos, fondos, iconos
├── test/                        # pruebas de widget y unidad
├── docs/                        # notas técnicas previas (no esta auditoría)
└── Document/
    ├── 01_Analisis/             # historias y requisitos originales
    ├── planificación/
    └── informes/                # esta documentación
```

También existen `web/`, `windows/`, `linux/` y `macos/`, generados por Flutter. No son el alcance de las historias.

## Dónde modificar

| Quiero cambiar… | Ir a |
| --- | --- |
| Textos visibles | `lib/app/ui_text.dart` |
| Login y registro | `lib/features/session/presentation/cotas_account_login_page.dart` |
| Tarjetas STREAM CODE / LOGIN | `lib/features/iptv/presentation/iptv_connect_pages.dart` |
| Reglas de conectar, salir y borrar servidor | `lib/features/iptv/application/iptv_connection_controller.dart` |
| Catálogo LOGIN | `lib/features/catalog/` |
| Catálogo STREAM CODE | `lib/features/iptv/presentation/xtream_home_page.dart` |
| Episodios Xtream | `lib/features/iptv/presentation/xtream_series_page.dart` |
| Llamadas a la API | `lib/core/config/api_paths.dart` y el `*_api.dart` del feature |
| Panel Xtream | `lib/features/iptv/data/xtream_client.dart` y `xtream_parser.dart` |
| Reproductor | `lib/features/playback/presentation/player_page.dart` |
| Descargas Dart | `lib/features/downloads/` |
| Descargas Android | `android/.../CotasDownloadService.kt` |
| Menú de cuenta | `lib/features/account/presentation/account_sheet.dart` |
| Tema | `lib/app/cotas_theme.dart` |
| Pruebas | `test/` |

## Documentación previa que no sustituye a esta carpeta

| Ruta | Qué es |
| --- | --- |
| `Document/01_Analisis/` | Historias y requisitos de origen |
| `docs/movil-auth-iptv.md` | Nota de autenticación |
| `docs/diseno-descargas.md` | Nota de diseño de descargas |
| `docs/adaptive-performance.md` | Nota de perfiles de rendimiento |

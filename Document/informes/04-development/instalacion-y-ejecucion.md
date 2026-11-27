# Instalación y ejecución

**Objetivo:** dejar un procedimiento que coincide con los archivos del repo.  
**Fecha:** 23 de noviembre de 2026.

## Requisitos previos

| Herramienta | Lo que exige el repo |
| --- | --- |
| Flutter | SDK compatible con Dart `^3.13.3` (`pubspec.yaml`). El canal exacto no está pineado. Codemagic usa `flutter: stable` |
| Dart | Viene con Flutter |
| Android SDK | `minSdk` 24, JDK 17 (`android/app/build.gradle.kts`) |
| Xcode y CocoaPods | Solo para iOS. El workflow los usa en macOS |
| Dispositivo o emulador | No hay uno declarado como oficial |

Comprobar en la máquina:

```powershell
flutter --version
flutter doctor
```

## Clonar e instalar

El remoto no se documenta aquí si no está en los archivos del proyecto. Con una copia local:

```powershell
cd C:\ruta\al\repo\cotasiptv
flutter pub get
```

No hay `melos`, `Makefile` ni script npm. El único instalador de dependencias es `flutter pub get`.

## Ejecutar

```powershell
flutter run
```

Para un ambiente distinto del desarrollo por defecto:

```powershell
flutter run --dart-define=APP_ENV=development
```

`APP_ENV` acepta `development`, `staging` o `production` (`AppConfig.parse`). En staging y production la URL debe ser HTTPS y no puede ser un host prohibido por `AppConfig`. El detalle está en [configuración](configuracion.md).

## Pruebas

```powershell
flutter test
```

Un archivo:

```powershell
flutter test test/widget_test.dart
```

En PowerShell no encadenar comandos con `&&`. Usar `; if ($LASTEXITCODE -eq 0) { ... }`.

Esta guía no incluye un resultado de `flutter test`: no se ejecutó la suite al redactar la documentación.

## Análisis

```powershell
dart analyze
```

Tampoco se ejecutó el análisis completo del proyecto como parte de esta redacción.

## Errores frecuentes verificados en el código

| Síntoma | Causa en el proyecto |
| --- | --- |
| La app abre una pantalla de error de configuración | `AppConfigException`: `APP_ENV` inválido o `API_BASE_URL` no absoluta / no HTTPS cuando el ambiente lo exige (`CotasConfigErrorApp`) |
| Cambios en Kotlin no se ven | El servicio de descargas es nativo. Hace falta reiniciar, no solo hot reload |
| Login de línea rechazado fuera de la red prevista | El origen de línea es distinto del de la cuenta y el servidor puede responder 403 antes de mirar la contraseña. La app muestra «Credenciales incorrectas.» |
| Google no devuelve token | Hace falta el cliente OAuth Android registrado para `com.cotasperu.iptv`. El ID de servidor está en `CotasGoogleOAuth` o en `GOOGLE_SERVER_CLIENT_ID` |

## Build de prueba Android

```powershell
flutter build apk --debug
```

El APK de depuración queda en `build/app/outputs/flutter-apk/`. No es un artefacto de tienda. La firma release sigue siendo la de debug; ver [compilación](../08-operations/compilacion-y-publicacion.md).

# COTAS IPTV

Cliente móvil de COTAS PERU S.A.C. para Android e iOS. Habla solo con la API central. No abre PostgreSQL, XUI, Astra ni VOD.

La fase en curso y las siguientes están en `Document/planificación/plan_de_desarrollo.md`.  
El contrato de conexión con el backend está en `Document/01_Analisis/Reporte de conexión backend.md`.

## Requisitos

- Flutter con Dart `^3.13.3`
- Backend alcanzable según el reporte (local o red interna)

## Compilar Android (debug)

Si `flutter run` falla en Windows con Kotlin *different roots* (proyecto en `D:` y pub-cache en `C:`), el proyecto ya fija `kotlin.incremental=false` en `android/gradle.properties`. Luego:

```text
flutter clean
flutter pub get
flutter build apk --debug --dart-define=APP_ENV=development --dart-define=API_BASE_URL=http://10.10.0.31:3100
flutter run -d emulator-5554 --dart-define=APP_ENV=development --dart-define=API_BASE_URL=http://10.10.0.31:3100
```

Si ADB responde `Broken pipe` al instalar, reinicia el emulador en frío (sin snapshot) y vuelve a instalar.

## Ejecutar

Desarrollo, contra el backend de esta máquina:

```text
flutter run --dart-define=APP_ENV=development
```

Eso usa `http://127.0.0.1:3100`.

Emulador Android hacia el host:

```text
flutter run --dart-define=APP_ENV=development --dart-define=API_BASE_URL=http://10.0.2.2:3100
```

Teléfono físico con `adb reverse` (backend solo en el PC):

```text
adb reverse tcp:3100 tcp:3100
flutter run --dart-define=APP_ENV=development --dart-define=API_BASE_URL=http://127.0.0.1:3100
```

Teléfono o emulador en la misma LAN / VPN hacia el servidor de pruebas (HTTP temporal, sin TLS en Compose):

```text
flutter run --dart-define=APP_ENV=development --dart-define=API_BASE_URL=http://10.10.0.31:3100
```

O hacia la IP LAN del PC Windows, por ejemplo `http://192.168.x.x:3100`. Solo con `APP_ENV=development`. El build **debug** de Android permite cleartext; el release no.

Staging y producción exigen HTTPS. No hay bajada automática a HTTP.

```text
flutter run --dart-define=APP_ENV=production --dart-define=API_BASE_URL=https://api.ejemplo.invalid
```

La URL real de producción la confirma infraestructura. Las credenciales de la línea XUI de prueba **no** van en este repositorio: pedirlas al backend por canal seguro.

## Comprobar el código

```text
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test
```

## Qué hace esta versión

Tras el login muestra **Inicio** (home mezclado con carruseles), **Películas**, **Series** y **Canales**. Las imágenes se precargan en disco/memoria (`cached_network_image`) para que el catálogo pinte desde caché. El cierre de sesión está en el menú de cuenta con confirmación (no en un botón expuesto). Reproduce con `video_player` tras autorizar en la API.

```text
flutter run --dart-define=APP_ENV=development --dart-define=API_BASE_URL=http://10.10.0.31:3100
```

El emulador/dispositivo debe alcanzar también el host de streams de XUI (misma LAN/VPN).

# Configuración

**Objetivo:** listar variables y archivos que cambian el comportamiento, sin copiar secretos ni hosts privados.  
**Fecha:** 23 de noviembre de 2026.  
**Fuente:** `lib/core/config/app_config.dart`, `lib/core/config/google_oauth.dart`, manifiestos Android.

No hay archivo `.env` en el repositorio. La configuración de compilación entra por `--dart-define`.

## Variables de compilación

| Nombre | Obligatoria | Ambiente | Finalidad | Ejemplo ficticio |
| --- | --- | --- | --- | --- |
| `APP_ENV` | No. Por defecto `development` | Todos | `development`, `staging` o `production` | `development` |
| `API_BASE_URL` | No en development. Sí si se quiere otro origen. En staging/production no puede estar vacía ni ser HTTP | Según ambiente | Origen de la API **sin** `/api/v1` (el cliente agrega el prefijo) | `https://api.example.com` |
| `GOOGLE_SERVER_CLIENT_ID` | No. Si viene vacía, se usa `CotasGoogleOAuth.webClientId` | Android, al pedir el ID token | `serverClientId` de Google. No es el client ID de Android | `000000000000-ejemplo.apps.googleusercontent.com` |

Comando ilustrativo, con valores ficticios:

```powershell
flutter run --dart-define=APP_ENV=staging --dart-define=API_BASE_URL=https://api.example.com --dart-define=GOOGLE_SERVER_CLIENT_ID=000000000000-ejemplo.apps.googleusercontent.com
```

## Orígenes escritos en código

| Símbolo | Papel |
| --- | --- |
| `AppConfig.publicApiOrigin` | API pública HTTPS. Es el origen por defecto |
| `AppConfig.cotasLineLoginOrigin` | Origen usado solo por el login de **línea** (`AuthRepository.openLine`). Es un host de red interna en HTTP. El valor está en `app_config.dart` y no se repite aquí |
| `AppConfig.internalTestHost` | Host asociado a esa red, usado por la política de cleartext |

Cuenta, registro y Google **no** usan el origen de línea. Siguen en el origen de `API_BASE_URL` o en el público.

## Red Android

`android/app/src/main/res/xml/network_security_config.xml` permite cleartext solo al dominio interno configurado. El manifiesto principal tiene `android:usesCleartextTraffic="false"`. El manifiesto de debug puede permitir cleartext para desarrollo (`android/app/src/debug/AndroidManifest.xml`).

## Google

Los identificadores públicos están en `lib/core/config/google_oauth.dart`:

- `androidClientId`: cliente Android. No se usa como `serverClientId`.
- `webClientId`: se pasa como `serverClientId`.

No hay secreto de cliente (client secret) en el repo. No se pegan aquí los identificadores completos; están en ese archivo.

## Timeouts

`AppConfig` define `connectTimeout` y `receiveTimeout`. Los valores numéricos están en el constructor por defecto de `resolve` dentro de `app_config.dart`. Xtream usa timeouts propios en `XtreamClient` (conexión 12 s y lectura 30 s, salvo que se construya con otros).

## Lo que no se configura en la app

CIDR que acepta el login de línea, usuarios del panel y certificados de firma de tienda. La firma release del módulo Android apunta a `signingConfigs` debug.

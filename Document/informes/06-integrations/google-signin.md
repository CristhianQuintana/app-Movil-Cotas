# Google Sign-In

**Objetivo:** separar la identidad de Google de la sesión COTAS.  
**Fecha:** 23 de noviembre de 2026.  
**Código:** `lib/features/session/data/google_sign_in_client.dart`, `lib/features/session/application/google_identity_client.dart`, `lib/core/config/google_oauth.dart`.

## Qué es cada credencial

| Pieza | Rol |
| --- | --- |
| Cuenta de Google | Solo para obtener un ID token |
| ID token | Se envía una vez a la API COTAS. No se guarda y no se usa como Bearer |
| Tokens COTAS | Los devuelve `POST /api/v1/auth/google` o `/auth/google/link`. Esos sí son la sesión |

## Flujo

1. El botón de Google llama a `requestIdToken`.
2. El cliente hace `signOut` y luego `signIn` para mostrar el selector.
3. Si la persona cancela, el resultado es nulo y no hay error de sesión.
4. El ID token se envía con `deviceId` y `platform: android`.
5. Si el backend responde 409 de cuenta por enlazar, se pide la contraseña COTAS y se llama a `/auth/google/link`. Si el ID token expiró, se pide otro (`googleIdTokenNeedsRefresh`, margen de 60 s; el `exp` del JWT no se usa como autorización local).
6. El ID token pendiente vive solo en memoria (`SessionController`), no en disco.
7. Cerrar sesión de la cuenta también llama a `googleIdentity.signOut()`.

## Configuración

`GoogleSignIn` usa `serverClientId = CotasGoogleOAuth.webClientId`, salvo que `GOOGLE_SERVER_CLIENT_ID` traiga un valor no vacío. Un `--dart-define` vacío no debe pisar el valor del código: la lectura está en `AppConfig` / el cliente. El client ID de Android **no** se pasa como `serverClientId`.

Los identificadores están en `google_oauth.dart`. No hay client secret.

En pruebas, si no se inyecta un cliente falso, se usa una identidad deshabilitada (`DisabledGoogleIdentity`) para no abrir el selector real.

## Plataformas

El flujo está escrito para Android (`platform: android`). iOS: el paquete está en el proyecto, pero no hay en este informe una corrida en iPhone. Estado iOS: `No verificada`.

## Errores

Los códigos que muestra la UI salen de `app_failure.dart` y de las pruebas en `test/google_sign_in_flow_test.dart`. Esa prueba existe y no se ejecutó al escribir este documento.

# Reporte de conexión — App móvil ↔ Backend COTAS

**Destinatario:** desarrollador de la aplicación móvil  
**Emisor:** backend COTAS PERU S.A.C.  
**Fecha:** 23 de octubre de 2026  
**Contrato de referencia:** OpenAPI `0.1.0` (`backend/openapi/openapi.json`)  
**Commit de referencia en `main`:** `231759c`  
**Prefijo de la API:** `/api/v1` (no forma parte del origen / URL base)

Este documento describe lo que la app móvil necesita para completar login, sesión y salud. **No incluye contraseñas ni tokens reales.** Las credenciales de la línea de prueba se entregan por un canal aparte (chat interno, gestor de secretos o llamada). No las escriba en el repositorio ni en issues públicos.

---

## 1. Entorno alcanzable

### 1.1 URL base (origen solo, sin `/api/v1`)

| Entorno | Origen (base URL) | Estado al 23/10/2026 |
| --- | --- | --- |
| Desarrollo local (equipo Windows del backend) | `http://127.0.0.1:3100` | Disponible cuando el proceso o el contenedor está en marcha. Puerto del host: `BACKEND_PORT` / `PORT` = `3100`. |
| Servidor de pruebas en red interna | `http://10.10.0.31:3100` | Previsto. La API se publica en el puerto `3100` de todas las interfaces del servidor (`docker-compose.yml`). **HTTPS todavía no está delante de Compose.** No use un certificado autofirmado improvisado: o se habla HTTP en LAN, o se pone Nginx + certificado válido (véase `backend/deploy/nginx/api.conf.example`). |

**Regla para la app:** la base URL es solo el origen. Las rutas se concatenan así:

```text
{BASE_URL}/api/v1/health/live
{BASE_URL}/api/v1/auth/login
```

Ejemplos correctos de `BASE_URL`:

- `http://127.0.0.1:3100`
- `http://10.10.0.31:3100`
- En el futuro, cuando exista TLS: `https://api.ejemplo.cotas` (sin barra final obligatoria; la app debe normalizar)

Incorrecto: `http://127.0.0.1:3100/api/v1` como base (duplicaría el prefijo).

### 1.2 Confirmación de proceso encendido

Comprobación mínima desde cualquier cliente (sin autenticación):

```http
GET {BASE_URL}/api/v1/health/live
```

Respuesta esperada:

```http
HTTP/1.1 200 OK
Content-Type: application/json

{"status":"ok"}
```

```http
GET {BASE_URL}/api/v1/health/ready
```

Con PostgreSQL arriba:

```http
HTTP/1.1 200 OK

{"status":"ok","checks":{"database":"up"}}
```

Si `live` no responde, el backend no está escuchando en ese origen. En el equipo Windows de desarrollo el arranque habitual es:

1. Docker Desktop encendido y `docker compose up -d postgres` en `backend/`.
2. `npm run start:dev` en `backend/` (modo desarrollo, incluye `/dev/player` solo para pruebas de escritorio; **la app móvil no lo usa**).

En el servidor Ubuntu: contenedores `postgres` + `backend` vía Compose / pipeline. El contenedor de producción **no** sirve `/dev/player`.

### 1.3 Cómo alcanzar el backend local desde emulador o teléfono

| Cliente | Cómo apuntar a la API del PC Windows |
| --- | --- |
| Emulador Android (AVD) | Opción A: `http://10.0.2.2:3100` (alias del host desde el emulador). Opción B: `adb reverse tcp:3100 tcp:3100` y luego `http://127.0.0.1:3100` dentro del emulador. |
| Emulador iOS (simulador en Mac) | Si el backend corre en Windows de otra máquina, no use `127.0.0.1` del Mac: use la IP LAN de Windows o el servidor `10.10.0.31`. |
| Teléfono físico (misma Wi‑Fi / LAN) | Use la IP IPv4 del PC o del servidor, puerto `3100`. Ejemplo de forma: `http://192.168.x.x:3100`. Confirme conectividad con `GET /api/v1/health/live`. |
| Túnel (ngrok, Cloudflare Tunnel, etc.) | Solo si infraestructura lo autoriza. Hoy el diseño de pruebas es red interna; no abrir el puerto a Internet sin decisión explícita. |

**Cleartext HTTP en Android:** si la base es `http://…`, la app necesita permitir tráfico claro (por ejemplo `android:usesCleartextTraffic` o un network security config limitado a la IP de pruebas). Eso es decisión del móvil; el backend de pruebas habla HTTP hasta que exista HTTPS.

### 1.4 TLS

- Compose **no** termina TLS.
- En red de pruebas se acepta `http://10.10.0.31:3100` mientras no haya proxy.
- Cuando se ponga HTTPS, el certificado debe ser válido para el hostname (CA interna o pública). **No** se recomienda un self-signed improvisado en la app de producción; si en laboratorio se usa uno, la app tendría que confiarlo a propósito y documentarlo.

### 1.5 CORS (relevante solo para WebView / browsers)

CORS no aplica a clientes nativos HTTP típicos. Si la app usa WebView que haga XHR/fetch al origen de la API:

- En desarrollo local del backend: `CORS_ORIGINS` puede incluir orígenes `http://…`.
- En el contenedor `production`, Compose fuerza orígenes `https` vía `PUBLIC_CORS_ORIGINS`. Hay que declarar el origen exacto del frontend web; no usar `*`.

Cabeceras que el servidor ya permite en CORS: `Authorization`, `Content-Type`, `X-Correlation-Id`. Métodos: `GET`, `POST`, `DELETE`, `OPTIONS`. `credentials: false`.

---

## 2. Cuenta de prueba de cliente

### 2.1 Qué es una cuenta de cliente en este backend

El login **no** es un usuario inventado en PostgreSQL. Es la **línea XUI** (usuario y contraseña del panel). Si XUI autentica la línea:

1. El backend crea o reutiliza un usuario local `ACTIVE` con rol **`CUSTOMER`**.
2. Guarda la contraseña de la línea cifrada (AES-GCM).
3. Emite sesión (`accessToken` + `refreshToken`).

**MFA:** solo aplica a roles `OPERATOR` y `ADMIN`. Un cliente **no** recibe `mfa_enrollment_required` ni debe enviar `totpCode` / `recoveryCode`. La app móvil **no** necesita el flujo MFA para esta cuenta.

### 2.2 Credenciales

| Uso | Cómo obtenerlas |
| --- | --- |
| Línea XUI de cliente (rol resultante `CUSTOMER`) | Solicitar al equipo de backend / operación por canal seguro. No se publican aquí. |
| Confirmación de que la línea está activa hoy | Tras recibir usuario/contraseña, llamar `POST /api/v1/auth/login`. Respuesta esperada: HTTP 200 y `"type":"authenticated"`. Si XUI rechaza o el usuario local está `SUSPENDED`/`DISABLED`, el backend responde el mismo mensaje genérico de credenciales inválidas. |
| Segunda cuenta / login inválido | Usar un usuario que **no** exista en XUI, por ejemplo `linea-inexistente` / `clave-incorrecta`. Esperado: HTTP **401**, `code`: `INVALID_CREDENTIALS`, `message`: `Credenciales inválidas.` |

Plantilla para el canal seguro (rellenar fuera de este archivo):

```text
BASE_URL=http://…:3100
XUI_LINE_USERNAME=…
XUI_LINE_PASSWORD=…
```

### 2.3 MFA

Confirmado por código (`LoginUseCase`): si el rol no es `OPERATOR` ni `ADMIN`, se llama directo a `issueSession`. No hay enrolamiento MFA para `CUSTOMER`.

---

## 3. Confirmación de contrato (OpenAPI 0.1.0)

### 3.1 Endpoints de identidad y salud (desplegados / implementados)

Estos paths existen en el código y en `openapi.json` versión **0.1.0**. No han cambiado de forma en la superficie que la app pide:

| Método | Ruta | Auth | Notas |
| --- | --- | --- | --- |
| `GET` | `/api/v1/health/live` | No | Proceso vivo |
| `GET` | `/api/v1/health/ready` | No | PostgreSQL alcanzable |
| `POST` | `/api/v1/auth/login` | No | Rate limit sensible |
| `POST` | `/api/v1/auth/refresh` | No (body con refresh) | Rate limit sensible |
| `POST` | `/api/v1/auth/logout` | Bearer access | HTTP **204** sin cuerpo |
| `GET` | `/api/v1/auth/me` | Bearer access | Perfil |

Otros endpoints del mismo contrato (catálogo, playback, etc.) existen pero no son el foco de este informe de sesión.

### 3.2 Cabecera de sesión

```http
Authorization: Bearer <accessToken>
```

El esquema es exactamente `Bearer` + espacio + JWT de acceso. Sin esa cabecera, rutas protegidas responden `401` / `UNAUTHORIZED`.

### 3.3 Correlación

- Cabecera de petición (opcional): `x-correlation-id` o `X-Correlation-Id` (UUID v4).
- Si no viene o no es UUID válido, el servidor genera uno.
- La misma cabecera vuelve en la respuesta: `x-correlation-id: <uuid>`.
- En errores JSON, el campo `correlationId` lleva el mismo valor.

Formato de error público:

```json
{
  "statusCode": 401,
  "code": "INVALID_CREDENTIALS",
  "message": "Credenciales inválidas.",
  "correlationId": "11111111-1111-4111-8111-111111111111"
}
```

Campos: `statusCode`, `code`, `message`, `correlationId`. Opcionalmente `details` (validación de campos).

### 3.4 Ejemplo saneado — login OK

```http
POST /api/v1/auth/login
Content-Type: application/json
X-Correlation-Id: aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee

{
  "username": "cliente.demo",
  "password": "[REDACTED]"
}
```

```http
HTTP/1.1 200 OK
Content-Type: application/json
x-correlation-id: aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee

{
  "type": "authenticated",
  "accessToken": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.[REDACTED]",
  "refreshToken": "[REDACTED_OPAQUE_REFRESH]",
  "expiresIn": 900,
  "tokenType": "Bearer"
}
```

Notas:

- `expiresIn` está en **segundos** y corresponde al **access** token (por defecto **900** = 15 minutos).
- `refreshToken` es opaco (no JWT); no se registra en logs del servidor.
- Si la app recibe `type: "mfa_enrollment_required"`, la cuenta **no** es de cliente: es operador/admin. No usar esa cuenta en el flujo móvil de cliente.

### 3.5 Ejemplo — login inválido

```http
POST /api/v1/auth/login
Content-Type: application/json

{
  "username": "linea-inexistente",
  "password": "clave-incorrecta"
}
```

```http
HTTP/1.1 401 Unauthorized
Content-Type: application/json
x-correlation-id: 22222222-2222-4222-8222-222222222222

{
  "statusCode": 401,
  "code": "INVALID_CREDENTIALS",
  "message": "Credenciales inválidas.",
  "correlationId": "22222222-2222-4222-8222-222222222222"
}
```

El mensaje es **genérico** a propósito (línea XUI incorrecta, usuario local bloqueado o segundo factor fallido en operadores: mismo texto).

### 3.6 Ejemplo — `GET /api/v1/auth/me`

```http
GET /api/v1/auth/me
Authorization: Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.[REDACTED]
```

```http
HTTP/1.1 200 OK

{
  "id": "aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee",
  "username": "cliente.demo",
  "role": "CUSTOMER",
  "mfaEnabled": false
}
```

Para la cuenta de prueba de cliente: `role` = `"CUSTOMER"` y `mfaEnabled` = `false`.

### 3.7 Ejemplo — `GET /api/v1/health/ready`

**BD arriba:**

```http
HTTP/1.1 200 OK

{
  "status": "ok",
  "checks": {
    "database": "up"
  }
}
```

**BD caída** (PostgreSQL detenido; medido en pruebas previas del backend):

```http
HTTP/1.1 503 Service Unavailable

{
  "statusCode": 503,
  "code": "DEPENDENCY_UNAVAILABLE",
  "message": "La base de datos no está disponible.",
  "correlationId": "33333333-3333-4333-8333-333333333333"
}
```

En ese escenario `GET /api/v1/health/live` sigue en **200**; solo `ready` falla. La app de cliente puede usar `live` como “hay proceso” y `ready` como “puedo iniciar sesión / usar BD”.

### 3.8 Refresh (forma de respuesta)

```http
POST /api/v1/auth/refresh
Content-Type: application/json

{
  "refreshToken": "[REDACTED_OPAQUE_REFRESH]"
}
```

```http
HTTP/1.1 200 OK

{
  "accessToken": "eyJ…[REDACTED]",
  "refreshToken": "[REDACTED_NEW_OPAQUE]",
  "expiresIn": 900,
  "tokenType": "Bearer"
}
```

Si el refresh es inválido, reutilizado o la familia fue revocada:

```http
HTTP/1.1 401 Unauthorized

{
  "statusCode": 401,
  "code": "UNAUTHORIZED",
  "message": "Autenticación requerida.",
  "correlationId": "…"
}
```

### 3.9 Logout

```http
POST /api/v1/auth/logout
Authorization: Bearer <accessToken>
```

```http
HTTP/1.1 204 No Content
```

Sin cuerpo JSON.

---

## 4. Política de sesión

Valores por defecto del entorno de pruebas / contenedor (`ACCESS_TOKEN_TTL_SECONDS`, `REFRESH_TOKEN_TTL_SECONDS` en `.env`):

| Token | TTL por defecto | Límite en `production` |
| --- | --- | --- |
| Access (JWT) | **900 s** (15 min) | Máximo 900 s |
| Refresh (opaco) | **604800 s** (7 días) | Máximo 2 592 000 s (30 días) |

### 4.1 Rotación del refresh

- Cada `POST /auth/refresh` exitoso **invalida** el refresh presentado y emite uno nuevo (rotación).
- La app **debe** guardar el nuevo `refreshToken` y dejar de usar el anterior.

### 4.2 Reutilización del refresh anterior

Si se presenta un refresh ya rotado / marcado por reutilización, el servidor:

1. Revoca **toda la familia** de sesiones asociada (`revokeReason: REUSE`).
2. Responde **401** `UNAUTHORIZED`.

La asunción de la app (“se revoca la familia”) es **correcta**. Tras ese evento hay que volver a `login`.

### 4.3 Logout

`POST /auth/logout` con el access token actual:

- Revoca **solo la sesión actual** (la del `sid` del JWT), motivo `LOGOUT`.
- **No** revoca automáticamente otras familias ni otras sesiones del mismo usuario.
- El access JWT puede seguir siendo sintácticamente válido hasta que expire; el servidor, al validar, exige que la sesión exista y no esté revocada (el guard de access token comprueba la sesión). Tratar el 401 posterior como “sesión cerrada”.

### 4.4 Rate limit (login y refresh)

Guard `SensitiveRateLimitGuard` en `POST /auth/login` y `POST /auth/refresh` (también en rutas MFA):

| Parámetro | Valor por defecto en el proyecto |
| --- | --- |
| Límite | **10** solicitudes |
| Ventana | **60 000 ms** (1 minuto) |
| Clave | IP + método + path (por proceso Node; una sola réplica) |

Al superar el umbral:

```http
HTTP/1.1 429 Too Many Requests

{
  "statusCode": 429,
  "code": "RATE_LIMITED",
  "message": "Demasiadas solicitudes. Inténtelo más tarde.",
  "correlationId": "…"
}
```

Hay además un límite global de peticiones (`GLOBAL_RATE_LIMIT`, por defecto 300) vía Throttler de Nest; el código de error sensible a login/refresh que debe manejar la app es `RATE_LIMITED` / 429.

---

## 5. Acceso de red / operación

### 5.1 Red

| Destino | Alcance |
| --- | --- |
| `127.0.0.1:3100` | Solo el mismo host Windows. |
| IP LAN del PC Windows `:3100` | Dispositivos en la misma red local, si el firewall de Windows permite TCP 3100 entrante. |
| `10.10.0.31:3100` | Red interna de la empresa. El teléfono o emulador debe estar en VPN / VLAN que alcance esa IP. PostgreSQL del servidor **no** se publica a la LAN (`127.0.0.1:5436` en el host). |
| Internet público | **No** previsto en el despliegue actual sin Nginx + decisión de infraestructura. |

Lista blanca de IPs: el backend Nest **no** implementa IP allowlist propia. El control es de red (firewall / VLAN). Si operación añade reglas, se comunicarán por el mismo canal que las credenciales.

XUI (catálogo y streams) está en la red privada; el móvil, después de `POST /api/v1/playback/authorizations`, recibe una URL **directa** al host de XUI. El teléfono también debe poder alcanzar ese host (mismo LAN/VPN). El backend **no** proxifica el vídeo.

### 5.2 Estabilidad durante la prueba

| Rol | Responsabilidad |
| --- | --- |
| Equipo backend | Mantener el proceso local o avisar si se apaga el servidor de pruebas. |
| Canal de aviso | Coordinar por el canal interno de COTAS (el mismo usado para entregar la línea XUI). Indicar horario de prueba acordado. |
| Si cae el entorno | Reintentar `GET /health/live`. Si no responde, avisar al backend con hora aproximada y, si hubo una llamada fallida previa, el `correlationId`. |

### 5.3 Cómo reportar un fallo

Incluir siempre:

1. `BASE_URL` usada (sin tokens).
2. Método y path (`POST /api/v1/auth/login`, etc.).
3. Código HTTP.
4. Cuerpo de error JSON si existe (`code`, `message`, `correlationId`).
5. Valor de la cabecera de respuesta `x-correlation-id`.
6. Hora (zona America/Lima).
7. **No** pegar `accessToken`, `refreshToken`, contraseñas ni URLs de stream (`/live/…`, `/movie/…`, `/series/…`).

Ejemplo de reporte:

```text
BASE_URL=http://10.10.0.31:3100
POST /api/v1/auth/login → 401
code=INVALID_CREDENTIALS
correlationId=aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee
hora=2026-10-23 15:40 -05
```

---

## 6. Checklist rápido para el desarrollador móvil

1. Configurar `BASE_URL` = origen sin `/api/v1`.
2. Verificar `GET {BASE_URL}/api/v1/health/live` → 200.
3. Verificar `GET {BASE_URL}/api/v1/health/ready` → 200.
4. Recibir línea XUI de cliente por canal seguro.
5. `POST /auth/login` → `type=authenticated`, guardar `accessToken` y `refreshToken`.
6. Llamadas autenticadas con `Authorization: Bearer <accessToken>`.
7. Antes de que venza el access (~15 min), `POST /auth/refresh` y **reemplazar** ambos tokens.
8. Nunca reutilizar un refresh viejo tras rotar.
9. `POST /auth/logout` → 204; limpiar tokens locales.
10. En errores, leer `correlationId` / cabecera `x-correlation-id` y reportarlo sin secretos.
11. Confirmar que el dispositivo alcanza también el host de streams de XUI (fuera del origen de la API).

---

## 7. Qué entrega el backend vs qué debe implementar el móvil

| Capa | Responsable |
| --- | --- |
| API JSON de salud, auth, catálogo, autorización de playback | Backend |
| UI, almacenamiento seguro de tokens, refresh, navegación | App móvil |
| Reproducción del vídeo/audio | Cliente móvil abriendo la URL que devolvió `/playback/authorizations` (entrega `direct` desde XUI) |
| Página `/dev/player` | Solo desarrollo web en el PC; **no** forma parte del contrato móvil |

---

## 8. Pendientes de infraestructura (transparencia)

Para no generar falsas expectativas:

1. El servidor `10.10.0.31` debe tener el contenedor levantado y el `.env` del servidor configurado (secretos nuevos, `XUI_*`, `PUBLIC_CORS_ORIGINS` si aplica WebView). Hasta que operación confirme, usar el origen local acordado.
2. HTTPS en el origen de la API aún no está en Compose; en LAN se usa HTTP.
3. Las credenciales de la línea de prueba **no** van en este Markdown: pedirlas al equipo backend el mismo día de la prueba.

Documento generado para entrega al desarrollador de la app móvil. Versión del contrato: OpenAPI **0.1.0**.

## 9. Adopción en la app (23 de octubre de 2026)

| Punto del reporte | Estado en el cliente |
| --- | --- |
| Origen sin `/api/v1` | Cumple |
| `live` / `ready` / login / refresh / logout / me | Implementados |
| Bearer, rotación de refresh, MFA de cliente no aplica | Cumple (DEC-MOV-05, DEC-MOV-06) |
| `expiresIn` en segundos (900) | Cumple |
| `RATE_LIMITED` | Mensaje fijo en `messageForApiCode` |
| HTTP a `10.10.0.31` y LAN de pruebas | Aceptado solo con `APP_ENV=development` (DEC-MOV-07 revisada) |
| HTTPS de producción | Sigue pendiente de infraestructura |
| Línea XUI de prueba | Fuera del repositorio; canal seguro |

Detalle de configuración: `Document/planificación/decisiones.md` y `README.md`.

# Petición backend — Contador de dispositivos con sesión

**App:** COTAS IPTV (Flutter)  
**Fecha:** 2026-11-05  
**Prioridad:** Alta (Perfil muestra «No disponible»)

## Problema

El perfil móvil debe mostrar `x / y` = **dispositivos con sesión iniciada / máximo permitido**.  
Hoy la app no recibe esos campos y muestra **«No disponible»**.

`activeConnections` / `maxConnections` de XUI (**streams**) **no** sirven para este contador.

## Qué necesitamos

### 1) Obligatorio — `GET /api/v1/auth/me`

Respuesta con enteros (no string):

```json
{
  "id": "…",
  "username": "linea.demo",
  "role": "CUSTOMER",
  "mfaEnabled": false,
  "maxDevices": 3,
  "connectedSessions": 1
}
```

| Campo | Tipo | Significado |
|---|---|---|
| `maxDevices` | `int` | Máximo de dispositivos con sesión a la vez (ej. 3) |
| `connectedSessions` | `int` | Cuántos dispositivos tienen sesión válida ahora (ej. 1) |

**Reglas de negocio esperadas**

- Al `POST /api/v1/auth/login` con `deviceId` (UUID), ese dispositivo cuenta en `connectedSessions`.
- Si el mismo `deviceId` vuelve a iniciar sesión, **no** debe sumar otro cupo (rotar/reemplazar tokens del mismo dispositivo).
- Al `POST /api/v1/auth/logout` (o revocar la familia de refresh de ese dispositivo), debe bajar el contador.
- Con el celular logueado y sin otros equipos: típico `1 / 3`.
- Si hay 3 sesiones activas en 3 `deviceId` distintos: `3 / 3` y un 4.º login debe rechazarse (código claro, p. ej. `DEVICE_LIMIT_REACHED` o mensaje de validación/negocio acordado).

### 2) Recomendado — `GET /api/v1/account/subscription`

Si también se enriquecen ahí, usar nombres de **dispositivos**, no de streams:

```json
{
  "maxDevices": 3,
  "activeDevices": 1,
  "maxConnections": 10,
  "activeConnections": 0,
  "source": "live"
}
```

| Campo | Uso en app |
|---|---|
| `maxDevices` / `activeDevices` | Contador del perfil (dispositivos con sesión) |
| `maxConnections` / `activeConnections` | Solo streams XUI; **no** se muestran como `x / y` del perfil |

### 3) Opcional (siguiente fase)

- `GET /api/v1/account/devices` o `GET /api/v1/devices`: listar sesiones (`deviceId`, nombre, último acceso) para que el usuario pueda cerrar una remota.
- Hoy `GET /api/v1/devices` responde 401 (existe ruta); falta contrato + conteo alineado con `/me`.

## Ejemplo de respuesta mínima que desbloquea la UI

`GET /api/v1/auth/me` → HTTP 200:

```json
{
  "id": "aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee",
  "username": "prueba.linea",
  "role": "CUSTOMER",
  "mfaEnabled": false,
  "displayName": "Cliente Prueba",
  "accountStatus": "ACTIVE",
  "expiresAt": "2026-12-31T23:59:59.000Z",
  "maxDevices": 3,
  "connectedSessions": 1
}
```

La app pintará: **`1 / 3`**.

## Criterio de aceptación

1. Usuario logueado solo en el móvil de prueba → Perfil muestra `1 / 3` (o el máximo real del plan), no «No disponible».
2. Login en un 2.º dispositivo distinto → `2 / 3`.
3. Logout en uno → baja el numerador.
4. Los campos `active_cons` / `activeConnections` de streaming **no** cambian el `x / y` del perfil.

## Contacto app

Cliente: `appcotasiptv` — lee `maxDevices` + `connectedSessions` desde `/auth/me` (y `maxDevices` + `activeDevices` desde `/account/subscription` si vienen).

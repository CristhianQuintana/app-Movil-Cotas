# Informe general de conectividad e integración

**Fecha:** 23 de octubre de 2026  
**Alcance:** todas las plataformas cliente de COTAS PERU S.A.C.  
**Fuente:** coordinación multiplataforma (servidor `sistema-multiplataforma`)

Este archivo conserva el informe corporativo. La adopción concreta de la **app móvil Flutter** está en la sección 11.

---

## 1. Arquitectura central

Todas las aplicaciones deben comunicarse con el backend NestJS de COTAS PERU S.A.C. para autenticación, sesiones, catálogo y operaciones autorizadas.

**Servidor**

- Hostname: `sistema-multiplataforma`
- IP privada: `10.10.0.31`
- Contenedor backend: `backend-backend-1`
- Puerto publicado: `3100`, redirigido al puerto interno `3000`
- Prefijo de API: `/api/v1`

**Base de datos**

- PostgreSQL en el contenedor `backend-postgres-1`
- Base: `cotas_dev`
- Usuario: `cotas`
- Puerto del host: `127.0.0.1:5436`

Las aplicaciones cliente no deben conectarse directamente a PostgreSQL. El backend administra las consultas, las credenciales internas, la integración con XUI y las reglas de negocio.

### Nota para la app móvil

En Flutter, `API_BASE_URL` es **solo el origen**, sin `/api/v1`:

| Uso | Valor |
|---|---|
| Correcto en `--dart-define` | `http://10.10.0.31:3100` |
| Incorrecto (la app lo rechaza) | `http://10.10.0.31:3100/api/v1` |

El cliente concatena `/api/v1/...` en cada llamada. El informe corporativo a veces escribe la “API base” con el prefijo; en esta app ese prefijo **no** va en la URL de configuración.

---

## 2. Conectividad confirmada (corporativa)

Desde una computadora Windows de la empresa:

- `Test-NetConnection 10.10.0.31 -Port 3100` → `TcpTestSucceeded: True`
- `GET /api/v1/auth/me` sin sesión → `401 UNAUTHORIZED` (ruta accesible y protegida)

Eso no sustituye la prueba desde el emulador o el celular. Cada dispositivo debe verificar su propia red.

---

## 3. Rutas de API identificadas

Todas con prefijo `/api/v1`. Antes de integrar, verificar método, DTO, auth y permisos en OpenAPI / código del backend. No inventar contratos.

**Autenticación y sesiones:** `POST /auth/login`, `POST /auth/refresh`, `POST /auth/logout`, `GET /auth/me`

**Catálogo:** live categories/streams/epg; vod categories/streams/detalle; series categories/listado/detalle/seasons/episodes

**Reproducción:** `POST /playback/authorizations`

**Salud:** `GET /health/live`, `GET /health/ready`, `GET /health/dependencies`

La app móvil de clientes **no** usa `/health/dependencies` (rol operador + sonda XUI). Ver DEC-MOV-01.

---

## 4–7. Requisitos corporativos (resumen)

Configurar URL por entorno, cliente HTTP centralizado, login real, sesión/refresh, perfil, catálogo, playback autorizado, errores de red/sesión, sin secretos en código, evidencias de prueba. Clientes finales sin privilegios admin. XUI y PostgreSQL solo detrás del backend. HTTP a `10.10.0.31:3100` solo para pruebas internas hasta HTTPS.

---

## 8. Pruebas de aceptación — estado app móvil Flutter

| Criterio | Estado (23/10/2026) |
|---|---|
| Alcanzar el servidor desde el entorno de ejecución | Host Windows: sí (`127.0.0.1` y `10.10.0.31`). Emulador/celular: pendiente |
| Endpoint de salud | Sí: `live` y `ready` OK en ambos orígenes |
| Login con cuenta de prueba | Sí en host (línea XUI de cliente; credenciales fuera del repo) |
| Errores de autenticación | Cubierto en pruebas unitarias/widget; 401 real de login inválido pendiente de evidencia aparte |
| Perfil y sesión según contrato | Sí: `me` → `CUSTOMER`; refresh rotativo; logout 204 |
| Catálogo desde la API | Sí en código y pruebas de host (fase 2). Emulador pendiente de evidencia |
| Reproducción con autorización | Sí en código (fase 3). Evidencia en emulador/dispositivo pendiente |
| Pérdida y recuperación de red | Parcial (timeouts/reintento GET); prueba de dispositivo pendiente — fase 4 |
| Sin exponer credenciales ni secretos | Sí en código; `secret_scan_test` en verde |
| Documentar errores y resultados | Sí en informe de pruebas §10–12 |

---

## 9. Entregables — estado app móvil

| Entregable | Estado |
|---|---|
| App configurada para pruebas | Sí (`APP_ENV` + `API_BASE_URL`) |
| Código sin secretos | Sí |
| Lista de endpoints usados | Fase 1: health + auth (sección 11 abajo). Catálogo/playback: pendientes |
| Evidencia de conectividad desde dispositivo objetivo | Host sí; teléfono/emulador pendiente |
| Evidencia de login | Host sí (informe de pruebas §12) |
| Evidencia de catálogo | Host sí; emulador/celular pendiente |
| Evidencia de reproducción | Pendiente fase 3 |
| Incidencias y pendientes | Plan de 5 fases; HTTPS de producción pendiente |
| Instrucciones de ejecución | `README.md` |

---

## 10. Criterio de finalización (corporativo)

Una plataforma está lista para pruebas integrales cuando se conecta desde el **dispositivo objetivo**, autentica, obtiene datos autorizados y ejecuta las funciones previstas sin secretos internos.

La app móvil Flutter **no** declara esa finalización todavía: falta dispositivo, catálogo y reproducción.

---

## 11. Adopción en la app móvil

| Tema | Decisión / estado |
|---|---|
| Origen de pruebas internas | `http://10.10.0.31:3100` con `APP_ENV=development` |
| Origen local | `http://127.0.0.1:3100` (default desarrollo) |
| PostgreSQL | Nunca desde el cliente |
| `/health/dependencies` | No se llama |
| Panel admin / MFA operador | Fuera de alcance del cliente |
| Siguiente trabajo | Fase 2 catálogo contra OpenAPI real |

Comando típico contra el servidor interno:

```text
flutter run --dart-define=APP_ENV=development --dart-define=API_BASE_URL=http://10.10.0.31:3100
```

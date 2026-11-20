# Decisiones de la app móvil

**Fecha:** 22 de octubre de 2026  
**Alcance:** fase 1. Cada decisión se puede revisar si el contrato o el riesgo cambian.

| ID | Decisión | Motivo | Consecuencia |
|---|---|---|---|
| DEC-MOV-01 | La app no se conecta a PostgreSQL. La comprobación de base es `GET /api/v1/health/ready`. | El informe de conexión y el backend ya definen esa frontera. `ready` ejecuta `SELECT` vía Prisma y no llama a XUI. | Si `ready` responde 503 `DEPENDENCY_UNAVAILABLE`, la UI dice que la base no está disponible. `/health/dependencies` no se usa: exige rol operador y sonda XUI. |
| DEC-MOV-02 | Cliente HTTP con el paquete `http`. Sin Dio, Riverpod ni Bloc. | El contexto pide no sumar librerías de estado por defecto. El contrato de la fase 1 es pequeño. | El estado de conexión y sesión vive en `ChangeNotifier`. Si el catálogo lo exige, se vuelve a evaluar. |
| DEC-MOV-03 | Access token y refresh token en `flutter_secure_storage` 11. Android con AES-GCM y llavero del sistema. iOS con `unlocked_this_device` y sin sincronizar a iCloud. | No se guardan tokens en preferencias en claro. No se exige biometría porque el producto no la pidió y dejaría fuera dispositivos sin sensor. | Hace falta Android API 23 o superior. Esta entrega fija API 24. `allowBackup` queda en falso. |
| DEC-MOV-04 | La contraseña solo viaja en el cuerpo de `POST /api/v1/auth/login` y no se persiste. | HU-MOV-011 y las medidas de seguridad. | El cierre de sesión borra el almacén local aunque el backend no responda. |
| DEC-MOV-05 | Una respuesta `mfa_enrollment_required` no guarda el `enrollmentToken` y se presenta como credenciales inválidas. | El backend reserva el MFA a operador y administrador. La app de clientes no lo implementa. Un mensaje distinto revelaría el tipo de cuenta. | Un operador sin TOTP no entra por esta app. Un operador que ya tiene MFA y no envía el código recibe 401 del backend, con el mismo mensaje genérico. |
| DEC-MOV-06 | El refresh es de un solo vuelo. Si la renovación falla por red, 401 o cuerpo inválido, se borra la sesión local. | Reutilizar un refresh ya rotado revoca la familia completa en el servidor. | Ante una duda, la persona vuelve a iniciar sesión. No se reintenta el refresh con el token viejo. |
| DEC-MOV-07 | HTTP solo en `APP_ENV=development` y solo hacia loopback (`localhost`, `127.0.0.1`, `::1`, `10.0.2.2`), IPv4 privada (RFC1918) o `10.10.0.31`. Staging y producción exigen HTTPS. | Reporte backend del 23/10/2026: Compose no termina TLS; el servidor de pruebas es `http://10.10.0.31:3100` y el teléfono puede usar la IP LAN del PC. | El manifiesto de **debug** permite cleartext. Release sigue sin cleartext. Cuando exista Nginx+TLS, se revoca este permiso de LAN. |
| DEC-MOV-08 | Identificador provisional `com.cotasperu.iptv` y nombre visible `COTAS IPTV`. | `com.example` no sirve para una build de la empresa. El mockup dice «COTAS Play»; el producto documentado es el cliente IPTV. | La cuenta de tienda puede cambiar el id antes de la fase 5. |
| DEC-MOV-09 | El reproductor y el catálogo visual completo esperan a las fases 2 y 3. | El objetivo de esta entrega es la conexión y la sesión, con contrato real. | La pantalla de la fase 1 usa colores y logo del mockup, no el home de películas de ejemplo. |
| DEC-MOV-10 | Los mensajes de error visibles salen de una lista fija de códigos. El cuerpo crudo no se muestra. | El filtro del backend ya publica mensajes genéricos, y un proxy podría devolver otra cosa. | El `correlationId` solo se muestra si es un UUID, para soporte. |
| DEC-MOV-11 | Access TTL por defecto 900 s; refresh 7 días; rotación obligatoria; 429 `RATE_LIMITED` con mensaje fijo. | Confirmado en el reporte de conexión backend (commit `231759c`, OpenAPI 0.1.0). | La app ya reemplaza ambos tokens en cada refresh y no reutiliza el anterior. |
| DEC-MOV-12 | Reproductor: `video_player` (HLS + progressive). | Contrato real: live `.m3u8`, vod/series con extensión XUI; entrega `direct`. | Sin DRM/PiP/subtítulos hasta nueva decisión. URL solo en memoria. |
| DEC-MOV-13 | Shell autenticado con `Navigator` propio; al logout se limpia catálogo y playback. | Evitar que el reproductor quede accesible tras cerrar sesión. | El stack del player se descarta con el `ValueKey` del usuario. |
| DEC-MOV-14 | Onboarding de 3 pasos (bienvenida → cuenta XUI existente → soporte) antes del catálogo; flag `onboarding.completed` en almacén seguro. | Especificación UX 1.0 (27/10/2026). Vinculación de cuenta existente es provisional. | Sin correo inventado; sin URLs legales inventadas. Sin sesión siempre se muestran los 3 pasos (ingreso en paso 2); tras logout se reinicia el flujo. Detalle en `fase_02c_onboarding.md`. |

## Piso técnico provisional

| Plataforma | Mínimo de esta entrega | Pendiente |
|---|---|---|
| Android | API 24 | Confirmación de producto y de dispositivos reales |
| iOS | 15.0, ya fijado por el proyecto Flutter | Igual |
| Flutter | SDK Dart `^3.13.3` del `pubspec.yaml` | Versión de distribución en la fase 5 |

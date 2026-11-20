# Conexión con el backend y la base de datos — App móvil COTAS

**Estado:** contrato OpenAPI 0.1.0 implementado en el cliente. La llamada a una API en ejecución sigue pendiente.  
**Versión:** 1.1

## 1. Principio de conexión

La app Flutter se comunica exclusivamente con la API central COTAS mediante REST/JSON sobre HTTPS. No se conecta directamente a PostgreSQL, XUI, Astra ni VOD.

```mermaid
flowchart LR
  APP[Flutter Android / iOS] -->|HTTPS REST JSON| API[NestJS API COTAS]
  API --> AUTH[Autenticación / autorización]
  API --> ORM[Prisma u ORM adoptado]
  ORM --> DB[(PostgreSQL)]
  API --> IPTV[XUI / Astra / VOD]
  API --> RESP[Respuesta de catálogo / reproducción]
  RESP --> APP
```

El diagrama es conceptual y debe validarse con la arquitectura real.

## 2. Responsabilidades

### Aplicación móvil
- Mostrar pantallas y estados de UI.
- Invocar endpoints documentados.
- Mantener configuración de URL base por entorno.
- Gestionar la sesión según el contrato acordado.
- Validar entradas de interfaz para mejorar la experiencia, sin sustituir validación backend.
- Coordinar el reproductor y liberar recursos.
- No incluir secretos de infraestructura.

### Backend NestJS
- Autenticar al usuario y aplicar autorización en cada endpoint.
- Validar datos, plan y permisos de contenido.
- Entregar catálogo y datos/autorización de reproducción.
- Encapsular las integraciones internas.
- Aplicar límites, auditoría y tratamiento uniforme de errores.
- Mantener credenciales internas fuera de los clientes.

### PostgreSQL
- Accesible desde servicios backend autorizados únicamente.
- No exponer credenciales o conexión a la app.
- Mantener control de acceso, backups y restauración dentro de la responsabilidad de infraestructura/backend.

## 3. Contrato de API requerido

Antes de implementar una funcionalidad, el equipo backend debe proporcionar:

- URL base y versión de API.
- Endpoint y método HTTP.
- DTO de solicitud/respuesta.
- Mecanismo de autenticación, expiración, renovación y revocación.
- Códigos HTTP y formato de errores.
- Reglas de autorización y límites de uso.
- Paginación y filtros disponibles.
- Contrato de reproducción: URL/ticket, caducidad, protocolo, headers necesarios y restricciones.
- Entorno y cuenta de pruebas autorizada.

No inventar rutas, campos ni reglas hasta recibir el contrato.

## 4. Autenticación y sesión

1. Enviar credenciales al endpoint de login por HTTPS.
2. Procesar la respuesta conforme al contrato real.
3. Persistir únicamente los datos de sesión estrictamente necesarios.
4. Enviar la credencial de sesión en el formato definido por la API.
5. Ante sesión expirada o revocada, limpiar el estado protegido y aplicar renovación/login según política.
6. Al cerrar sesión, limpiar datos locales y solicitar invalidación al backend cuando el mecanismo lo permita.

La elección de tokens, refresh tokens y almacenamiento debe documentarse. No guardar contraseñas ni tokens en texto claro en preferencias comunes. Evaluar almacenamiento seguro compatible con Android e iOS. No asumir que un paquete de almacenamiento resuelve por sí solo la seguridad de la sesión.

## 5. Configuración por entorno

| Elemento | Desarrollo/pruebas | Producción |
|---|---|---|
| URL API | Host de pruebas autorizado | Host de producción aprobado |
| Cuenta | Cuenta de prueba con permisos mínimos | Cuenta real del usuario |
| Logs | Diagnóstico saneado | Sin secretos; nivel restringido |
| Secretos internos | No deben existir en el cliente | No deben existir en el cliente |
| Certificados | TLS válido según entorno | TLS válido y renovado |

Los valores empaquetados en una app pueden extraerse. Los mecanismos `--dart-define`, flavors u otros sirven para separar configuración, no para ocultar secretos.

## 6. Reglas de comunicación

- HTTPS obligatorio en producción.
- No desactivar validación TLS.
- No degradar automáticamente a HTTP.
- Configurar timeout y errores de red.
- No colocar tokens ni credenciales en URLs.
- Evitar registrar cabeceras de autorización o respuestas sensibles.
- Validar estructura y tamaños de respuestas.
- Limitar reintentos para evitar bucles y duplicaciones.
- No asumir que CORS aplica a una app móvil nativa del mismo modo que a un navegador; mantener la API protegida por autenticación/autorización y políticas de red apropiadas.

## 7. Acceso a base de datos

La app no necesita saber host, puerto, usuario ni contraseña de PostgreSQL. El backend accede a la base de datos mediante la capa aprobada, por ejemplo Prisma si se mantiene en el stack.

- No incluir cadenas de conexión en `lib/`, assets, configuración ni archivos nativos.
- No abrir PostgreSQL a Internet para permitir el funcionamiento de la app.
- Aplicar mínimo privilegio a la cuenta de base de datos.
- Usar secretos separados por entorno.
- Registrar cambios administrativos o de negocio relevantes en el backend según política.

## 8. Pruebas de integración

- Login válido e inválido.
- Endpoint protegido sin sesión.
- Sesión expirada y cierre de sesión.
- Catálogo vacío, paginado, error HTTP y respuesta malformada.
- Rechazo de contenido no autorizado.
- Solicitud de reproducción con respuesta válida y no válida.
- Pérdida de red y timeout.
- Verificación de que no hay tráfico directo a PostgreSQL/XUI/Astra/VOD desde el dispositivo.
- Inspección de logs y artefactos para descartar secretos.

## 9. Pendientes

Confirmado para la fase 1, contra `Backend Cotas/backend/openapi/openapi.json` versión `0.1.0`:

- Salud: `GET /api/v1/health/live` y `GET /api/v1/health/ready`.
- Identidad: `POST /api/v1/auth/login`, `POST /api/v1/auth/refresh`, `POST /api/v1/auth/logout` y `GET /api/v1/auth/me`.
- El ingreso del cliente es usuario y contraseña de la línea. La respuesta autenticada trae `accessToken`, `refreshToken`, `expiresIn` y `tokenType` `Bearer`.
- `GET /api/v1/health/ready` es la única comprobación de PostgreSQL que usa la app. Un 503 `DEPENDENCY_UNAVAILABLE` significa que la base no está disponible. La app no llama a `/api/v1/health/dependencies`.

El reporte del backend del 23 de octubre de 2026 está en `Document/01_Analisis/Reporte de conexión backend.md` (OpenAPI 0.1.0, commit `231759c`). El informe general multiplataforma (servidor `10.10.0.31`, checklist de aceptación) está en `Document/01_Analisis/Informe general de conectividad.md`.

Confirmado además: access TTL 900 s, refresh 7 días con rotación y revocación de familia ante reutilización, logout 204, rate limit 10/min en login/refresh (`RATE_LIMITED`), servidor de pruebas previsto en `http://10.10.0.31:3100` (HTTP hasta Nginx+TLS).

El 23 de octubre de 2026 hubo humo real: `live`/`ready` OK en `127.0.0.1:3100` y `10.10.0.31:3100`; login de cliente → `CUSTOMER` → logout 204 (detalle en `Document/03_Testing/Informe de pruebas.md` §12). Las credenciales no se documentan en el repositorio.

Sigue pendiente: URL pública HTTPS de producción, corrida de la app Flutter en emulador/celular, catálogo y autorización de reproducción.

## 10. Implementación de la fase 1

La app resuelve `APP_ENV` y `API_BASE_URL` con `--dart-define`. Fuera de desarrollo la URL es obligatoria y tiene que ser HTTPS, sin usuario, consulta, fragmento ni el prefijo `/api/v1`. En desarrollo, HTTP solo se acepta hacia `localhost`, `127.0.0.1`, `::1` o `10.0.2.2`. El origen por defecto de desarrollo es `http://127.0.0.1:3100`.

El cliente HTTP no sigue redirecciones, no pone credenciales en la consulta, limita el cuerpo a 1 MB y reintenta una sola vez un GET que falla por red o por tiempo. El tiempo de conexión es 8 segundos y el de recepción 15. Un fallo de certificado se trata como error TLS; no hay bajada a HTTP.

La sesión guarda access token, refresh token, vencimiento y tipo `Bearer` en el almacén seguro de la plataforma. La contraseña no se guarda. Una respuesta `mfa_enrollment_required` se descarta y se muestra el mismo mensaje que unas credenciales inválidas. El refresh va de a uno. Si falla, se borra la sesión local. El cierre de sesión también borra el almacén local cuando el backend no confirma la revocación.

Los mensajes visibles salen de una lista fija de códigos. El cuerpo crudo de un error no se muestra. El identificador de correlación solo se enseña si es un UUID, que es el único formato que el backend acepta en `x-correlation-id`.

Las decisiones están en `Document/planificación/decisiones.md`. La evidencia de pruebas está en `Document/planificación/fase_01_conexion.md` y en `Document/03_Testing/Informe de pruebas.md`.

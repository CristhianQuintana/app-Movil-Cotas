# Plan de desarrollo — App móvil COTAS IPTV

**Organización:** COTAS PERU S.A.C.  
**Producto:** cliente móvil IPTV (Android e iOS)  
**Fecha:** 22 de octubre de 2026  
**Estado:** plan de trabajo de la app. Fases 1–4 implementadas en host (`fase_01` … `fase_04_resiliencia.md`). Fase 5 = dispositivo real y producción.

El nombre de esta carpeta es `planificación`. El plan tiene cinco fases. La última deja el sistema listo para instalarlo en un celular real y usarlo contra el entorno de producción aprobado.

## 1. Qué se construye

Un cliente Flutter para que el cliente de COTAS inicie sesión, consulte el catálogo que le autoriza el backend y reproduzca ese contenido. La única puerta de negocio es la API central NestJS, por REST/JSON. PostgreSQL, XUI, Astra y VOD quedan detrás de esa API.

La base de datos ya existe en el servidor y está descrita en `Document/02_Design/base de datos/base de datos backend.md`. La app no abre PostgreSQL. Comprueba la base preguntando a la API (`GET /api/v1/health/ready`), que ejecuta la verificación en el backend.

## 2. Reglas de este plan

1. No se inventan rutas ni campos. El contrato de referencia es `Backend Cotas/backend/openapi/openapi.json`, versión de API `0.1.0`, prefijo `/api/v1`.
2. No hay secretos de infraestructura en el cliente, ni cadenas de conexión, ni credenciales de XUI.
3. La contraseña no se guarda. Los tokens de sesión van al almacenamiento seguro de la plataforma.
4. Producción solo por HTTPS. No se desactiva la validación TLS ni se degrada a HTTP.
5. Una fase no se cierra con código sin `dart format`, `flutter analyze` y `flutter test`.
6. Lo que se agrega o se cambia se documenta en el informe que le corresponde.
7. Casting, descargas, favoritos, historial, perfil avanzado, pagos, control parental y panel administrativo siguen fuera del alcance salvo aprobación.

## 3. Punto de partida

El repositorio móvil era el contador de ejemplo de Flutter. El backend vecino ya expone salud, identidad, catálogo y autorización de reproducción. El ingreso del cliente es el usuario y la contraseña de la línea XUI. Un cliente recibe `accessToken` y `refreshToken`. El refresh se rota en cada uso: reutilizar el anterior revoca la familia. La app de clientes no implementa el alta MFA de operadores.

La URL pública de producción todavía no está confirmada. `api.cotasperu.com` sigue siendo solo un ejemplo del informe maestro. Hasta que infraestructura la confirme, la app exige `API_BASE_URL` fuera de desarrollo y, en desarrollo, solo acepta HTTP hacia el bucle local documentado del backend (`127.0.0.1:3100`, `localhost` o `10.0.2.2` en el emulador).

## 4. Fases

### Fase 1 — Conexión con la API y la base de datos

**Objetivo.** Dejar la app capaz de alcanzar la API por HTTPS, comprobar que PostgreSQL responde a través del backend e iniciar, renovar y cerrar sesión sin guardar la contraseña.

**Incluye**

- Arquitectura por capas: presentación, aplicación, acceso a la API y almacenamiento de sesión.
- Configuración por entorno con `--dart-define` (`APP_ENV`, `API_BASE_URL`).
- Cliente HTTP con tiempo de espera, un reintento solo en GET de red, tope de tamaño, sin seguir redirecciones y sin credenciales en la URL.
- `GET /api/v1/health/live` y `GET /api/v1/health/ready`.
- `POST /api/v1/auth/login`, `POST /api/v1/auth/refresh`, `POST /api/v1/auth/logout` y `GET /api/v1/auth/me`.
- Almacenamiento de access y refresh en el llavero / almacén cifrado. Una sola renovación en vuelo.
- Pantalla inicial con el logo de COTAS, estado de API, estado de base de datos, ingreso y cierre de sesión.
- Ajustes nativos mínimos: Internet, sin backup de la app, claro de red solo en debug y solo a hosts locales, ATS de iOS intacto salvo red local.
- Pruebas automatizadas de configuración, contrato, sesión, redacción de logs y ausencia de secretos.

**Entregables.** Código de la fase, pruebas en verde, decisiones en `decisiones.md`, detalle en `fase_01_conexion.md`, y actualización de conexión, pruebas y medidas de seguridad.

**Criterio de cierre.** `dart format` sin cambios pendientes, `flutter analyze` sin issues y `flutter test` en verde. La prueba en un celular físico queda para la fase 5; esta fase no la declara hecha.

**Estado el 23 de octubre de 2026.** Criterio de código cumplido (`dart format`, `flutter analyze`, 23 pruebas). Humo real de salud y login contra `127.0.0.1:3100` y `10.10.0.31:3100` (ver informe de pruebas §12 e `Informe general de conectividad.md`). El celular físico sigue en la fase 5.

**No incluye.** Catálogo, reproductor, publicación en tiendas.

### Fase 2 — Catálogo autorizado

**Objetivo.** Mostrar canales en vivo, películas y series que devuelve la API para la línea que inició sesión.

**Incluye**

- Categorías, listados paginados y búsqueda con los query `page`, `limit`, `categoryId` y `search` del OpenAPI.
- Detalle de película, serie, temporadas, episodios y EPG del canal cuando el endpoint exista.
- Estados de carga, vacío, error y reintento.
- Interfaz oscura inspirada en `Document/02_Design/mockups/diseño.md`, sin copiar datos de muestra como si fueran el catálogo real.
- La UI no decide permisos: solo muestra lo que responde el backend.

**Entregables.** Módulo de catálogo, pruebas de mapeo y de estados de pantalla, casos MOV-007 a MOV-010 actualizados en el informe de pruebas.

**Criterio de cierre.** Listados y detalle contra la API de pruebas, o bloqueo documentado si esa API no está alcanzable. No se fabrican canales para dar la fase por buena.

**Estado el 23 de octubre de 2026.** Código de catálogo listo: tabs Canales/Películas/Series, categorías, búsqueda y paginación. Pruebas de host en verde. Evidencia visual en emulador pendiente de la corrida del desarrollador.

### Fase 2c — Onboarding (bienvenida, cuenta, soporte)

**Objetivo.** Flujo inicial de tres pantallas según la especificación funcional/UX 1.0, con assets oficiales y login vía API COTAS.

**Estado el 28 de octubre de 2026.** Implementado: progreso compartido, validaciones locales, términos obligatorios, soporte (WhatsApp/llamada; correo oculto), persistencia del onboarding, icono de app. Pruebas ONB en verde. Pendientes de producto listados en `fase_02c_onboarding.md`.

### Fase 3 — Reproducción autorizada

**Objetivo.** Pedir la autorización al backend y reproducir el recurso compatible en Android e iOS.

**Incluye**

- `POST /api/v1/playback/authorizations` con `contentType` `live`, `vod` o `series`, y `seriesId` cuando el contrato lo exige.
- Reproductor elegido después de una prueba técnica del protocolo real. No se promete DRM, subtítulos ni segundo plano hasta verificarlos.
- La reproducción empieza solo con una respuesta válida. Una URL firmada no se guarda ni se escribe en logs.
- Salida del reproductor liberando el stream. Error controlado si el contenido se rechaza o se cae la red.

**Entregables.** Módulo de reproducción, decisión del plugin, pruebas de autorización y de ciclo de vida, matriz de protocolo/códec con lo realmente probado.

**Criterio de cierre.** Un contenido autorizado reproduce en al menos un dispositivo o emulador por plataforma disponible, y el rechazo del backend no abre el reproductor.

**Estado el 26 de octubre de 2026.** Módulo de playback listo: authorize → `video_player`, series con episodios, rechazo sin abrir stream, URL no logueada. Evidencia de reproducción continua en emulador/dispositivo = fase 5. Detalle en `fase_03_reproduccion.md`.

### Fase 4 — Resiliencia, seguridad y experiencia

**Objetivo.** Cerrar los fallos previsibles y los controles de la app antes de llevarla a un celular de uso real.

**Incluye**

- Sesión expirada o revocada, sin bucles de refresh y sin contenido protegido al volver atrás.
- Pérdida de red, timeouts y respuestas malformadas en catálogo y reproductor.
- Revisión de permisos Android/iOS, de dependencias y de logs.
- Accesibilidad básica: contraste del tema oscuro, etiquetas y foco.
- Interrupciones del sistema según el alcance de reproducción ya probado.
- Ampliar el informe de pruebas y las medidas de seguridad con lo que se agregue.

**Entregables.** Correcciones, pruebas de regresión y lista de riesgos residuales. Ningún ítem de producción se marca cumplido solo por existir el control en código.

**Criterio de cierre.** Los casos de seguridad automatizables están ejecutados. Los que exigen tráfico real, APK/IPA o dispositivo quedan explícitamente bloqueados o aprobados con evidencia.

**Estado el 26 de octubre de 2026.** Controles de sesión/navegación/red/logs/accesibilidad aplicados. Riesgos residuales (iOS HTTP streams, dispositivo, APK) listados en `fase_04_resiliencia.md`. No se marca producción.

### Fase 5 — Lista para un celular real y para producción

**Objetivo.** Instalar la versión validada en un teléfono Android y en un iPhone, contra el entorno que COTAS apruebe, y dejar el procedimiento de salida.

**Incluye**

- URL de producción HTTPS confirmada por infraestructura.
- Versiones mínimas definitivas. El piso técnico de esta entrega es Android API 24 e iOS 15, todavía pendiente de aprobación de producto.
- Identificador provisional `com.cotasperu.iptv`, sujeto a la cuenta de tienda.
- Firma fuera del repositorio, canal de prueba y luego el canal de producción que COTAS defina.
- Humo en dispositivo: instalación, login, catálogo, reproducción, cierre de sesión, avión y reapertura.
- Inspección del artefacto para descartar secretos.
- Checklist de `Medidas de seguridad.md` e `Informe de despliegue.md` con evidencia, responsable y commit.
- Plan de retirada: pausar la distribución y publicar una versión nueva. El backend mantiene la compatibilidad o rechaza versiones inseguras según la política que se apruebe.

**Entregables.** Builds firmados, matriz de dispositivos, acta de humo y riesgos residuales aceptados.

**Criterio de cierre.** Una persona puede instalar la app en un celular real, entrar con una línea autorizada y ver un contenido permitido. Si falta el dominio, el certificado, la cuenta de tienda o un dispositivo, la fase permanece abierta y no se declara producción.

## 5. Trazabilidad

| Fase | Requisitos e historias | Pruebas que desbloquea |
|---|---|---|
| 1 | RF-MOV-001, RF-MOV-002, RF-MOV-003, RF-MOV-015, RF-MOV-016, RF-MOV-019; HU-MOV-001, HU-MOV-002, HU-MOV-003, HU-MOV-011 | MOV-001 a MOV-006 y MOV-018 en la parte de sesión; SEC-MOV-001, SEC-MOV-006, SEC-MOV-009 y SEC-MOV-010 a nivel de código |
| 2 | RF-MOV-004 a RF-MOV-010; HU-MOV-004 a HU-MOV-007 y HU-MOV-012 | MOV-007 a MOV-010 y MOV-016 |
| 3 | RF-MOV-011 a RF-MOV-014; HU-MOV-008 y HU-MOV-009 | MOV-011 a MOV-015 |
| 4 | RF-MOV-017; HU-MOV-010 y el resto de estados | SEC-MOV-002 a SEC-MOV-005, SEC-MOV-007, SEC-MOV-008; AND-MOV e IOS-MOV de permisos |
| 5 | RF-MOV-020; RNF de distribución | AND-MOV-001, AND-MOV-005, IOS-MOV-001, IOS-MOV-005, REL-001 a REL-010 |

## 6. Fuera de este plan

TV, Tizen, panel web, cambios de esquema PostgreSQL, Redis, CDN y cualquier llamada directa a XUI o a la base. Esos temas viven en el informe maestro y en el backend.

## 7. Cierre de una fase

Una fase se cierra cuando sus entregables están en el repositorio, las pruebas de esa fase pasaron o el bloqueo está escrito, y los documentos de análisis, pruebas, seguridad o despliegue quedaron alineados con lo que el código hace de verdad.

# Informe de historias de usuario

**Objetivo:** recuperar las historias originales de la V1 y contrastarlas con el código. No se redactan historias nuevas como si fueran originales.  
**Fecha:** 23 de noviembre de 2026.

## Fuente

Única fuente con historias en formato «Como…, quiero…, para…»:

`Document/01_Analisis/Historias de usuario.md` (versión 1.0 del documento, actor «cliente autenticado», plataformas Android e iOS, estado del documento: «historias propuestas»).

Se revisaron también `Document/01_Analisis/Requerimientos funcionales.md`, `Document/planificación/plan_de_desarrollo.md` y `Document/planificación/decisiones.md`. Esas fuentes citan los mismos IDs HU-MOV-001 a HU-MOV-012. No aparece otra lista de historias.

Funciones posteriores (Google, STREAM CODE, descargas, dispositivos, recordatorios) **no tienen historia original** en esa fuente. Se describen en [alcance](../01-general/alcance-v1.md) como comportamiento del código, no como HU inventadas.

## Historias originales

Prioridad: el documento de historias no asigna prioridad por HU. La prioridad de la tabla siguiente sale del RF relacionado en `Requerimientos funcionales.md`. Si no hay RF único, se indica así.

### HU-MOV-001 — Iniciar sesión

- **Módulo:** Acceso. **Actor:** cliente de COTAS. **Prioridad:** Alta (RF-MOV-001).
- **Historia:** Como cliente de COTAS, quiero iniciar sesión con mis credenciales, para acceder al catálogo autorizado.
- **Criterios originales:** credenciales válidas dan acceso; inválidas muestran error genérico; no se guarda ni se registra la contraseña; hay carga y fallo; si la API no está, se informa sin bloquear.
- **Estado real:** Implementada para cuenta (correo) y, además, registro y Google, que no estaban en el texto original.
- **Evidencia:** `lib/features/session/presentation/cotas_account_login_page.dart`, `AuthRepository.login`, `AuthApi.login`. Prueba existente: `test/widget_test.dart`, `test/google_sign_in_flow_test.dart`. No ejecutada en esta auditoría.

### HU-MOV-002 — Cerrar sesión

- **Módulo:** Acceso. **Prioridad:** Alta (RF-MOV-002).
- **Historia:** Como cliente, quiero cerrar sesión, para impedir que otra persona use mi cuenta en el dispositivo.
- **Criterios originales:** limpia estado local; pide invalidación al backend si el mecanismo existe; las vistas protegidas dejan de estar accesibles; atrás no recupera contenido protegido.
- **Estado real:** Implementada para la cuenta (`SessionController.logout`, `POST /api/v1/auth/logout`). En STREAM CODE, «Salir» no cierra la cuenta: solo deja el selector y conserva el servidor. «Desconectar servicio» borra ese servidor de la lista. En LOGIN, «Salir» vuelve al selector sin borrar la línea; «Desvincular» borra la línea.
- **Evidencia:** `lib/features/session/application/session_controller.dart`, `lib/features/account/presentation/account_sheet.dart`, `IptvConnectionController.leaveXtream`, `leaveToSelector`, `unlinkXtream`, `disconnect`.

### HU-MOV-003 — Manejar sesión expirada

- **Módulo:** Acceso. **Prioridad:** Alta (RF-MOV-003).
- **Historia:** Como cliente, quiero que la app detecte una sesión expirada, para autenticarme de nuevo de forma segura.
- **Criterios originales:** reconocer el estado del contrato; limpiar o renovar; sin bucles; sin contenido protegido tras expirar.
- **Estado real:** Implementada la renovación con `POST /api/v1/auth/refresh` en `ApiClient` ante 401. El detalle de todos los códigos del contrato: ver `lib/core/error/app_failure.dart`. Prueba de cliente: `test/api_client_test.dart` (existente, no ejecutada aquí).
- **Observación:** no se reprodujo en dispositivo una expiración real durante esta auditoría.

### HU-MOV-004 — Explorar canales en vivo

- **Módulo:** Catálogo. **Prioridad:** Alta (RF-MOV-006).
- **Historia:** Como cliente, quiero consultar los canales disponibles, para elegir un canal autorizado.
- **Estado real:** Implementada en LOGIN (`CatalogHomePage`, `GET /api/v1/catalog/live/streams`) y en STREAM CODE (`XtreamHomePage`, acción `get_live_streams`).
- **Evidencia:** `lib/features/catalog/data/catalog_api.dart`, `lib/features/iptv/data/xtream_client.dart`.

### HU-MOV-005 — Explorar películas

- **Módulo:** Catálogo. **Prioridad:** Alta (RF-MOV-007).
- **Estado real:** Implementada. LOGIN: `GET /api/v1/catalog/vod/streams`. STREAM CODE: `get_vod_streams`, tarjetas con póster y fondo.
- **Evidencia:** `catalog_home_page.dart`, `xtream_home_page.dart`.

### HU-MOV-006 — Explorar series

- **Módulo:** Catálogo. **Prioridad:** Alta (RF-MOV-008).
- **Estado real:** Implementada. LOGIN: detalle y episodios en `content_detail_page.dart`. STREAM CODE: `XtreamSeriesPage` con `get_series_info`.
- **Evidencia:** `lib/features/iptv/presentation/xtream_series_page.dart`, `lib/features/iptv/data/xtream_parser.dart`.

### HU-MOV-007 — Buscar contenido (por validar)

- **Módulo:** Catálogo. **Prioridad:** Media (RF-MOV-009). El documento original dice que se habilita cuando el negocio lo apruebe.
- **Estado real:** Implementada en la UI (búsqueda local del catálogo ya cargado y búsqueda EPG en canales). No hay un acta de aprobación de negocio en el repo. Estado de negocio: `Pendiente de confirmación`. Estado de código: Implementada.
- **Evidencia:** campo de búsqueda en `catalog_home_page.dart` y `xtream_home_page.dart`; `ApiPaths.liveEpgSearch`.

### HU-MOV-008 — Reproducir contenido autorizado

- **Módulo:** Reproducción. **Prioridad:** Alta (RF-MOV-011, RF-MOV-012).
- **Estado real:** Implementada. LOGIN pide `POST /api/v1/playback/authorizations`. STREAM CODE arma la URL `{servidor}/live|movie|series/{user}/{pass}/{id}.{ext}` en `XtreamClient.streamUri` sin pasar la contraseña a la API COTAS.
- **Evidencia:** `lib/features/playback/presentation/player_page.dart`, `lib/features/iptv/data/xtream_playback_source.dart`.

### HU-MOV-009 — Salir del reproductor

- **Módulo:** Reproducción. **Prioridad:** Alta (RF-MOV-014, relacionado).
- **Estado real:** Implementada. `PlayerPage` libera el `Player` al salir de la ruta.
- **Evidencia:** `dispose` en `player_page.dart`. No ejecutada en dispositivo en esta auditoría.

### HU-MOV-010 — Recuperarse de pérdida de red

- **Módulo:** Reproducción / resiliencia. **Prioridad:** Alta (RF-MOV-015).
- **Estado real:** Parcial. Hay mensajes de red y reintento en catálogo y conexión (`NetworkFailure`, `DnsNetworkProbe`). El criterio original pide validación en Android e iOS: no hay evidencia de esa corrida en el repo.
- **Evidencia:** `lib/core/network/network_probe.dart`, `lib/core/error/app_failure.dart`.

### HU-MOV-011 — Evitar exposición de sesión

- **Módulo:** Seguridad. **Prioridad:** Alta (RNF-SEC-005, RNF-SEC-006).
- **Historia:** Como cliente, quiero que la app proteja mis credenciales y sesión, para reducir el riesgo de acceso no autorizado.
- **Estado real:** Parcial respecto del texto «no se persisten contraseñas». La contraseña de la **cuenta** no se guarda. La contraseña de **línea LOGIN** y la de **STREAM CODE** sí se guardan en `flutter_secure_storage` para poder reconectar (`IptvConnectionStore`). No van al índice de descargas ni a logs de `SafeLogger`.
- **Evidencia:** `lib/core/logging/safe_logger.dart`, `lib/features/iptv/data/iptv_connection_store.dart`, `test/security_basics_test.dart`, `test/secret_scan_test.dart`.

### HU-MOV-012 — Ver estados de carga, vacío y error

- **Módulo:** Transversal. **Prioridad:** Alta (RF-MOV-016).
- **Estado real:** Implementada en catálogo, conexión, descargas y dispositivos (indicadores, vacíos y mensajes).
- **Evidencia:** `CatalogController`, `XtreamCatalogController`, `DownloadsPage`, `DevicesPage`.

## Matriz de trazabilidad

| Historia | Requisito | Pantalla | Archivo principal | Integración | Prueba en repo | Evidencia de ejecución |
| --- | --- | --- | --- | --- | --- | --- |
| HU-MOV-001 | RF-MOV-001 | Iniciar sesión | `cotas_account_login_page.dart` | `POST /api/v1/auth/login` | `test/widget_test.dart` | No ejecutada en esta auditoría |
| HU-MOV-002 | RF-MOV-002 | Menú de cuenta | `account_sheet.dart`, `session_controller.dart` | `POST /api/v1/auth/logout` | `test/widget_test.dart` (logout del selector) | No ejecutada en esta auditoría |
| HU-MOV-003 | RF-MOV-003 | Transversal | `api_client.dart` | `POST /api/v1/auth/refresh` | `test/api_client_test.dart` | No ejecutada en esta auditoría |
| HU-MOV-004 | RF-MOV-006 | Inicio LOGIN y STREAM CODE | `catalog_home_page.dart`, `xtream_home_page.dart` | Catálogo live / `get_live_streams` | `test/catalog_test.dart` | No ejecutada en esta auditoría |
| HU-MOV-005 | RF-MOV-007 | Películas | Mismas pantallas de catálogo | VOD / `get_vod_streams` | `test/catalog_test.dart` | No ejecutada en esta auditoría |
| HU-MOV-006 | RF-MOV-008 | Detalle de serie | `content_detail_page.dart`, `xtream_series_page.dart` | Series API / `get_series_info` | `test/content_detail_test.dart` | No ejecutada en esta auditoría |
| HU-MOV-007 | RF-MOV-009 | Búsqueda | Campos de búsqueda de ambos inicios | Filtro local y `epg/search` | No hay un test dedicado de búsqueda Xtream | No ejecutada |
| HU-MOV-008 | RF-MOV-011, RF-MOV-012 | Reproductor | `player_page.dart` | `POST /playback/authorizations` o URL Xtream | `test/playback_test.dart` | No ejecutada en esta auditoría |
| HU-MOV-009 | RF-MOV-014 | Reproductor | `player_page.dart` | Ninguna al salir | No identificada una prueba de dispose | No ejecutada |
| HU-MOV-010 | RF-MOV-015 | Catálogo y conexión | `network_probe.dart`, `app_failure.dart` | DNS / timeouts | `test/iptv_mode_test.dart` (rechazo de red LOGIN) | No ejecutada en esta auditoría |
| HU-MOV-011 | RNF-SEC-005, RNF-SEC-006 | Transversal | `safe_logger.dart`, `iptv_connection_store.dart` | Almacén seguro | `test/security_basics_test.dart`, `test/secret_scan_test.dart` | No ejecutada en esta auditoría |
| HU-MOV-012 | RF-MOV-016 | Varias | Controladores de catálogo y páginas vacías | Según el módulo | Cubierta de forma indirecta por tests de widget | No ejecutada en esta auditoría |

Funciones sin historia original (relación marcada como no existente):

| Comportamiento | Requisito original | Archivo | Prueba |
| --- | --- | --- | --- |
| Google Sign-In | No existe HU | `google_sign_in_client.dart` | `test/google_sign_in_flow_test.dart` |
| STREAM CODE | No existe HU | `iptv_connect_pages.dart`, `xtream_client.dart` | `test/iptv_mode_test.dart`, `test/design_updates_test.dart` |
| Descargas | Explícitamente fuera del alcance inicial | `download_controller.dart` | `test/design_updates_test.dart` (una tarjeta) |
| Dispositivos | No existe HU | `devices_page.dart` | `test/device_link_test.dart`, `test/devices_remote_logout_test.dart` |

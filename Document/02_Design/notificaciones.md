Especificación técnica unificada
Notificaciones locales de novedades del catálogo — COTAS PERÚ S.A.C.
Destinatario: Desarrollador de la aplicación móvil Flutter  
Sistema: COTAS Multiplataforma  
Backend: NestJS + PostgreSQL + Prisma  
Cliente: Flutter  
Alcance: Detección y notificación local de nuevas películas, series y episodios  
Versión: 1.0
---
1. Objetivo
Implementar en la aplicación móvil COTAS un flujo que informe al usuario cuando se incorporen nuevas películas, series o episodios al catálogo.
La detección de contenido nuevo corresponde al backend, que sincroniza el catálogo con XUI y publica los anuncios mediante una API autenticada. La aplicación Flutter consulta esa API, aplica las preferencias del usuario y genera notificaciones locales en el dispositivo.
El backend no debe enviar notificaciones FCM para este flujo.
2. Arquitectura y responsabilidades
```text
XUI
  │  Catálogo de películas, series y episodios
  ▼
Backend COTAS (NestJS)
  │  Sincroniza el catálogo y detecta altas
  ▼
PostgreSQL
  │  Persiste anuncios y cursores
  ▼
GET /api/v1/catalog/announcements
  │  Consulta autenticada e incremental
  ▼
Aplicación Flutter
  │  Filtra por preferencias y evita duplicados
  ▼
LocalNotificationService
  │
  ▼
Notificación local en el dispositivo
  │
  ▼
Navegación al contenido anunciado
```
2.1 Responsabilidad del backend
Consultar XUI mediante el worker de sincronización existente.
Detectar películas, series y episodios nuevos comparando inventarios completos.
Persistir anuncios y snapshots en PostgreSQL.
Exponer los anuncios mediante `GET /api/v1/catalog/announcements`.
Entregar cursores para sincronización incremental y paginación.
Excluir del endpoint anuncios cuyo contenido ya no esté disponible.
No enviar FCM ni notificaciones push de catálogo.
2.2 Responsabilidad de Flutter
Consultar el endpoint con el access token de la sesión.
Procesar todas las páginas de forma segura.
Mantener cursores y anuncios procesados en almacenamiento persistente.
Aplicar las preferencias locales por tipo de contenido.
Generar notificaciones locales con `flutter_local_notifications`.
Evitar duplicados y recuperar sincronizaciones interrumpidas.
Abrir el contenido correcto al pulsar una notificación.
Mantener un registro/inbox o badge de novedades cuando no se pueda mostrar una notificación.
2.3 Restricciones de arquitectura
No implementar FCM para novedades del catálogo.
No enviar notificaciones desde el backend.
No consultar XUI directamente desde Flutter.
No incluir credenciales XUI en la aplicación.
No exponer ni consumir URLs upstream de XUI desde el cliente.
No modificar el contrato ni el backend desde la aplicación móvil.
Reutilizar la arquitectura, autenticación, repositorios y servicios existentes de Flutter.
---
3. Contrato de API
3.1 Endpoint
Propiedad	Valor
Método	`GET`
URL de producción	`https://api.cotasperu.com/api/v1/catalog/announcements`
Ruta	`/api/v1/catalog/announcements`
Autenticación	`Authorization: Bearer <accessToken>`
Content-Type	`application/json`
FCM	No se utiliza
La ruta está protegida por los guards globales de acceso y roles. Sin un token válido debe responder `401`.
3.2 Ejemplo de petición
```http
GET /api/v1/catalog/announcements?limit=40&since=MA
Authorization: Bearer <accessToken>
```
`MA` es únicamente un ejemplo base64url del cursor numérico `0`. Los cursores reales deben persistirse y reenviarse literalmente, sin decodificarlos, generarlos ni modificarlos.
3.3 Parámetros
Parámetro	Tipo	Opcional	Regla
`limit`	Entero	Sí	Por defecto `20`; mínimo `1`, máximo `100`.
`type`	String	Sí	`MOVIE`, `SERIES` o `EPISODE`. Sin filtro devuelve todos.
`since`	String	Sí	Cursor de sincronización `syncCursor` guardado por el cliente. Es exclusivo: devuelve secuencias posteriores.
`cursor`	String	Sí	Cursor de página `nextCursor`, reenviado junto con el mismo `since` y filtro.
`page`	Entero	Sí	Compatibilidad anterior, desde `1`, máximo `10000`. No usar en nuevas integraciones: es offset y no ofrece estabilidad ante altas concurrentes.
Las páginas se entregan en orden cronológico descendente. La consulta fija un high-watermark. Durante el recorrido se debe reenviar `nextCursor` hasta que sea `null`.
3.4 Respuesta HTTP 200
El siguiente JSON es un fixture de contrato, no una respuesta capturada de XUI ni una prueba de producción:
```json
{
  "items": [
    {
      "id": "c93c9b7e-7a4c-4f9d-8c0e-42fc7c2f3ec0",
      "type": "MOVIE",
      "kind": "vod",
      "contentId": "2002",
      "title": "Película de prueba",
      "posterUrl": "https://media.example/poster.jpg",
      "description": null,
      "detectedAt": "2026-11-11T17:30:00.000Z",
      "createdAt": "2026-11-11T17:30:00.000Z",
      "publishedAt": null,
      "seriesId": null,
      "seasonNumber": null,
      "episodeNumber": null,
      "available": true,
      "detailPath": "/api/v1/catalog/vod/streams/2002"
    }
  ],
  "page": 1,
  "limit": 40,
  "total": 1,
  "hasMore": false,
  "nextCursor": null,
  "syncCursor": "MTc="
}
```
3.5 Campos del anuncio
Campo	Tipo	Descripción
`id`	UUID string	Identificador estable del anuncio. Clave principal para deduplicación local.
`type`	String	Tipo canónico: `MOVIE`, `SERIES` o `EPISODE`.
`kind`	String	Valor legado: `vod`, `series` o `episode`.
`contentId`	String	ID de película, serie o episodio en XUI/COTAS.
`title`	String	Título entregado por XUI.
`posterUrl`	String o `null`	Imagen firmada para acceso del cliente; puede ser `null`.
`description`	String o `null`	Descripción, si XUI la expone.
`detectedAt`	ISO-8601 UTC	Fecha en que COTAS detectó el anuncio.
`createdAt`	ISO-8601 UTC	Alias legado de `detectedAt`.
`publishedAt`	ISO-8601 UTC o `null`	Fecha de publicación si XUI la informa. Actualmente los modelos usados no la entregan, por lo que será `null`.
`seriesId`	String o `null`	ID de serie para episodios.
`seasonNumber`	Entero o `null`	Número de temporada cuando XUI lo informa.
`episodeNumber`	Entero o `null`	Número de episodio cuando XUI lo informa.
`available`	Boolean	Disponibilidad observada en la sincronización completa más reciente. Los `false` se omiten del endpoint.
`detailPath`	String	Ruta relativa de API para resolver el detalle; no es una URL XUI.
3.6 Formas por tipo
Los tres tipos comparten el mismo esquema:
Película
```json
{
  "type": "MOVIE",
  "kind": "vod",
  "contentId": "2002",
  "seriesId": null,
  "seasonNumber": null,
  "episodeNumber": null,
  "detailPath": "/api/v1/catalog/vod/streams/2002"
}
```
Serie
```json
{
  "type": "SERIES",
  "kind": "series",
  "contentId": "77",
  "seriesId": null,
  "seasonNumber": null,
  "episodeNumber": null,
  "detailPath": "/api/v1/catalog/series/77"
}
```
Episodio
```json
{
  "type": "EPISODE",
  "kind": "episode",
  "contentId": "9001",
  "seriesId": "77",
  "seasonNumber": 2,
  "episodeNumber": 3,
  "detailPath": "/api/v1/catalog/series/77"
}
```
Los campos opcionales deben aceptar `null`. No asumir que todos los anuncios tienen descripción, poster, fecha de publicación o datos completos de temporada/episodio.
---
4. Sincronización incremental y paginación
Esta parte es crítica: una implementación incorrecta puede perder anuncios o repetir notificaciones.
4.1 Primera sincronización
Consultar el endpoint sin `since`.
Recorrer el historial disponible paginando hasta `hasMore=false`.
Persistir los anuncios localmente.
Guardar el `syncCursor` final.
No mostrar una notificación por cada contenido histórico durante el onboarding inicial. El comportamiento recomendado es registrar el primer lote como leído/silencioso y notificar únicamente anuncios de sincronizaciones posteriores.
Conservar el listado/badge de novedades según el diseño de la aplicación.
4.2 Sincronizaciones siguientes
Leer el último `syncCursor` completamente procesado.
Consultar con `since=<syncCursor guardado>`.
Procesar y persistir los elementos de la página.
Si `hasMore=true`, repetir la petición con el mismo `since` y el `nextCursor` recibido.
No modificar `since` durante el recorrido.
Cuando `hasMore=false` y `nextCursor=null`, persistir el `syncCursor` de la respuesta como nuevo cursor.
La siguiente sincronización enviará ese nuevo `since` y no enviará `cursor`.
4.3 Reglas de seguridad del cursor
`syncCursor` es base64url de un contador PostgreSQL transaccional; no es una fecha del móvil.
`nextCursor` es opaco: no construirlo, editarlo ni interpretarlo.
No usar el reloj del dispositivo para determinar qué es nuevo.
Si la aplicación se cierra a mitad de la paginación, conservar el `since` anterior y reiniciar ese lote, deduplicando por `id`.
Si falla una página, no avanzar el cursor.
Persistir el estado local de los anuncios antes de confirmar el nuevo `syncCursor`.
Si se consultan tipos por separado, mantener cursores separados por tipo. Se recomienda consultar todos los tipos juntos para simplificar y evitar estados inconsistentes.
Incluso una respuesta con `items: []` puede traer un `syncCursor` nuevo; guardarlo cuando el lote haya finalizado correctamente.
4.4 Respuesta sin novedades
```json
{
  "items": [],
  "hasMore": false,
  "nextCursor": null,
  "syncCursor": "<cursor vigente>"
}
```
Guardar el `syncCursor` recibido una vez finalizada correctamente la sincronización.
---
5. Estado persistente en Flutter
Utilizar `SharedPreferences` o el almacenamiento persistente que ya tenga la aplicación. No mantener cursores únicamente en memoria.
Claves recomendadas:
Clave	Propósito
`catalogAnnouncements.syncCursor`	Último `syncCursor` completamente procesado.
`catalogAnnouncements.pageCursor`	Cursor de página, si se implementa reanudación.
`catalogAnnouncements.pendingSyncCursor`	High-watermark del lote en curso, si se implementa reanudación.
`catalogAnnouncements.processedIds`	UUID de anuncios procesados/notificados.
Requisitos:
Deduplicar por UUID `id`, nunca solo por `contentId`: los IDs de episodios pueden repetirse entre series.
Mantener una retención acotada para IDs procesados; como referencia inicial, últimos 2.000 IDs, ajustable según consumo.
Namespacing por `userId` o limpiar cursores/IDs al cerrar sesión o cambiar de cuenta.
No mezclar novedades entre usuarios diferentes.
Un fallo al presentar/registrar una notificación no debe hacer que se pierda el anuncio ni que el cursor avance indebidamente.
Guardar el UUID completo en el payload de la notificación.
5.1 Preferencias
La aplicación debe respetar preferencias locales separadas para:
Nuevas películas.
Nuevas series.
Nuevos episodios.
El backend no tiene actualmente un endpoint para preferencias de notificación. No enviar esas preferencias al backend ni modificar el contrato para agregarlas.
---
6. Cuándo consultar la API
Implementar un coordinador/poller que evite consultas paralelas y aplique control de frecuencia.
Consultar:
Al iniciar sesión o abrir el catálogo, después de disponer de access token.
Al volver a foreground (`AppLifecycleState.resumed`).
Cuando el monitor de conectividad detecte reconexión.
Periódicamente mientras la aplicación esté activa: pauta inicial de 15–30 minutos, con jitter.
En background, mediante el mecanismo de tareas programadas compatible con la plataforma, por ejemplo Android WorkManager si el proyecto ya lo incorpora o se aprueba su integración.
Reglas:
No crear un timer continuo en background.
No consultar con mayor frecuencia que cada 15 minutos sin una decisión operativa.
Aplicar backoff ante errores y respetar `Retry-After` cuando exista.
No ejecutar sincronizaciones simultáneas.
Android no garantiza ejecución exacta ni periódica frecuente. Si la aplicación está completamente cerrada, la notificación solo podrá generarse cuando el sistema ejecute una tarea permitida o cuando la aplicación vuelva a abrirse/foreground.
No prometer entrega inmediata con la aplicación cerrada.
---
7. Generación de notificaciones locales
La app ya dispone de `flutter_local_notifications` y `LocalNotificationService`, utilizado para recordatorios. Extenderlo para novedades del catálogo; no reutilizar la programación de recordatorios como si fuera una notificación inmediata.
7.1 Servicio y canal
Reutilizar `lib/features/notifications/local_notification_service.dart`.
Mantener inicialización única.
Crear un canal Android independiente: `cotas_catalog_v1`.
Configurar importancia alta.
Respetar ajustes de sonido/vibración del usuario.
Comprobar permisos.
No reutilizar el canal de recordatorios: categoría, audio y alarmas son diferentes.
7.2 Reglas antes de presentar un aviso
Para cada anuncio:
Comprobar `available == true`.
Comprobar si `id` ya está procesado.
Comprobar la preferencia local correspondiente a `type`.
Gestionar permisos de notificaciones en un contexto UX apropiado.
Construir el título y cuerpo:
`MOVIE`: “Nueva película”.
`SERIES`: “Nueva serie”.
`EPISODE`: “Nuevo episodio”.
Usar `title` como nombre del contenido y un fallback si está vacío.
Generar un ID entero determinista derivado del UUID `id` (hash estable de 32 bits positivo) para que el plugin pueda reemplazar/deduplicar el mismo aviso.
Guardar el UUID completo en el payload JSON del tap.
Persistir el UUID como procesado después de que la operación local haya sido aceptada, respetando la semántica del plugin.
Si falla la presentación o el almacenamiento, permitir reintento.
Si el permiso fue denegado:
No bloquear el catálogo.
Continuar guardando las novedades y actualizando el cursor.
Conservar el contenido en inbox/badge.
No reprogramar indefinidamente la misma notificación.
Permitir activar permisos desde Ajustes.
7.3 Muchas novedades acumuladas
No generar una notificación individual por cada ítem si hay un lote grande.
Agrupar por tipo o mostrar una notificación resumen.
Conservar todos los anuncios en inbox/badge.
No descartar elementos del lote.
No avanzar el cursor antes de persistir el estado local de todos los anuncios del lote.
7.4 Foreground
Cuando la aplicación está abierta, emitir notificación local o aviso in-app según el comportamiento de UX definido. Evitar duplicar ambos mecanismos para el mismo anuncio, salvo que el diseño lo requiera expresamente.
---
8. Navegación al pulsar una notificación
Registrar el callback de respuesta de la notificación local. El payload debe contener como mínimo:
`announcementId`
`type`
`contentId`
`seriesId`
`seasonNumber`
`episodeNumber`
Esperar a que el router, las dependencias y la sesión estén listos antes de navegar.
8.1 Película
Solicitar:
```http
GET {API_BASE}/api/v1/catalog/vod/streams/{contentId}
Authorization: Bearer <accessToken>
```
Abrir el detalle/reproductor conforme a la navegación actual de la app.
8.2 Serie
Solicitar:
```http
GET {API_BASE}/api/v1/catalog/series/{contentId}
Authorization: Bearer <accessToken>
```
Abrir el detalle de la serie.
8.3 Episodio
Solicitar:
```http
GET {API_BASE}/api/v1/catalog/series/{seriesId}
Authorization: Bearer <accessToken>
```
Localizar el episodio cuyo `id == contentId`. Utilizar `seasonNumber` y `episodeNumber` como apoyo y continuar al detalle/reproductor según el flujo actual.
8.4 Reglas de navegación
Utilizar el Bearer token y las rutas existentes del catálogo.
No consultar XUI directamente.
No concatenar `posterUrl` para construir rutas de navegación.
`detailPath` es relativo al host API y no una URL externa XUI.
Si el detalle devuelve `404` o el contenido ya no está disponible, informar mediante UX normal y marcar la novedad como no vigente.
Si la app se abre desde una notificación en frío, esperar a que autenticación y navegación estén inicializadas.
---
9. Manejo de errores
HTTP / situación	Comportamiento requerido
`200`	Procesar la página y continuar paginación según `hasMore`.
`400`	Parámetro/cursor inválido. Conservar cursor previo y reportar error de cliente.
`401`	Renovar sesión por el flujo común de autenticación y repetir una sola vez.
`403`	La cuenta no está autorizada. No reintentar automáticamente.
`429`	Respetar `Retry-After` si existe y aplicar backoff.
`5xx`	Conservar cursor y reintentar con backoff.
Error de red/offline	Conservar cursor; reintentar al recuperar conectividad.
Permiso denegado	Guardar novedad en inbox/badge; no bloquear el catálogo.
Contenido no disponible	Mostrar mensaje normal y no intentar reproducir un recurso inexistente.
---
10. Integración con el proyecto Flutter existente
La inspección previa de la aplicación encontró:
`CatalogApi.fetchAnnouncements(page, limit)`.
`LocalNotificationService` basado en `flutter_local_notifications`, actualmente orientado a recordatorios.
No se encontró un poller incremental basado en cursores.
No se encontró el puente que transforme anuncios de catálogo en notificaciones locales.
Existen preferencias `newMovies`, `newSeries` y `newEpisodes`, que deben comprobarse y aplicarse en el flujo.
El servicio de notificaciones debe ampliarse sin alterar recordatorios existentes.
Archivos relevantes identificados:
```text
lib/features/notifications/local_notification_service.dart
lib/features/notifications/push_device_api.dart
lib/features/notifications/domain/inbox_notification.dart
lib/features/notifications/data/inbox_store.dart
lib/features/notifications/application/inbox_controller.dart
lib/features/notifications/presentation/notifications_page.dart
lib/features/preferences/domain/user_preferences.dart
lib/features/preferences/application/preferences_controller.dart
lib/features/preferences/data/preferences_api.dart
lib/app/app_dependencies.dart
lib/app/cotas_app.dart
lib/features/catalog/application/catalog_controller.dart
lib/features/catalog/data/catalog_api.dart
lib/features/catalog/data/catalog_repository.dart
lib/features/catalog/data/catalog_new_badge_store.dart
lib/features/catalog/presentation/catalog_home_page.dart
lib/features/catalog/presentation/home_hero_carousel.dart
```
Esta lista es una guía de inspección, no una orden para modificar todos los archivos. El desarrollador debe verificar el estado actual del repositorio y modificar solo los componentes necesarios.
---
11. Pruebas obligatorias
Implementar pruebas unitarias, de integración y pruebas manuales en dispositivo.
Caso	Resultado esperado
Respuesta vacía	No genera notificación; guarda cursor final.
Una película nueva	Genera una notificación local si la preferencia está activa.
Una serie nueva	Genera una notificación local si la preferencia está activa.
Un episodio nuevo	Genera una notificación local si la preferencia está activa.
Más de una página	Consume todas las páginas con el mismo `since` y sus `nextCursor`.
Alta concurrente durante paginación	Aparece en la siguiente sincronización, sin perderse.
Cierre durante paginación	Reinicia/recupera el lote sin perder anuncios ni duplicar avisos.
Repetición del mismo UUID	No vuelve a notificar.
IDs de episodio repetidos en series distintas	No se deduplican incorrectamente.
Preferencia desactivada	No muestra notificación de ese tipo; conserva el anuncio según política local.
Permiso denegado	No bloquea el catálogo ni pierde la novedad.
Sin conexión	Conserva cursor y reintenta al reconectar.
Reinicio de aplicación	Recupera el estado persistido.
Tap en notificación	Abre el contenido correcto.
Tap durante inicio en frío	Espera a sesión/router y navega correctamente.
Contenido ya no disponible	Informa y evita reproducirlo.
Logout/cambio de usuario	No mezcla anuncios ni cursores de cuentas.
Muchas novedades	Agrupa/resume sin descartar anuncios.
Foreground	No duplica notificación local y aviso in-app.
11.1 Prueba funcional extremo a extremo
Demostrar el siguiente recorrido con contenido de prueba:
Incorporar una película nueva en XUI.
Esperar a que el worker backend complete una sincronización íntegra.
Verificar que el anuncio quedó persistido y disponible.
Consultar el endpoint con un access token válido.
Verificar que Flutter obtiene el anuncio y actualiza su estado local.
Confirmar que el dispositivo muestra una notificación local.
Pulsar la notificación y comprobar que abre la película correcta.
Repetir la sincronización y confirmar que no se genera una segunda notificación.
Repetir el recorrido para una serie y un episodio.
---
12. Estado y limitaciones conocidas del backend
La documentación técnica del backend reportó la siguiente implementación:
`CatalogSyncService` consulta las listas XUI utilizadas por el worker.
Para cada serie solicita `getSeriesInfo`, con concurrencia limitada a un máximo de cuatro o al valor menor configurado en `catalogSyncConcurrency`.
El worker solo persiste después de completar las llamadas XUI requeridas. Si una consulta falla, se lanza el error para que BullMQ reintente.
`CatalogAnnouncementsService.detectAndPersist` compara inventarios completos con `catalog_content_snapshots` y persiste anuncios/snapshots en una transacción PostgreSQL.
La primera sincronización completa establece baseline y no debe anunciar todo el catálogo existente.
Las altas posteriores se anuncian.
Cuando un recurso desaparece del inventario vigente, sus anuncios anteriores pasan a `available: false` y dejan de aparecer en el endpoint.
La clave de deduplicación de episodios incluye `seriesId` y `contentId`.
XUI no entrega actualmente `publishedAt` en los modelos usados; el campo será `null`.
El endpoint lee anuncios persistidos; no consulta XUI en cada petición.
El backend no envía FCM para novedades de catálogo.
12.1 Evidencia local reportada
La documentación backend reportó:
`prisma validate`: correcto.
`prisma generate`: correcto.
`npm run build`: correcto.
`npm run lint`: correcto.
Pruebas unitarias focalizadas: 3 suites, 8 pruebas aprobadas.
Suite unitaria completa: 24 suites, 72 pruebas aprobadas.
Suite E2E: 1 suite, 12 pruebas aprobadas.
Integración: 6 pruebas omitidas porque `RUN_DB_INTEGRATION` no estaba habilitado.
Las pruebas utilizaron dobles; no demostraron conexión a XUI real ni escritura en PostgreSQL real.
12.2 Verificación pendiente en entorno desplegado
El backend fue desplegado posteriormente y los endpoints de salud respondieron:
`GET /api/v1/health/live`: `HTTP 200`.
`GET /api/v1/health/ready`: `HTTP 200`, con `database: up`.
Esto confirma salud del proceso y conectividad de base de datos, pero no demuestra por sí solo que el flujo de anuncios esté operativo de extremo a extremo.
Antes de declarar la funcionalidad completa, el equipo debe confirmar:
Que la migración `20261111120000_catalog_local_announcements` fue aplicada en la base de datos del entorno correspondiente.
Que el worker de sincronización está activo y ejecuta ciclos sin errores.
Que el backend puede consultar XUI real desde el servidor.
Que una novedad de prueba se persiste correctamente.
Que `GET /api/v1/catalog/announcements` responde autenticado con el contrato esperado.
Que los cursores y la paginación funcionan contra la base real.
No asumir que `health/ready` valida estas condiciones.
---
13. Plan de implementación solicitado al desarrollador
Fase 1 — Inspección y diseño
Revisar el repositorio Flutter y la implementación actual.
Confirmar el transporte autenticado y renovación de token de `CatalogApi`.
Revisar preferencias, inbox, badge y `LocalNotificationService`.
Presentar una lista concreta de archivos a modificar y el flujo propuesto.
No modificar backend ni contrato.
Fase 2 — Integración API y persistencia
Crear/adaptar DTO y repositorio de anuncios.
Implementar consulta incremental con cursores y paginación.
Persistir cursor, IDs procesados y estado de onboarding.
Gestionar errores, reintentos, logout y cambio de cuenta.
Fase 3 — Notificaciones locales
Extender `LocalNotificationService`.
Añadir canal independiente de catálogo.
Aplicar preferencias y permisos.
Implementar deduplicación y agrupación.
Guardar payload de navegación.
Fase 4 — Navegación y ciclo de vida
Implementar apertura de película, serie y episodio.
Resolver inicio en frío y sesión no inicializada.
Sincronizar en inicio, foreground y reconexión.
Evaluar tarea background compatible con las restricciones de Android.
Fase 5 — Validación
Ejecutar pruebas unitarias y de integración.
Ejecutar pruebas manuales en dispositivo.
Validar el flujo extremo a extremo con backend desplegado y contenido de prueba.
Entregar evidencia y reporte final.
---
14. Entregables de aceptación
La implementación se considerará terminada cuando el desarrollador entregue:
Código Flutter integrado y compilable.
Sincronización incremental y paginación conforme al contrato.
Notificaciones locales para `MOVIE`, `SERIES` y `EPISODE`.
Preferencias por tipo correctamente aplicadas.
Deduplicación persistente y recuperación de lotes interrumpidos.
Navegación funcional desde cada notificación.
Manejo de permisos, offline, errores y cambio de cuenta.
Pruebas automatizadas aprobadas.
Evidencia en dispositivo del flujo completo.
Informe de archivos modificados, decisiones técnicas, resultados y limitaciones.
Confirmación de que no se implementó FCM para novedades del catálogo, no se consultó XUI desde Flutter y no se alteraron funcionalidades ajenas al alcance.
Regla de cierre: no declarar la funcionalidad terminada basándose únicamente en que la aplicación compila o en que el endpoint de salud del backend responde `200`. Debe demostrarse el flujo completo desde una novedad real de catálogo hasta la notificación local y su navegación al contenido.
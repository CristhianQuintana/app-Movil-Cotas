# Requisitos funcionales

**Objetivo:** decir qué comportamiento ofrece el sistema, ligado a las historias originales. No se duplica el texto «Como… quiero…».  
**Fuente de IDs:** `Document/01_Analisis/Requerimientos funcionales.md`.  
**Fecha:** 23 de noviembre de 2026.

| ID | Comportamiento | Actor / módulo | Historia | Estado | Evidencia |
| --- | --- | --- | --- | --- | --- |
| RF-MOV-001 | Con credenciales de cuenta válidas se obtiene sesión; con inválidas no se entra al catálogo | Cuenta | HU-MOV-001 | Implementada | `AuthRepository.login` |
| RF-MOV-002 | Cerrar sesión limpia tokens locales y llama a logout | Cuenta | HU-MOV-002 | Implementada | `SessionController.logout` |
| RF-MOV-003 | Un 401 renueva el access token o devuelve a autenticación, sin bucle infinito de refresh | Cuenta | HU-MOV-003 | Implementada | `ApiClient` |
| RF-MOV-004 | El catálogo LOGIN muestra lo que devuelve la API autenticada | LOGIN | HU-MOV-004 a 006 | Implementada | `CatalogRepository` |
| RF-MOV-005 | Si la API envía categorías, se muestran como filtros | LOGIN y STREAM CODE | — | Implementada | chips de categoría en ambos inicios |
| RF-MOV-006 | Canales en vivo autorizados | LOGIN y STREAM CODE | HU-MOV-004 | Implementada | rutas live / `get_live_streams` |
| RF-MOV-007 | Películas y metadatos disponibles (nombre, imagen, rating si viene) | LOGIN y STREAM CODE | HU-MOV-005 | Implementada | VOD |
| RF-MOV-008 | Series con temporadas y episodios cuando el origen los entrega | LOGIN y STREAM CODE | HU-MOV-006 | Implementada | detalle LOGIN y `XtreamSeriesPage` |
| RF-MOV-009 | Buscar o filtrar sin inventar títulos que el origen no envió | Catálogo | HU-MOV-007 | Implementada en código; aprobación de negocio pendiente | búsqueda local y EPG |
| RF-MOV-010 | El detalle muestra metadatos del origen, no datos inventados | Catálogo | — | Implementada | `content_detail_page.dart` |
| RF-MOV-011 | LOGIN no reproduce sin autorización de playback | Reproductor | HU-MOV-008 | Implementada | `PlaybackRepository` |
| RF-MOV-012 | El reproductor abre solo una URL ya resuelta | Reproductor | HU-MOV-008 | Implementada | `PlayerPage` |
| RF-MOV-013 | Si la autorización falla, no arranca el video y hay mensaje | Reproductor | HU-MOV-008 | Implementada | estados de `PlaybackController` |
| RF-MOV-014 | Error de reproducción permite salir o reintentar | Reproductor | HU-MOV-009 | Implementada | `player_page.dart` |
| RF-MOV-015 | Pérdida de red no congela la UI; hay mensaje y reintento | Red | HU-MOV-010 | Parcial | mensajes sí; validación iOS no verificada |
| RF-MOV-016 | Carga, vacío y error son distinguibles | Transversal | HU-MOV-012 | Implementada | páginas de catálogo, descargas, dispositivos |
| RF-MOV-017 | Atrás y orientación se mantienen coherentes | Navegación | — | Parcial | `PopScope` en el selector; orientaciones en `Info.plist`. Android no fija orientación en el manifiesto |
| RF-MOV-018 | Perfil básico | Cuenta | — | Implementada (el plan lo dejaba por validar) | `ProfilePage`, `GET /auth/me` |
| RF-MOV-019 | Recordar sesión de forma segura | Cuenta | — | Implementada | `SecureSessionStore` |
| RF-MOV-020 | Actualizar la versión por el canal de publicación | Operación | — | Pendiente | No hay ficha de tienda en el repo. Versión `1.0.0+1` |

## Comportamientos presentes sin RF original

No se les asigna un RF-MOV nuevo. Quedan descritos para no confundirlos con el plan:

| Comportamiento | Dónde |
| --- | --- |
| Registro de cuenta en la pantalla de login | `CotasAccountLoginPage` |
| Continuar con Google y enlace de cuenta si responde 409 | `AuthRepository`, `POST /auth/google/link` |
| Elegir STREAM CODE o LOGIN | `IptvMethodPage` |
| Guardar varios servidores y borrar el activo desde Desconectar servicio | `IptvConnectionController` |
| Descargar películas progresivas | `DownloadController` |
| Ver y revocar otros dispositivos de la cuenta | `DevicesPage` |
| Recordatorios de guía y bandeja | `schedule`, `notifications` |
| Soporte / FAQ | `SupportPage` |

## Reglas que el código respeta

- La cuenta y la línea no comparten el mismo token de acceso cuando la línea está activa: `ApiClient.readAccessToken` usa el token de línea solo si `LineSessionPort.active`.
- STREAM CODE no envía usuario ni contraseña del panel a la API COTAS (`XtreamClient` usa su propio `http.Client`).
- El índice de descargas no guarda la URL del stream ni la contraseña (`download_models.dart`).

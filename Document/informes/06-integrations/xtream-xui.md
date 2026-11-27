# Xtream / XUI (STREAM CODE)

**Objetivo:** explicar qué hace el cliente contra el panel y en qué se diferencia de LOGIN.  
**Fecha:** 23 de noviembre de 2026.  
**Código:** `lib/features/iptv/data/xtream_client.dart`, `xtream_parser.dart`, `xtream_url.dart`.

No hay un dominio de panel fijo. La persona escribe la URL. No se documentan cuentas ni servidores reales.

## Qué es responsabilidad de cada lado

| STREAM CODE | LOGIN |
| --- | --- |
| El panel Xtream autentica usuario y contraseña | La API COTAS autentica la línea |
| Catálogo por `player_api.php` | Catálogo por `/api/v1/catalog/...` |
| La URL de video la arma la app | La URL sale de `POST /playback/authorizations` |
| Las credenciales del panel no se envían a COTAS | Los tokens de línea no se usan como contraseña Xtream |
| Varios servidores guardados en el teléfono, una sesión activa | Una línea activa por cuenta en este aparato |

## Llamadas

Todas son `GET` al camino `player_api.php` del servidor indicado, con `username`, `password` y `action` en la query. El cliente pone `followRedirects: false`.

| action | Uso |
| --- | --- |
| (sin action, solo credenciales) | Handshake. Acepta `auth` 1, `"1"` o `true`, y rechaza estado expired, banned, disabled o suspended |
| `get_live_categories`, `get_vod_categories`, `get_series_categories` | Categorías |
| `get_live_streams`, `get_vod_streams`, `get_series` | Listas |
| `get_series_info` con `series_id` | Episodios |

Si el cuerpo supera 64 KB, el JSON se decodifica en un isolate.

## URL de reproducción

`XtreamClient.streamUri` construye:

`{base}/live|movie|series/{usuario}/{contraseña}/{id}.{ext}`

usando segmentos de ruta, no concatenación manual. Extensión por defecto: `m3u8` en vivo y `mp4` en película o serie, salvo `container_extension` del panel.

Esa URL no se escribe en logs del reproductor ni en el índice de descargas.

## Errores

| Situación | Resultado en la app |
| --- | --- |
| HTTP 401 o 403, o `auth` rechazado | Credenciales no válidas |
| Timeout, red, HTTP distinto | Servidor no disponible |
| JSON ilegible | No se pudo interpretar la respuesta |
| Redirección 3xx | Se trata como respuesta no usable |

## Almacenamiento

`IptvConnectionStore` guarda el enlace activo y la lista `SavedXtreamServer` en almacenamiento seguro, clave por id de cuenta. `toString` del servidor no incluye la contraseña.

Salir no borra la lista. Desconectar servicio borra el servidor activo de la lista y el enlace activo.

## Descargas

Solo VOD con extensión progresiva. Vivo y series Xtream no muestran descarga útil. Si la autorización local detecta HLS, no se descarga.

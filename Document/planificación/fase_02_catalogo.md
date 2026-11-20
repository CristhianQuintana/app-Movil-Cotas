# Fase 2 — Catálogo autorizado

**Fecha:** 23 de octubre de 2026  
**Estado:** implementada en código y validada en host. Listado real contra API pendiente de evidencia en emulador.

## 1. Objetivo cumplido

Tras el login, la app muestra canales en vivo, películas y series que autoriza el backend para la línea. No se inventan ítems: solo se renderiza la respuesta de la API.

## 2. Endpoints usados (OpenAPI 0.1.0)

| Sección | Categorías | Listado |
|---|---|---|
| Canales | `GET /api/v1/catalog/live/categories` | `GET /api/v1/catalog/live/streams` |
| Películas | `GET /api/v1/catalog/vod/categories` | `GET /api/v1/catalog/vod/streams` |
| Series | `GET /api/v1/catalog/series/categories` | `GET /api/v1/catalog/series` |

Query: `page`, `limit`, `categoryId`, `search`. Todas las llamadas van con `Authorization: Bearer`. Ante 401 se renueva el refresh una vez y se reintenta.

## 3. UI

- Navegación inferior: Canales / Películas / Series
- Chips de categoría + búsqueda
- Cuadrícula con póster/icono (HTTP permitido solo en build debug)
- Cierre de sesión vuelve a la pantalla de conexión
- La reproducción aún no inicia el stream (fase 3); el detalle lo indica

## 4. Validación en host

| Comando | Resultado |
|---|---|
| `dart format` | Sin cambios pendientes |
| `flutter analyze` | Sin issues |
| `flutter test` | Suite en verde (incluye `catalog_test` y widget de ingreso → catálogo) |

## 5. Cómo probar en emulador

```text
flutter run --dart-define=APP_ENV=development --dart-define=API_BASE_URL=http://10.10.0.31:3100
```

1. Comprobar API y base en verde.
2. Ingresar con la línea XUI de prueba (canal seguro; no en el repo).
3. Ver canales; cambiar a Películas y Series.
4. Filtrar por categoría o buscar.
5. Cerrar sesión.

## 6. Residuos

- Detalle enriquecido (VOD/series seasons) y EPG: opcionales; no bloquean el listado.
- Reproducción: fase 3 (`POST /playback/authorizations`).
- Evidencia en emulador/celular: pendiente de captura en el informe de pruebas.

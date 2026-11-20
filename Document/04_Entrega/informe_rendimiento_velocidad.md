# Informe de rendimiento — velocidad de arranque y catálogo

**App:** COTAS IPTV (Flutter)  
**Fecha:** 5 de noviembre de 2026  
**Objetivo:** que al ingresar el cliente vea contenido usable lo antes posible (sensación de apps TV comerciales).

---

## 1. Qué ya se mejoró en la app (cliente)

| Cambio | Efecto |
| --- | --- |
| Sesión desde perfil en disco; `/auth/me` en background | No bloquea el home esperando red |
| Bootstrap no espera recordatorios / sync / push | La UI aparece en cuanto hay sesión |
| `catalog.open()` arranca en cuanto hay sesión (incluso durante el intro) | Catálogo caliente antes de llegar al home |
| Caché local del Home (SharedPreferences) | **2.º arranque** pinta carruseles al instante |
| VOD + series + live en paralelo | Menos tiempo de “pantalla vacía” en 1.er arranque |
| Categorías + ítems en paralelo por sección | Un round-trip menos por sección |
| Carruseles por género en paralelo | Enrichment del home más rápido |
| Precarga de pósters más agresiva (12 concurrentes) | Menos “cuadros grises” al scrollear |

Con esto el cliente gana mucho en **segundo uso** y en **primer paint**. El techo restante está sobre todo en **backend / red / CDN**.

---

## 2. Cuellos de botella que requieren al equipo backend

### 2.1 Endpoint agregado de Home (prioridad alta)

**Problema actual:** el home hace muchas llamadas:

- `GET /catalog/vod/categories` + `GET /catalog/vod/streams`
- `GET /catalog/series/categories` + `GET /catalog/series`
- `GET /catalog/live/categories` + `GET /catalog/live/streams`
- Luego N× `GET .../streams?categoryId=` por género

Aunque la app las paraleliza, cada una es un RTT + auth + query a BD/XUI.

**Petición:**

```http
GET /api/v1/catalog/home
Authorization: Bearer <accessToken>
```

Respuesta sugerida (una sola):

```json
{
  "generatedAt": "2026-11-05T14:00:00.000Z",
  "heroes": [ { "id": "...", "name": "...", "section": "vod", "posterUrl": "..." } ],
  "rails": [
    {
      "id": "live-featured",
      "title": "Canales en vivo",
      "section": "live",
      "items": [ /* 12–16 */ ]
    },
    {
      "id": "genre-terror",
      "title": "Terror",
      "section": "vod",
      "items": [ /* mix vod+series */ ]
    }
  ]
}
```

**Criterio de aceptación:** cold start del home &lt; 800 ms en 4G típica (payload comprimido, sin waterfall).

### 2.2 Caché HTTP y ETags (prioridad alta)

**Problema:** cada apertura reconsulta catálogos aunque no cambiaron.

**Petición:**

- `Cache-Control: public, max-age=60` (o 120) en listados de catálogo.
- Soporte `ETag` / `If-None-Match` → `304` cuando no hay cambios.
- `Cache-Control: private, max-age=30` en `/catalog/home` si es por usuario.

### 2.3 Compresión y tamaño de payload (prioridad alta)

**Problema:** listados con muchos campos y URLs largas firmadas hinchan el JSON.

**Petición:**

- Gzip/Brotli obligatorio en API Gateway / Nginx.
- En listados: devolver solo campos de grilla (`id`, `name`, `posterUrl`, `categoryId`, `year`, `rating`).
- Detalle completo solo en `GET .../{id}`.
- URLs de media firmadas lo más cortas posible (o path relativo + host fijo en cliente).

### 2.4 CDN / edge para `/media/asset` (prioridad alta)

**Problema:** pósters y backdrops salen del origen; en 4G se siente lento aunque el JSON ya llegó.

**Petición:**

- Servir `/media/asset` (o el storage detrás) vía CDN (Cloudflare, CloudFront, etc.).
- Headers de imagen: `Cache-Control: public, max-age=86400, immutable` cuando el `sig` amarra el asset.
- Variantes pequeñas para grilla (p. ej. `w=300`) además del original.

### 2.5 Warm-up / snapshot en servidor (prioridad media)

**Problema:** la latencia XUI → API → app se acumula en el primer cliente del día.

**Petición:**

- Job que precaliente el snapshot de home cada 5–15 min en Redis/memoria.
- `/catalog/home` lee del snapshot, no dispara fan-out a XUI en cada request.

### 2.6 Auth más liviana en restore (prioridad media)

**Problema:** enriquecer perfil (`/auth/me` + `/account/subscription`) en serie al abrir.

**Estado app:** ya se usa perfil en disco y se refresca en background.

**Petición opcional:** un solo `GET /auth/session` que devuelva perfil + suscripción juntos.

### 2.7 EPG batch más capaz (prioridad media, guía TV)

**Problema:** `GET /catalog/live/epg?streamIds=` limita a 20 canales; la guía pide varios lotes.

**Petición:**

- Subir a 40–50 `streamIds` por request.
- O endpoint `GET /catalog/live/epg/guide?page=&limit=` con página de canales + programas del día.

---

## 3. Métricas sugeridas para el backend

| Métrica | Objetivo sugerido |
| --- | --- |
| `GET /catalog/home` p95 (servidor) | &lt; 250 ms |
| `GET /catalog/*/streams` p95 | &lt; 200 ms |
| TTFB `/media/asset` vía CDN p95 | &lt; 100 ms |
| Tamaño JSON home (gzip) | &lt; 80 KB |
| Hit ratio caché home (Redis) | &gt; 90 % |

Instrumentar con correlationId ya existente y dashboards (latencia por ruta).

---

## 4. Qué no se puede “arreglar solo en Flutter”

- Latencia real hasta XUI / PostgreSQL.
- Ausencia de CDN en imágenes.
- Payloads grandes sin compresión.
- Waterfall de 6–15 endpoints por home sin agregado.

La app ya mitiga con **caché local, paralelismo y paint anticipado**. Para igualar apps TV “que abren ya llenas”, hace falta el **endpoint home + CDN + caché servidor**.

---

## 5. Orden de trabajo recomendado al backend

1. `GET /catalog/home` con snapshot en Redis.  
2. Gzip + ETag en catálogo.  
3. CDN en `/media/asset` (o storage).  
4. Campos mínimos en listados.  
5. EPG batch ampliado / guía paginada.

Cuando 1–3 estén en producción, la app puede pasar a consumir solo `/catalog/home` en el arranque y reducir aún más el código de fan-out.

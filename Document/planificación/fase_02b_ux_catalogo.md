# Mejora UX/catálogo — Home, navegación y caché de imágenes

**Fecha:** 26 de octubre de 2026

## Cambios

1. **Logout seguro:** ya no hay botón de salida en la barra superior. Está en el menú de cuenta (avatar) con diálogo de confirmación.
2. **Navegación:** Inicio · Películas · Series · Canales.
3. **Home mezclado:** hero + carruseles de canales, películas, series y categorías reales de la API.
4. **Diseño:** hero cinematográfico, rails horizontales, posters con borde/sombra suave, chips y barra inferior alineados al mockup oscuro COTAS.
5. **Rendimiento de imágenes:**
   - `cached_network_image` + `CacheManager` propio (7 días, hasta 800 objetos).
   - Tras el login se cargan en paralelo live/vod/series y se **precargan** las URLs de póster.
   - `memCacheWidth` limita el decode en memoria.
   - Placeholder shimmer breve si aún no hay bytes en caché.

## Validación

`flutter analyze` sin issues y `flutter test` en verde.

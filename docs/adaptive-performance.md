# Sistema de adaptación de rendimiento

La app mide el teléfono al arrancar y elige uno de tres perfiles: alto, equilibrado o ligero. Los tres conservan login, registro, Google, Xtream, COTAS, catálogo, búsqueda, reproductor, descargas, reproducción offline, sesiones y ajustes.

## Qué se mide

En Android, un canal nativo lee RAM total y disponible, si el sistema marca el equipo como de poca RAM, núcleos, API, pantalla, frecuencia, temperatura (API 29+), espacio libre, transporte de red y códecs de vídeo por hardware. No se lee el modelo comercial, el número de serie ni la cuenta.

Si faltan datos, el campo queda vacío. Con menos de tres señales conocidas el perfil queda equilibrado. La RAM o los núcleos, por sí solos, no deciden el perfil.

## Perfiles

| | Alto | Equilibrado | Ligero |
|---|---|---|---|
| Expansión de tarjetas | 560 ms | 340 ms | inmediata |
| Transiciones | las de la app | fundido corto | instantáneas |
| Sombra del póster | completa | reducida | sin desenfoque |
| Caché de imágenes | 80 / 48 MB | 56 / 32 MB | 32 / 16 MB |
| Precarga de catálogo | la actual | dos tercios | dos quintos |
| Búfer del reproductor | 32 MB | 24 MB | 12 MB, 16 MB si la red va lenta |

El reproductor de Android ya usa decodificación por hardware (`auto-safe`) y la deja activa. Xtream y COTAS entregan una sola dirección de vídeo, así que la app no promete bajar de 4K a otra calidad que el servidor no ofrece.

## Durante el uso

Cada 8 segundos se revisa una ventana de frames. Hacen falta dos ventanas seguidas con más del 25 % de frames por encima de 32 ms para aligerar un escalón, y tres ventanas estables para recuperar. Entre cambios automáticos pasan al menos 20 segundos. Una caída suelta no cambia el perfil.

La preferencia manual no se sustituye. Ante poca memoria o temperatura crítica, en modo automático se aligera un escalón y se sueltan las imágenes que ya no se muestran.

En Ajustes, «Rendimiento de la aplicación» ofrece Automático (recomendado), Alto rendimiento visual, Equilibrado y Máximo rendimiento. Se guarda en el teléfono y no se envía al servidor.

## Línea base y límite de estas pruebas

Antes, la caché era fija (80 imágenes, 48 MB) y el búfer del reproductor era siempre 32 MB. Esos valores quedan para el perfil alto.

Las pruebas automáticas cubren la clasificación, la histéresis, la preferencia manual, el tamaño de decodificación y que no se fuerza una resolución. No hay mediciones de FPS, RAM, temperatura ni batería en teléfonos físicos: hace falta instalar el APK de depuración en equipos de gama baja, media y alta.

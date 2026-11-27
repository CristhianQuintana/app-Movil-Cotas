# Compatibilidad y requisitos

**Objetivo:** separar lo declarado en el proyecto, lo previsto en las historias y lo validado con evidencia.  
**Fecha:** 23 de noviembre de 2026.

## Declarado en el proyecto

| Requisito | Valor | Fuente |
| --- | --- | --- |
| Android mínimo | API 24 (Android 7.0) | `minSdk = 24` |
| Android objetivo | El `targetSdk` del Flutter instalado | `flutter.targetSdkVersion` |
| Arquitecturas | Las que empaqueta Flutter por defecto | No hay un filtro ABI propio |
| Dart | `^3.13.3` | `pubspec.yaml` |
| JDK para Android | 17 | `build.gradle.kts` |
| Red | Internet. Login de línea pensado para la red que el servidor permita | `AppConfig` |
| Reproductor | `media_kit` y `media_kit_libs_video` | `pubspec.yaml` |
| Descarga | `mp4`, `mkv`, `avi`, `mov`, `m4v`, `webm`. No HLS | `download` / comprobación de `#EXTM3U` |
| Orientación iOS | Vertical y horizontal | `Info.plist` |
| Memoria de imágenes | Tope 80 imágenes o 48 MB de caché | `main.dart` |

No hay una cifra de RAM mínima ni de espacio libre medida. El código de descargas deja un margen de 8 MB sobre el espacio libre (`DownloadController`). Eso es un margen, no un requisito de aparato.

## Previsto por las historias

Android e iOS. Recuperación de red validada en ambos. Compatibilidad de códec validada en el dispositivo. **Esas validaciones no están registradas** en el repositorio.

## Validado

| Ámbito | Resultado |
| --- | --- |
| Lista de modelos de teléfono probados | `No identificado` |
| Resultado en iOS físico | `No verificada` |
| Resultado en Android físico durante esta auditoría | `No ejecutado` |
| Fabricantes con restricciones (ahorro agresivo, exact alarm) | `No verificada`. El manifiesto pide alarmas exactas y servicio en primer plano; un fabricante puede limitarlas |

## No declarar

No se afirma que todos los Android desde API 24 reproduzcan todos los códecs. `media_kit` trae sus librerías, pero no hay matriz de formatos por aparato.

El nombre de producto no es el mismo en las dos plataformas (COTAS TV / COTAS IPTV). Conviene no usar un solo nombre en una ficha de tienda hasta unificarlo.

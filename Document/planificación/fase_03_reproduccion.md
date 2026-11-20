# Fase 3 — Reproducción autorizada

**Fecha:** 26 de octubre de 2026  
**Estado:** implementada y validada en host. Reproducción real en emulador/dispositivo pendiente de evidencia.

## 1. Decisión del reproductor (DEC-MOV-12)

Se adopta el plugin oficial `video_player` 2.14.x.

| Motivo | Detalle |
|---|---|
| Protocolos reales | Live = HLS (`.m3u8`); VOD/series = progressive (p. ej. `.mp4`) según `protocolHint` del backend |
| Mantenimiento | Plugin de Flutter; ExoPlayer / AVPlayer nativos |
| Alcance | Sin DRM, subtítulos ni PiP en esta fase |

## 2. Contrato

`POST /api/v1/playback/authorizations` con cuerpo:

```json
{ "contentType": "live|vod|series", "streamId": "...", "seriesId": "...", "seasonNumber": 1 }
```

Respuesta (campos usados): `contentType`, `streamId`, `title`, `delivery=direct`, `protocolHint`, `streamUrl`, `accessMaterialEmbedded=true`.

La URL **no** se guarda en disco ni se escribe en logs. `toString` de la autorización omite el host y la ruta.

Series: primero `GET .../seasons` y `GET .../episodes`, luego authorize con `contentType=series`.

## 3. UI

- Canales / películas: toque → autoriza → `PlayerPage`
- Series: toque → temporadas/episodios → autoriza → `PlayerPage`
- Controles play/pausa, progreso, orientación; pausa al ir a segundo plano
- Salida libera el `VideoPlayerController` y limpia la autorización en memoria
- Si el backend rechaza (`PLAYBACK_REFERENCE_REJECTED` u otro fallo), no se abre el stream

## 4. Validación host (26/10/2026)

| Comando | Resultado |
|---|---|
| `flutter analyze` | Sin issues |
| `flutter test` | Suite en verde (incluye `playback_test`) |

Autorización real contra `10.10.0.31` comprobada previamente (live HLS y vod progressive) con URL redactada en evidencias.

## 5. Matriz protocolo (lo conocido)

| contentType | protocolHint | Contenedor típico | Cliente |
|---|---|---|---|
| live | hls | m3u8 | video_player |
| vod | progressive | mp4 (u otra extensión XUI) | video_player |
| series | progressive / hls | según episodio | video_player |

## 6. Residuos

- Evidencia de reproducción continua en emulador/celular (fase 5)
- iOS ATS bloquea HTTP de streams XUI hasta excepción de dominio o HTTPS (riesgo documentado en fase 4)
- El dispositivo debe alcanzar el host de XUI (LAN/VPN), no solo `10.10.0.31`

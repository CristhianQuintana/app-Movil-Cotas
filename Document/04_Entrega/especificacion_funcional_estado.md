# Estado de implementación — Especificación funcional móvil

Fecha: 2026-10-30  
APK: `Document/04_Entrega/COTAS_IPTV.apk`  
API: `http://10.10.0.31:3100`

## Cubierto en la app

| Sección | Estado |
|---|---|
| §2 Perfil | UI completa. Campos opcionales desde `/me`; si faltan → «No disponible». |
| §3 Apariencia / idioma | Tema claro/oscuro/auto e idioma ES/EN persistentes (local + sync). |
| §3 Notificaciones | 7 categorías con switches; sync a `PUT /api/v1/account/preferences`. |
| §3 Reproducción | Autoplay, continuar viendo, calidad auto, confirmar antes de play. |
| §3 Episodios vistos | Icono + texto (visto / en progreso / no visto) + progreso local/API. |
| §4 Soporte | WhatsApp, llamada, correo, horario, FAQ, reporte con metadatos. |
| §5 Canales \| Programas | Selector en Canales; búsqueda EPG global; agendar; Mis recordatorios. |
| §6 Vencimiento | Banner in-app 7d/1d; registro de dispositivo push; envío real lo hace el backend. |

## Endpoints nuevos que debe exponer el backend COTAS

- `GET/PUT /api/v1/account/preferences`
- `GET/PUT /api/v1/account/playback-progress[/{key}]`
- `GET /api/v1/catalog/live/epg/search?q=&page=&limit=`
- `GET/POST/PATCH/DELETE /api/v1/account/reminders`
- `GET /api/v1/support/config`
- `GET /api/v1/support/faq`
- `POST /api/v1/support/reports`
- `POST /api/v1/notifications/devices`
- Ampliar `GET /api/v1/auth/me` con `fullName`, `planName`, `accountStatus`, `expiresAt`, `maxDevices`, `connectedSessions`

Sin esos endpoints la app usa **fallback local** (preferencias, progreso, recordatorios, FAQ por defecto, soporte con valores de respaldo) y no bloquea el resto del producto.

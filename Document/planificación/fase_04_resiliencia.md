# Fase 4 — Resiliencia, seguridad y experiencia

**Fecha:** 26 de octubre de 2026  
**Estado:** controles de código aplicados y pruebas automatizables en verde. Ítems que exigen dispositivo/APK/IPA siguen pendientes (no se marcan como producción).

## 1. Controles añadidos

| Área | Qué hace la app |
|---|---|
| Sesión | Al pasar de autenticado a anónimo se resetea catálogo y se limpia la autorización de playback |
| Navegación | El área autenticada usa un `Navigator` propio; al cerrar sesión se descarta el stack del reproductor |
| Red | Banner de reintento en catálogo cuando el fallo es de red; timeouts y reintento GET ya existían |
| Reproductor | Pausa en background; libera el player y la URL en memoria al salir |
| Logs | Redacción de `streamUrl` y rutas `/live/`, `/movie/`, `/series/` |
| Accesibilidad | `Semantics` en ítems del catálogo y en el video; tooltips en controles |
| Errores | Código `PLAYBACK_REFERENCE_REJECTED` con mensaje fijo |

## 2. Permisos y nativo (revisión)

| Plataforma | Estado |
|---|---|
| Android | Solo `INTERNET`; cleartext solo en **debug**; release sin cleartext; `allowBackup=false` |
| iOS | ATS sin `NSAllowsArbitraryLoads`; `NSAllowsLocalNetworking` para API local. Streams HTTP de XUI en iOS **no** pasan ATS (riesgo residual) |

## 3. Validación automatizable (26/10/2026)

| Comando | Resultado |
|---|---|
| `flutter analyze` | Sin issues |
| `flutter test` | 28 pruebas aprobadas |

Casos cubiertos: rechazo de playback sin dejar sesión de stream, redacción de URL, logout limpia estado, catálogo ante fallos.

## 4. Riesgos residuales (no cerrados)

1. Reproducción continua no verificada en emulador/celular físico.
2. iOS + HTTP de XUI requiere decisión de infraestructura (HTTPS o excepción ATS acotada).
3. El teléfono debe alcanzar el host de streams además de `10.10.0.31`.
4. Sin inspección de APK/IPA ni revisión formal de dependencias CVE en esta corrida.
5. Checklist de producción en `Medidas de seguridad.md` §17 permanece sin marcar.

## 5. Criterio de cierre de esta fase

Cumplido para **código y pruebas de host**. No se declara la app lista para producción ni para celular real (fase 5).

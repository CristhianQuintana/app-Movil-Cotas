# Requisitos no funcionales

**Objetivo:** registrar restricciones de calidad con la evidencia que existe. Sin umbrales inventados.  
**Fuente de intención:** `Document/01_Analisis/Requerimientos no funcionales.md`.  
**Fecha:** 23 de noviembre de 2026.

| ID | Enunciado original (resumen) | Cómo se verifica | Estado |
| --- | --- | --- | --- |
| RNF-SEC-001 | Producción por HTTPS, sin bajar a HTTP en silencio | `AppConfig` exige HTTPS fuera de desarrollo. Cleartext Android solo para el host interno de `network_security_config.xml`. El login de línea usa un origen HTTP de red interna definido en código | Parcial: la API pública es HTTPS; el origen de línea es HTTP a propósito |
| RNF-SEC-002 | La autorización vive en el servidor | LOGIN: `POST /playback/authorizations`. STREAM CODE: el panel acepta o rechaza el handshake | Implementada en el cliente; el servidor no se auditó aquí |
| RNF-SEC-003 | Sin secretos de infraestructura en el paquete | `test/secret_scan_test.dart` existe. Los client ID de Google están en `google_oauth.dart` y el propio archivo dice que no son secretos. No hay `.env` con claves | Parcial. La prueba no se ejecutó en esta auditoría |
| RNF-SEC-004 | Expiración, cierre y revocación | Refresh, logout y `DELETE /devices/{id}` | Implementada |
| RNF-SEC-005 | No persistir contraseñas ni tokens en claro | Tokens y contraseñas IPTV en `flutter_secure_storage`. La contraseña de la cuenta no se guarda. Las de línea y Xtream sí, cifradas por el almacén | Parcial frente al texto «no persistir contraseñas» |
| RNF-SEC-006 | Logs sin credenciales ni tokens | `SafeLogger` redacta. El reproductor no imprime la ruta del stream | Implementada en código; no se revisó un log de dispositivo |
| RNF-SEC-007 | Permisos mínimos | Ver [permisos](../07-security/permisos-y-privacidad.md). iOS declara cámara para QR aunque la UI de escaneo no está | Parcial |
| RNF-SEC-008 | Dependencias revisadas antes de release | No hay informe de `flutter pub outdated` ni de CVE en el repo | Pendiente |

## Rendimiento

El documento original pide medir arranque y navegación antes de fijar objetivos. **No hay mediciones en este repositorio** (tiempos, FPS, memoria). No se afirma cumplimiento.

Lo que sí existe:

- Tres perfiles (`high`, `balanced`, `low`) en `lib/core/performance/`. Ajustan decodificación de imagen y buffer del reproductor. No acortan la animación de las tarjetas de acceso.
- Caché de imágenes limitada en `main.dart`: 80 imágenes o 48 MB.
- Intro de marca de al menos 5 segundos (`BrandIntroOverlay.minimumOnScreen`), solapada con el arranque.
- `StartupClock` marca hitos; no hay informe de esos tiempos en `Document/`.

Verificación: `No verificada` en dispositivo. Pruebas de perfil: `test/performance_system_test.dart` (existente, no ejecutada aquí).

## Compatibilidad

- Android mínimo declarado: API 24.
- iOS mínimo: el del proyecto Flutter (`IPHONEOS_DEPLOYMENT_TARGET` en el proyecto Xcode). No se copia un número que no se haya leído como constante única; ver el proyecto. Estado del valor exacto: confirmar en `ios/Runner.xcodeproj` al abrir el proyecto. Esta auditoría no extrajo un único número porque Flutter lo genera en el pbxproj.
- Dispositivos físicos probados y su resultado: `No identificado` en el repo. No se declara una lista de modelos compatibles.

## Mantenibilidad

Hay separación por features (`presentation`, `application`, `data`, `domain`) y `flutter_lints`. No hay evidencia en esta auditoría de que `dart format` o `flutter analyze` se hayan corrido como puerta de release. El workflow de Codemagic no ejecuta el analizador.

## Disponibilidad

Timeouts de conexión y lectura en `AppConfig` (`connectTimeout`, `receiveTimeout`). Errores HTTP, timeout y cuerpo malformado tienen tipos en `app_failure.dart`. Reintentos: el cliente marca `allowRetry` en algunas lecturas. No hay un número de reintentos documentado como política de producto más allá del código.

## Privacidad

No hay SDK de analítica en `pubspec.yaml`. Datos tratados: ver [permisos y privacidad](../07-security/permisos-y-privacidad.md). Política de retención corporativa: `Pendiente de confirmación` (no está en el repo).

## Accesibilidad

No hay requisitos de accesibilidad en el documento de RNF más allá de estados claros. No se auditó TalkBack ni VoiceOver. Estado: `No verificada`.

## Distribución

Release Android usa firma debug. Workflow iOS genera IPA sin firmar. Canales de tienda: `Pendiente de confirmación`.

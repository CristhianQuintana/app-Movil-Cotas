# Contexto del proyecto — Aplicación móvil COTAS IPTV

**Organización:** COTAS PERU S.A.C.  
**Producto:** Cliente móvil IPTV  
**Plataformas:** Android e iOS  
**Framework:** Flutter / Dart  
**Backend:** API central COTAS basada en NestJS  
**Estado:** definición inicial previa a implementación · versión 1.0

## 1. Propósito

Desarrollar una aplicación móvil para que los clientes autorizados de COTAS puedan iniciar sesión, consultar el catálogo IPTV disponible —canales en vivo, películas y series— y reproducir contenido autorizado.

La aplicación móvil comparte la API central de COTAS con el panel administrativo y los clientes de televisión. El cliente móvil no debe conectarse directamente a PostgreSQL, XUI, Astra ni VOD. Las reglas de autenticación, autorización y acceso al contenido deben aplicarse en el backend.

## 2. Alcance inicial

- Inicio y cierre de sesión.
- Gestión de la sesión de usuario según el contrato de la API.
- Consulta del catálogo autorizado.
- Navegación por canales en vivo, películas, series y categorías, cuando estén disponibles en la API.
- Consulta de detalle de contenido.
- Solicitud de autorización o datos de reproducción al backend.
- Reproducción de contenido compatible en Android e iOS.
- Manejo de estados de carga, vacío, error, desconexión y sesión expirada.
- Configuración por entorno y distribución de versiones.
- Registro técnico mínimo, sin credenciales ni tokens.

El soporte real de protocolos, códecs, DRM, subtítulos, audio, casting y reproducción en segundo plano debe confirmarse antes de comprometerlo. No se presume que todos esos comportamientos estén disponibles en la API o en las fuentes de contenido.

## 3. Usuarios

### Cliente autenticado

Usuario que cuenta con credenciales y permisos válidos para acceder a la plataforma. Puede consultar el contenido que le autorice el backend y reproducirlo según su plan y las reglas del servicio.

No se incluyen funciones administrativas en esta aplicación móvil. La administración central se realizará mediante el panel web correspondiente.

## 4. Arquitectura de alto nivel

```mermaid
flowchart LR
  U[Usuario] --> APP[App Flutter Android / iOS]
  APP -->|HTTPS / REST JSON| API[API central COTAS - NestJS]
  API --> AUTH[Autenticación y autorización]
  API --> DB[(PostgreSQL mediante backend)]
  API --> IPTV[XUI / Astra / VOD]
  API --> PLAY[Datos o autorización de reproducción]
  PLAY --> APP
```

La conexión de la aplicación con la API se realiza por HTTPS. La API central aplica la autorización y encapsula las integraciones internas. La aplicación no contiene credenciales de servicios internos.

## 5. Stack de referencia

| Área | Tecnología propuesta | Estado |
|---|---|---|
| Framework móvil | Flutter | Definido para Android e iOS |
| Lenguaje | Dart | Definido por Flutter |
| Backend | NestJS / TypeScript | API central compartida |
| API | REST / JSON sobre HTTPS | Propuesto; confirmar contrato |
| Persistencia del backend | PostgreSQL | Gestionada por el backend |
| ORM backend | Prisma, si continúa siendo la opción del backend | Confirmar en repositorio |
| Reproductor | Plugin Flutter compatible con las plataformas y protocolos requeridos | Selección pendiente de prueba técnica |
| Estado de UI | Solución simple o librería existente del proyecto | Elegir según complejidad; no añadir por defecto |
| Pruebas | Flutter test; integración y E2E según herramientas adoptadas | Propuesto |
| Distribución | Google Play / App Store o distribución interna autorizada | Definir con COTAS |

## 6. Principios de arquitectura

1. La API central COTAS es la única interfaz de negocio para la app.
2. El backend es la fuente de verdad para identidad, permisos, catálogo y autorización de reproducción.
3. El frontend móvil no contiene secretos de infraestructura.
4. Las funciones compartidas con TV y panel deben usar contratos de API coherentes, pero la UI y el ciclo de vida son propios de móvil.
5. Mantener separados presentación, lógica de aplicación, acceso a datos y adaptador de reproducción.
6. No asumir compatibilidad de reproducción sin validar protocolo, códec y comportamiento en dispositivos reales.
7. Separar configuración de desarrollo, pruebas y producción.
8. Conservar evidencias de pruebas, versiones y decisiones técnicas.

## 7. Supuestos y pendientes

- Login, refresh, logout, perfil y salud quedaron confirmados contra OpenAPI 0.1.0. El detalle está en `Document/01_Analisis/Conexión con el backend y la BD.md`. Catálogo, detalle y reproducción siguen sin implementar.
- La política de sesión de la fase 1 está en `Document/planificación/decisiones.md`: el refresh se rota, la app lo hace de a uno y borra la sesión local si la renovación falla.
- Confirmar protocolos, códecs, subtítulos, DRM y formatos del contenido.
- Seleccionar y probar el reproductor Flutter para Android e iOS.
- Confirmar versiones mínimas de Android e iOS.
- Definir diseño visual, accesibilidad y orientación de pantalla.
- Confirmar si se requiere casting, descargas, PiP o reproducción en segundo plano.
- Definir distribución, firma, cuentas de tienda y proceso de actualizaciones.
- Confirmar política de privacidad, telemetría y retención de datos.

## 8. Criterio de preparación

Este documento establece el contexto inicial. El alcance debe validarse con el negocio y los contratos reales del backend antes de implementar funciones no confirmadas.

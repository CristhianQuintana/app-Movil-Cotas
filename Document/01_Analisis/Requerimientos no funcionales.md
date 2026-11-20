# Requerimientos no funcionales — App móvil COTAS IPTV

**Estado:** propuesta inicial; validar con análisis de riesgos y pruebas  
**Versión:** 1.0

## 1. Seguridad

| ID | Requerimiento | Criterio de aceptación |
|---|---|---|
| RNF-SEC-001 | Comunicación de producción por HTTPS | TLS válido; no hay downgrade silencioso a HTTP |
| RNF-SEC-002 | Autorización en backend | Cada operación protegida se valida en servidor |
| RNF-SEC-003 | No incluir secretos de infraestructura | Inspección de APK/IPA y repositorio sin claves internas |
| RNF-SEC-004 | Protección de sesión | Expiración, cierre y revocación tratados según contrato |
| RNF-SEC-005 | Almacenamiento local mínimo | No persistir contraseñas ni tokens en texto claro |
| RNF-SEC-006 | Manejo seguro de logs | Sin credenciales, tokens ni URLs firmadas |
| RNF-SEC-007 | Permisos mínimos | Permisos Android/iOS justificados por función |
| RNF-SEC-008 | Dependencias mantenidas | Revisión de vulnerabilidades antes de release |

## 2. Rendimiento y experiencia

- La UI no debe bloquearse durante llamadas HTTP o procesamiento de catálogo.
- Usar paginación o carga incremental cuando la API lo soporte.
- La reproducción debe validarse con las condiciones reales de red y los formatos disponibles.
- Definir objetivos de arranque, navegación y tiempo de respuesta tras medir en dispositivos objetivo.
- Mostrar estados de carga, vacío, error y recuperación.
- Evitar reintentos ilimitados y solicitudes duplicadas.

## 3. Compatibilidad

- Definir versiones mínimas de Android e iOS antes de implementación.
- Validar dispositivos físicos representativos de ambos sistemas.
- Verificar compatibilidad de plugins, codecs, APIs nativas y reproductor.
- No declarar soporte para dispositivos o formatos no probados.
- Revisar comportamiento ante llamadas, interrupciones, bloqueo de pantalla y cambio de app según el alcance de reproducción acordado.

## 4. Mantenibilidad

- Aplicar `dart format` y `flutter analyze`.
- Mantener dependencias identificadas y actualizables.
- Separar UI, lógica, acceso a API y reproducción.
- Evitar duplicación de configuración y manejo de errores.
- Mantener pruebas automatizadas para flujos críticos.
- Documentar versiones y decisiones técnicas.

## 5. Disponibilidad y resiliencia

- Gestionar timeout, pérdida de red, errores HTTP y respuestas malformadas.
- No dejar cargas indefinidas.
- Limitar reintentos y aplicar espera progresiva cuando corresponda.
- Liberar recursos del reproductor al cerrar o abandonar la reproducción.
- Mantener un procedimiento para retirar o corregir versiones defectuosas.

## 6. Privacidad

- Recopilar solo datos necesarios para autenticación y prestación del servicio.
- Definir si se registrarán eventos de uso, diagnósticos o historial y con qué finalidad.
- No incluir datos personales en logs sin necesidad y autorización.
- Definir retención, acceso y eliminación según las políticas de COTAS y normativa aplicable.
- Informar al usuario de los datos recogidos cuando corresponda.

## 7. Distribución y operación

- Separar entornos y credenciales.
- Proteger claves de firma de Android e iOS.
- Distribuir por canales aprobados y mantener trazabilidad de releases.
- Revisar artefactos antes de publicarlos.
- Mantener un proceso de actualización y respuesta a vulnerabilidades.
- No usar cuentas de tienda o certificados compartidos sin control de acceso.

## 8. Pendientes

Confirmar dispositivos objetivo, versiones mínimas, objetivos de rendimiento, política de telemetría, requisitos de accesibilidad, distribución y disponibilidad de protocolos de streaming.

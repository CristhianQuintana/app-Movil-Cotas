# Medidas de seguridad — App móvil COTAS IPTV

**Plataformas:** Android e iOS con Flutter  
**Estado:** requisitos propuestos; requieren análisis de riesgos y validación técnica  
**Versión:** 1.0

## 1. Propósito y alineación normativa

Definir controles de seguridad para proteger las credenciales, sesiones, catálogo y acceso a reproducción de la app móvil de COTAS.

La propuesta busca apoyar la alineación con:
- **ISO/IEC 27000:** conceptos y visión general de los sistemas de gestión de seguridad de la información.
- **ISO/IEC 27001:2022:** requisitos del SGSI, gestión de riesgos, tratamiento, evaluación y mejora.
- **ISO/IEC 27002:2022:** guía para seleccionar e implementar controles de seguridad.

Esta especificación **no es una certificación ni una declaración de conformidad**. La aplicabilidad final debe establecerse mediante evaluación de riesgos, SGSI y Declaración de Aplicabilidad de COTAS.

## 2. Principios de seguridad

1. Backend como autoridad para autenticación, autorización y acceso al contenido.
2. Mínimo privilegio y denegación por defecto.
3. HTTPS obligatorio en producción.
4. No incluir secretos internos en APK, IPA ni código Dart.
5. Minimizar datos persistidos en el dispositivo.
6. Registrar errores de forma segura sin credenciales.
7. Proteger la cadena de desarrollo, firma y distribución.
8. Verificar controles mediante pruebas y evidencia en Android e iOS.

## 3. Autenticación y credenciales

- Utilizar el endpoint oficial de autenticación de la API COTAS.
- No validar credenciales únicamente en el cliente.
- No guardar contraseñas en preferencias, archivos, bases locales, caché o logs.
- Mostrar errores de autenticación genéricos que no permitan enumerar usuarios.
- El backend debe aplicar límites de intentos, detección de abuso y controles de autenticación según riesgo.
- No incluir cuentas maestras, credenciales predeterminadas ni credenciales de prueba en releases.
- Definir recuperación de cuenta de forma segura en backend.
- No habilitar mecanismos de soporte ocultos que eludan autenticación.

## 4. Sesiones y tokens

- Definir expiración, renovación y revocación en backend.
- No colocar tokens en URLs, deep links, telemetría ni mensajes de error.
- No registrar tokens ni cabeceras de autorización.
- Persistir solo los datos de sesión necesarios.
- Evaluar almacenamiento seguro con mecanismos de plataforma en Android e iOS; no usar almacenamiento común sin evaluación.
- No asumir que ofuscar el código protege los secretos.
- Limpiar la sesión al cerrar sesión, cambiar de usuario, recibir revocación o detectar expiración.
- Evitar mostrar contenido protegido desde caché después del cierre de sesión.
- Si se usan refresh tokens, definir rotación, reutilización y revocación en backend cuando la arquitectura lo permita.

## 5. Comunicación y TLS

- Usar HTTPS para autenticación, catálogo, sesiones y reproducción en producción.
- Mantener validación de certificados y hostname.
- No desactivar TLS ni aceptar certificados inválidos para solucionar errores.
- No degradar automáticamente a HTTP.
- No transmitir secretos en query strings.
- Aplicar timeouts y reintentos limitados.
- Verificar destinos y redirecciones cuando el cliente HTTP los siga.
- Mantener configuraciones distintas para desarrollo, pruebas y producción.
- Evaluar controles adicionales de confianza de certificado solo si el modelo de amenazas lo justifica y existe un proceso de rotación; no implementar certificate pinning sin estrategia operativa.

## 6. Autorización y catálogo

- El backend valida permisos en cada endpoint protegido.
- El cliente no puede decidir por sí mismo si el usuario tiene derecho a un canal, película, serie o plan.
- Manipular IDs en la app no debe permitir acceso a recursos de otra cuenta.
- Los enlaces o tickets de reproducción deben limitarse en alcance y duración cuando sea viable.
- No incluir credenciales permanentes de XUI/Astra/VOD.
- No permitir llamadas directas desde la app a servicios internos.
- No exponer rutas internas ni detalles de infraestructura en errores.
- Aplicar controles de abuso y límites de uso en backend.

## 7. Almacenamiento local y privacidad

- Persistir solo preferencias no sensibles y datos de sesión estrictamente necesarios.
- No guardar contraseñas.
- No almacenar contenido protegido o URLs de reproducción de forma persistente salvo requisito aprobado.
- Definir qué datos se conservan al reiniciar la app, cambiar de usuario o cerrar sesión.
- No recopilar historial, identificadores de dispositivo o telemetría sin finalidad documentada y aprobación.
- Minimizar datos personales en registros y diagnósticos.
- Evitar incluir datos reales de clientes en pruebas.
- Revisar capturas de pantalla, notificaciones y vistas recientes para evitar exposición accidental de información sensible cuando sea aplicable.

## 8. Permisos y configuración nativa

### Android
- Solicitar solo permisos necesarios.
- Revisar `AndroidManifest.xml`, configuración de red y componentes exportados.
- No permitir tráfico en claro en producción salvo excepción formal, justificada y controlada.
- Desactivar depuración en release.
- Proteger keystore y contraseñas de firma.
- Revisar backup del sistema para evitar incluir datos sensibles de sesión cuando corresponda.

### iOS
- Revisar `Info.plist`, entitlements y permisos solicitados.
- Configurar ATS/HTTPS de acuerdo con las políticas de seguridad; no agregar excepciones amplias.
- Proteger certificados y perfiles de firma.
- Revisar qué datos pueden entrar en backups y el almacenamiento usado para la sesión.
- Desactivar diagnósticos sensibles en release y evitar secretos en logs.

## 9. Reproducción multimedia

- Iniciar reproducción solo tras obtener autorización o datos válidos del backend.
- Confirmar protocolo, códecs, DRM y restricciones de licencia antes de declarar compatibilidad.
- No registrar URLs firmadas, tickets ni cabeceras de reproducción.
- Detener y liberar recursos al salir, cerrar sesión o cambiar de contenido.
- Manejar interrupciones, pérdida de red y expiración de URL de forma controlada.
- Si se requiere DRM, documentar el sistema, licencias y soporte por plataforma como requisito separado; HTTPS no sustituye DRM.
- No almacenar streams ni eludir controles de acceso del proveedor.

## 10. Seguridad del código y dependencias

- Mantener Flutter, Dart y plugins en versiones soportadas.
- Revisar dependencias directas y transitivas antes de release.
- Evitar plugins abandonados o de procedencia dudosa.
- Validar estructura y tamaño de respuestas de API.
- Evitar ejecución de código remoto dinámico.
- No usar ofuscación como sustituto de gestión de secretos.
- Aplicar análisis estático, revisión de código y pruebas de seguridad según el proceso del equipo.
- Mantener un inventario de componentes y corregir vulnerabilidades según severidad.

## 11. Logs, errores y telemetría

- No registrar contraseñas, tokens, cookies, URLs firmadas ni datos de autenticación.
- Registrar solo códigos de error, operación, versión y un identificador de correlación no secreto cuando sea útil.
- No mostrar stack traces o respuestas completas de servidor al usuario.
- Deshabilitar logs verbosos en release.
- Sanear registros antes de compartirlos con soporte.
- Definir finalidad, retención, acceso y eliminación de telemetría.
- Restringir el acceso a logs de backend y protegerlos contra alteración.

## 12. Firma, distribución y actualizaciones

- Proteger keystore Android, certificados y perfiles iOS.
- No almacenar claves privadas en el repositorio.
- Restringir el acceso a cuentas de desarrollador y canales de publicación.
- Verificar que cada artefacto corresponde al commit aprobado.
- Mantener trazabilidad de versión, firma, fecha y responsable.
- Revisar permisos y contenido de APK/AAB e IPA antes de distribución.
- Tener un procedimiento para pausar distribución, corregir vulnerabilidades y publicar una versión nueva.
- No compartir certificados o contraseñas de firma por canales no autorizados.

## 13. Seguridad del backend requerida

La seguridad del cliente depende de la API central. El backend debe:
- Autenticar y autorizar cada endpoint protegido.
- Aplicar validación de entrada y límites de tasa.
- Gestionar secretos de PostgreSQL y XUI/Astra/VOD fuera de los clientes.
- Controlar expiración y revocación de sesión.
- Registrar eventos relevantes sin secretos.
- Aplicar acceso mínimo a base de datos y servicios internos.
- Gestionar vulnerabilidades, copias de seguridad e incidentes.
- Controlar autorización y caducidad de los datos de reproducción.

## 14. Modelo de amenazas mínimo

| Amenaza | Impacto | Controles principales |
|---|---|---|
| Extracción de token del dispositivo | Suplantación de cuenta | Almacenamiento seguro, tokens de corta duración, revocación |
| Interceptación de tráfico | Robo de credenciales/sesión | HTTPS y validación TLS |
| Manipulación de cliente | Acceso no autorizado | Autorización en backend |
| Secretos dentro del paquete | Compromiso de servicios internos | No incluir secretos; inspección de artefactos |
| Reutilización de URL de stream | Acceso no autorizado al contenido | Tickets limitados y expiración |
| Plugin vulnerable | Explotación de la app | Inventario, revisión y actualización |
| Logs sensibles | Fuga de datos | Minimización y saneamiento |
| Dispositivo compartido | Acceso al usuario anterior | Cierre de sesión y limpieza de datos |
| Configuración nativa insegura | Mayor superficie de ataque | Revisión de permisos, ATS y configuración de red |
| Distribución comprometida | Instalación de build malicioso | Firma, cuentas protegidas y trazabilidad |

## 15. Matriz orientativa de alineación ISO

| Área | Medida de la app móvil | Relación temática con ISO/IEC 27002:2022 | Evidencia |
|---|---|---|---|
| Gestión de activos | Inventario de apps, paquetes, datos y dependencias | Inventario y clasificación de activos | Inventario aprobado |
| Identidad y acceso | Login, sesión, autorización backend | Identidad, información de autenticación y control de acceso | Contratos y pruebas |
| Criptografía | HTTPS/TLS y protección de secretos | Uso de criptografía y gestión de claves | Configuración TLS y proceso de claves |
| Desarrollo seguro | Revisión de código y dependencias | Ciclo de vida seguro y codificación segura | Reportes y revisiones |
| Vulnerabilidades | Actualización de Flutter/plugins | Gestión de vulnerabilidades técnicas | Inventario y reportes |
| Registro | Logs saneados y telemetría mínima | Registro y monitoreo | Política y ejemplos saneados |
| Incidentes | Proceso de reporte y corrección | Preparación y gestión de incidentes | Procedimiento y simulacros |
| Continuidad | Retirada de versión y recuperación del servicio | Continuidad de seguridad y preparación TIC | Plan y evidencias |
| Proveedores | Evaluación de plugins, hosting y tiendas | Seguridad de proveedores | Evaluaciones pertinentes |
| Privacidad | Minimización y retención de datos | Protección de datos personales según aplicabilidad | Inventario y política de retención |

La matriz es orientativa y temática, no una declaración formal de cumplimiento control por control. ISO/IEC 27001 requiere gestionar riesgos dentro de un SGSI, definir controles aplicables y conservar evidencia. COTAS debe determinar su Declaración de Aplicabilidad y aprobación de riesgos.

## 16. Pruebas de seguridad requeridas

| ID | Prueba | Resultado esperado |
|---|---|---|
| SEC-M-001 | Buscar secretos en código y APK/IPA | No aparecen credenciales internas ni claves privadas |
| SEC-M-002 | Revisar tráfico de login/API | HTTPS válido; sin secretos en URL |
| SEC-M-003 | Endpoint protegido sin sesión | Backend deniega acceso |
| SEC-M-004 | Alterar identificador de contenido | Backend comprueba autorización |
| SEC-M-005 | Cierre de sesión y reapertura | No se recupera contenido protegido sin sesión |
| SEC-M-006 | Revisar almacenamiento local | No hay contraseña ni tokens en texto claro |
| SEC-M-007 | Revisar logs | No contienen tokens, contraseñas ni URLs firmadas |
| SEC-M-008 | Revisar permisos Android/iOS | Solo permisos justificados |
| SEC-M-009 | Revisar dependencias | Hallazgos identificados y tratados |
| SEC-M-010 | Contenido no autorizado | Reproducción no comienza |
| SEC-M-011 | TLS inválido o API caída | No se desactiva TLS ni se degrada a HTTP |
| SEC-M-012 | Cierre del reproductor | Recursos y stream se detienen de forma controlada |
| SEC-M-013 | Inspección de release | Firma y versión corresponden a build aprobado |
| SEC-M-014 | Revisión de telemetría | No recopila datos no aprobados |

## 17. Criterios mínimos antes de producción

- [ ] Login y sesión probados en Android e iOS.
- [ ] HTTPS y validación TLS verificados.
- [ ] Autorización del backend validada para catálogo y reproducción.
- [ ] No hay secretos en código, paquetes ni logs.
- [ ] Almacenamiento de sesión revisado.
- [ ] Permisos y configuración nativa justificados.
- [ ] Dependencias revisadas y vulnerabilidades críticas tratadas.
- [ ] Reproducción probada con protocolos/códecs reales en ambos sistemas.
- [ ] Firma y distribución protegidas.
- [ ] Casos críticos ejecutados y evidencia conservada.
- [ ] Riesgos residuales documentados y aprobados.

## 18. Referencias

- ISO/IEC 27000: familia de normas de sistemas de gestión de seguridad de la información; confirmar edición vigente en el catálogo oficial de ISO.
- ISO/IEC 27001:2022 — Information security management systems — Requirements.
- ISO/IEC 27002:2022 — Information security controls.
- OWASP MASVS — guía complementaria de verificación de seguridad para aplicaciones móviles.
- OWASP Mobile Application Security Testing Guide (MASTG) — guía complementaria para pruebas móviles.

Las normas ISO completas están protegidas por derechos de autor. Este documento es una propuesta técnica y no reproduce el texto normativo.

## 19. Pendientes de aprobación

- El mecanismo de sesión de la fase 1 está elegido y documentado en `Document/planificación/decisiones.md` (DEC-MOV-03 a DEC-MOV-07). Falta la aprobación formal de producto y de seguridad.
- MFA de cliente: no aplica a esta app. El alta MFA queda en operadores y administradores, fuera del cliente.
- Definir privacidad, telemetría y retención.
- Confirmar requisitos DRM/licencias y protocolos.
- Confirmar versiones mínimas de Android/iOS. El piso provisional es API 24 e iOS 15.
- Asignar responsables de riesgos y controles.
- Aprobar distribución, firma y respuesta a vulnerabilidades.

## 20. Controles aplicados en la fase 1

Estos controles existen en el código del 22 de octubre de 2026. No cierran la sección 17: no hubo celular, APK, IPA ni API en ejecución.

- La contraseña solo viaja en el cuerpo de `POST /api/v1/auth/login` y no se escribe en el almacén ni en el texto de la sesión.
- Access token y refresh token van a `flutter_secure_storage`. Android usa el cifrado por defecto del paquete (AES-GCM y llavero del sistema). iOS usa el llavero de este dispositivo, sin sincronizar.
- `android:allowBackup` está en falso. El tráfico en claro del manifiesto principal (release) está en falso. El network security config de **debug** permite cleartext mientras el backend de pruebas habla HTTP (`10.10.0.31` / LAN). Se revoca cuando exista HTTPS delante de Compose.
- iOS mantiene ATS. La excepción es `NSAllowsLocalNetworking` para el backend local. No hay excepción de dominio amplio.
- El permiso Android de esta fase es `INTERNET`.
- El cliente no sigue redirecciones y rechaza una consulta que lleve token, contraseña o autorización.
- Un enrolamiento MFA no conserva el `enrollmentToken`. El mensaje visible es el mismo que el de credenciales inválidas.
- El refresh es de un solo vuelo. Si falla, se borra la sesión local.
- Los logs de depuración redactan contraseña, tokens y el encabezado Bearer. En release el registrador queda apagado.
- No hay telemetría. No hay cadena de conexión a PostgreSQL ni credencial de XUI en `lib/`.
- La URL de playback no se persiste ni se registra; se limpia al salir del reproductor o al cerrar sesión.
- El shell autenticado usa un `Navigator` propio para que el reproductor no quede en el stack tras logout.

### Riesgos residuales (fase 4)

- Streams XUI por HTTP: en Android debug el cleartext está permitido; en iOS ATS puede bloquearlos hasta HTTPS o excepción acotada.
- Sin inspección de APK/IPA ni prueba formal en dispositivo en esta fecha.

La lista de la sección 17 permanece sin marcar.

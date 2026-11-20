# Informe de pruebas — App móvil COTAS IPTV

**Plataformas:** Android e iOS con Flutter  
**Estado:** plan de dispositivo todavía pendiente. Hay una corrida automatizada en host, registrada en la sección 10.  
**Versión:** 1.1

## 1. Objetivo

Definir pruebas funcionales, integración, reproducción, seguridad y distribución para la app móvil. Todos los casos se ejecutarán y registrarán por separado en Android e iOS cuando aplique.

## 2. Tipos de prueba

- Unitarias: validaciones, mapeo de errores y lógica de dominio.
- Widget: pantallas, formularios, carga, vacío y error.
- Integración: API, sesión, catálogo y autorización.
- End-to-end: flujos completos en dispositivos.
- Reproducción: protocolos, códecs, interrupciones y ciclo de vida.
- Seguridad: sesión, tráfico, artefactos, permisos y logs.
- Release: firma, instalación y actualización.

## 3. Casos funcionales

| ID | Caso | Resultado esperado | Android | iOS |
|---|---|---|---|---|
| MOV-001 | Inicio sin sesión | Mostrar login | Pendiente | Pendiente |
| MOV-002 | Login válido con API de pruebas | Sesión válida y acceso al catálogo | Host API: aprobado 23/10/2026 (login+me; catálogo pendiente fase 2). Dispositivo: pendiente | Pendiente |
| MOV-003 | Login inválido | Error controlado; no crear sesión | Pendiente | Pendiente |
| MOV-004 | API no disponible en login | Error sin bloquear UI | Pendiente | Pendiente |
| MOV-005 | Cierre de sesión | Limpiar sesión y bloquear vistas protegidas | Pendiente | Pendiente |
| MOV-006 | Sesión expirada/revocada | Aplicar política de sesión | Pendiente | Pendiente |
| MOV-007 | Catálogo autenticado | Mostrar datos reales autorizados | Host: widget+contrato 23/10/2026. Emulador: pendiente | Pendiente |
| MOV-008 | Catálogo vacío | Estado vacío | Cubierto en UI (`catalog-empty`); evidencia dispositivo pendiente | Pendiente |
| MOV-009 | Error/timeout de catálogo | Mensaje y reintento controlado | Cubierto en controlador + botón reintentar; dispositivo pendiente | Pendiente |
| MOV-010 | Detalle de canal/película/serie | Mostrar datos de API | Pendiente | Pendiente |
| MOV-011 | Selección de contenido autorizado | Solicitar autorización/datos de reproducción | Host: `playback_test` 26/10/2026. Dispositivo pendiente | Pendiente |
| MOV-012 | Contenido autorizado y compatible | Reproducir correctamente | Código listo; evidencia emulador/dispositivo pendiente | Pendiente |
| MOV-013 | Contenido no autorizado | No iniciar reproducción | Host aprobado (rechazo sin autorización) | Pendiente |
| MOV-014 | Salida del reproductor | Detener y liberar recursos | Cubierto en código (dispose/clear); dispositivo pendiente | Pendiente |
| MOV-015 | Pérdida de red durante reproducción | Error controlado y estado coherente | Pendiente | Pendiente |
| MOV-016 | Respuesta API malformada | No cerrar inesperadamente | Pendiente | Pendiente |
| MOV-017 | Interrupción del sistema (llamada, bloqueo, background) | Aplicar política de reproducción definida | Pendiente | Pendiente |
| MOV-018 | Reabrir la app | Estado de sesión conforme a política | Pendiente | Pendiente |

## 4. Casos específicos Android

| ID | Caso | Resultado esperado | Estado |
|---|---|---|---|
| AND-MOV-001 | Instalación limpia de build de prueba | Instala y abre | Pendiente |
| AND-MOV-002 | Permisos declarados | Solo permisos justificados | Pendiente |
| AND-MOV-003 | Inspección APK/AAB | Sin secretos ni credenciales internas | Pendiente |
| AND-MOV-004 | Reproducción y ciclo de vida | Pausa/retorno/salida sin recursos colgados | Pendiente |
| AND-MOV-005 | Firma de release | Artefacto firmado por mecanismo autorizado | Pendiente |

## 5. Casos específicos iOS

| ID | Caso | Resultado esperado | Estado |
|---|---|---|---|
| IOS-MOV-001 | Instalación desde canal de prueba | Instala y abre | Pendiente |
| IOS-MOV-002 | Revisión de permisos/Info.plist | Solo permisos necesarios y textos adecuados | Pendiente |
| IOS-MOV-003 | Inspección IPA/configuración | Sin secretos internos | Pendiente |
| IOS-MOV-004 | Reproducción y ciclo de vida | Manejo correcto de interrupciones y retorno | Pendiente |
| IOS-MOV-005 | Firma y provisioning | Artefacto firmado y autorizado | Pendiente |

## 6. Pruebas de seguridad

| ID | Caso | Resultado esperado | Estado |
|---|---|---|---|
| SEC-MOV-001 | Buscar secretos en repositorio y paquetes | Sin credenciales de BD/XUI/Astra/VOD ni claves privadas | Pendiente |
| SEC-MOV-002 | Tráfico de autenticación | HTTPS y sin credenciales en URL | Pendiente |
| SEC-MOV-003 | Endpoint protegido sin sesión | Backend deniega acceso | Pendiente |
| SEC-MOV-004 | Recurso no autorizado | Backend deniega reproducción | Pendiente |
| SEC-MOV-005 | Cierre de sesión y reapertura | No recuperar contenido protegido sin sesión | Pendiente |
| SEC-MOV-006 | Inspección de logs | Sin contraseñas, tokens ni URLs firmadas | Pendiente |
| SEC-MOV-007 | Revisión de dependencias | Hallazgos identificados y tratados | Pendiente |
| SEC-MOV-008 | Revisión de permisos nativos | Permisos mínimos y justificados | Pendiente |
| SEC-MOV-009 | TLS inválido o fallo de conexión segura | No desactivar validación ni degradar a HTTP | Pendiente |
| SEC-MOV-010 | Datos de sesión en almacenamiento local | Almacenamiento acorde con la política aprobada | Pendiente |

## 7. Matriz de dispositivos

| Plataforma | Dispositivo/modelo | Versión OS | Versión app | Resultado |
|---|---|---|---|---|
| Android | Por confirmar | Por confirmar | Por confirmar | Pendiente |
| iOS | Por confirmar | Por confirmar | Por confirmar | Pendiente |

Probar emuladores y hardware real por separado. La reproducción debe validarse con dispositivos y redes representativos.

## 8. Evidencia por prueba

Registrar ID, fecha/hora, commit, versión app, dispositivo, OS, entorno API, precondiciones, pasos, esperado, observado, estado, evidencia saneada y defecto asociado. Estados permitidos: Aprobado, Fallido, Bloqueado y No ejecutado.

No incluir contraseñas, tokens, cookies ni datos personales innecesarios en la evidencia.

## 9. Criterios de salida

- Login, sesión y catálogo probados con API de pruebas.
- Autorización de reproducción comprobada.
- Reproducción validada en Android e iOS para protocolos/códecs requeridos.
- Navegación y ciclo de vida probados en ambos sistemas.
- Sin secretos en paquetes ni logs.
- Defectos bloqueantes corregidos o aceptados formalmente.
- Evidencia almacenada y resultados diferenciados por plataforma.
- Las funciones no probadas permanecen como pendientes.

**Nota:** las columnas Android e iOS de las secciones 3 a 7 siguen pendientes de dispositivo. No se marcan aprobadas por una prueba de host.

## 10. Ejecución automatizada en host — 22 de octubre de 2026

**Entorno.** Windows, SDK Dart del `pubspec.yaml` (`^3.13.3`), sin emulador y sin celular. La API de desarrollo `http://127.0.0.1:3100` no aceptó conexión, así que estas pruebas usan un doble HTTP que responde el contrato OpenAPI 0.1.0. No sustituyen MOV-002 contra una cuenta real ni la matriz de dispositivos.

**Comandos y resultado**

| Comando | Resultado |
|---|---|
| `dart format --output=none --set-exit-if-changed lib test` | 31 archivos, 0 cambios |
| `flutter analyze` | Sin issues |
| `flutter test` | 23 pruebas aprobadas |

**Casos cubiertos en host**

| ID de informe | Prueba | Observado |
|---|---|---|
| MOV-001 | `widget_test`: API y base listas | Muestra el formulario de ingreso |
| MOV-003 | Contrato de enrolamiento MFA | No se crea sesión ni se guarda el token de enrolamiento. Un 401 de contraseña incorrecta todavía no tiene prueba propia |
| MOV-004 | Widget con base caída y cliente que rechaza TLS en `api_client_test` | Con la base caída no se abre el ingreso y no se muestra el cuerpo crudo. Un fallo TLS no pasa a HTTP. El login con la API caída sigue sin prueba de widget |
| MOV-005 | Contrato de logout y widget de cierre | El almacén local se limpia aunque el logout responda 500; la pantalla vuelve al formulario |
| MOV-006 | Contrato de refresh fallido | Se borra la sesión local y no se reintenta el refresh viejo |
| MOV-016 | Cuerpo demasiado grande o malformado en `api_client_test` | La respuesta no se acepta |
| MOV-018 | Sin prueba de reapertura | El ingreso en la misma ejecución muestra el perfil y el cierre vuelve al formulario. Reabrir la app con una sesión ya guardada no se ejecutó |
| SEC-MOV-001 | `secret_scan_test` sobre `lib/` | No aparecen cadenas de XUI, PostgreSQL ni claves privadas en el código del cliente |
| SEC-MOV-002 | `api_client_test` | No hay credenciales en la consulta y no se siguen redirecciones. El tráfico real HTTPS queda pendiente |
| SEC-MOV-006 | `security_basics_test` | Contraseñas y tokens se redactan; `toString` de la sesión no incluye los tokens |
| SEC-MOV-009 | Configuración y cliente HTTP | HTTP solo en desarrollo y solo a loopback o `10.0.2.2`; un fallo de certificado no se degrada |
| SEC-MOV-010 | Almacén en memoria en pruebas y `SecureSessionStore` en la app | Una sesión incompleta se descarta. La inspección del llavero en un dispositivo sigue pendiente |

Los casos de catálogo, reproducción, APK, IPA y dispositivo permanecen pendientes. MOV-002 quedó parcialmente aprobado en host (sección 12).

## 11. Desbloqueo de integración real — 23 de octubre de 2026

El backend entregó el reporte de conexión (`Document/01_Analisis/Reporte de conexión backend.md`). Con eso dejan de estar bloqueados por **contrato**:

- Orígenes: `http://127.0.0.1:3100` y `http://10.10.0.31:3100` (HTTP temporal).
- Política de sesión (900 s / 7 días / rotación / familia ante reutilización).
- Rate limit `RATE_LIMITED` (10/min en login y refresh).

## 12. Humo contra API real — 23 de octubre de 2026

**Entorno.** Host Windows. Orígenes alcanzables:

| Origen | `GET /health/live` | `GET /health/ready` |
|---|---|---|
| `http://127.0.0.1:3100` | 200 `ok` | 200 `database=up` |
| `http://10.10.0.31:3100` | 200 `ok` | 200 `database=up` |

**Flujo de sesión** (mismo día, contra `127.0.0.1:3100`, línea XUI de cliente entregada por canal aparte; **sin** registrar contraseña ni tokens aquí):

| Paso | Resultado |
|---|---|
| `POST /api/v1/auth/login` | 200, `type=authenticated`, `expiresIn=900`, `tokenType=Bearer` |
| `GET /api/v1/auth/me` | 200, `role=CUSTOMER`, `mfaEnabled=false` |
| `POST /api/v1/auth/logout` | 204 |
| Refresh tras logout | 401 (sesión revocada; esperado) |

**Pendiente.** Login desde emulador o celular con la app Flutter, y catálogo (fase 2).

## 13. Alineación con el informe general multiplataforma — 23 de octubre de 2026

Documento: `Document/01_Analisis/Informe general de conectividad.md`.

La app móvil cumple en host **conectividad + autenticación + sesión + listado de catálogo** (fase 2). Falta dispositivo objetivo y reproducción (fase 3) para el criterio corporativo de “lista para pruebas integrales”.

`API_BASE_URL` para pruebas internas: `http://10.10.0.31:3100` (origen solo; no incluir `/api/v1`).

## 14. Catálogo en host — 23 de octubre de 2026

| Comando | Resultado |
|---|---|
| `flutter analyze` | Sin issues |
| `flutter test` | 25 pruebas aprobadas |

Incluye parseo live/vod, renovación ante 401 en catálogo, y widget login → grilla de canales → logout.

## 15. Playback y resiliencia en host — 26 de octubre de 2026

| Comando | Resultado |
|---|---|
| `flutter analyze` | Sin issues |
| `flutter test` | 28 pruebas aprobadas |

| ID | Observado en host |
|---|---|
| MOV-011 / MOV-013 | Authorize OK parsea HLS; rechazo `PLAYBACK_REFERENCE_REJECTED` no deja autorización |
| SEC-MOV-006 | URL de stream redactada; `toString` de autorización sin host/secretos |
| MOV-005 / fase 4 | Logout limpia catálogo y playback; Navigator autenticado aislado |

Pendiente de dispositivo: MOV-012 continuo, AND/IOS de instalación, SEC de APK/IPA.

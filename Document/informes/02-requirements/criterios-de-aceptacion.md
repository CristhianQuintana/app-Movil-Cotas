# Criterios de aceptación

**Objetivo:** reunir criterios definidos y separarlos de las pruebas ejecutadas.  
**Fecha:** 23 de noviembre de 2026.

Ningún criterio de esta tabla tiene resultado observado en dispositivo durante esta auditoría. La columna «Resultado observado» es `No ejecutado` salvo que se cite un test automatizado, y aun así ese test **no se lanzó** al redactar este documento.

| ID | Relación | Precondiciones | Pasos | Esperado | Observado | Estado del criterio | Evidencia |
| --- | --- | --- | --- | --- | --- | --- | --- |
| CA-001 | HU-MOV-001 | API disponible, cuenta válida | Entrar con correo y contraseña | Se llega al selector STREAM CODE / LOGIN | No ejecutado | Definido | `CotasAccountLoginPage` |
| CA-002 | HU-MOV-001 | Cuenta inválida | Enviar credenciales incorrectas | Error genérico, sin entrar | No ejecutado | Definido | mensajes de `app_failure.dart` |
| CA-003 | HU-MOV-001 | — | Revisar logs tras login | La contraseña de cuenta no se imprime | No ejecutado | Definido | `SafeLogger` |
| CA-004 | HU-MOV-002 | Sesión de cuenta abierta | Cerrar sesión desde el selector y confirmar | Vuelve al login; atrás no muestra el catálogo | No ejecutado | Definido | `confirmSignOutDialog`, `logout` |
| CA-005 | HU-MOV-003 | Access token vencido y refresh válido | Llamar a un endpoint autenticado | Se renueva y la llamada sigue | No ejecutado | Definido | `ApiClient` |
| CA-006 | HU-MOV-004 | LOGIN conectado | Abrir canales | Lista de la API o vacío/error | No ejecutado | Definido | `CatalogHomePage` |
| CA-007 | HU-MOV-005 | LOGIN o STREAM CODE | Abrir películas | Pósters y títulos del origen | No ejecutado | Definido | ambas homes |
| CA-008 | HU-MOV-006 | STREAM CODE | Abrir una serie | Lista de episodios, sin pantalla de error de lista fija | No ejecutado | Definido | `XtreamSeriesPage` ordena una lista nueva |
| CA-009 | HU-MOV-007 | Catálogo cargado | Escribir en Buscar | Solo títulos que contienen el texto | No ejecutado | Definido | filtro en memoria |
| CA-010 | HU-MOV-008 | LOGIN | Abrir una película | Hay autorización y luego video, o error controlado | No ejecutado | Definido | `playback/authorizations` |
| CA-011 | HU-MOV-008 | STREAM CODE | Abrir un canal | La URL la arma el cliente Xtream | No ejecutado | Definido | `XtreamClient.streamUri` |
| CA-012 | HU-MOV-009 | Reproducción en curso | Atrás | El audio se detiene | No ejecutado | Definido | `PlayerPage.dispose` |
| CA-013 | HU-MOV-010 | Sin red | Abrir catálogo o reintentar | Mensaje y UI usable | No ejecutado | Definido | `NetworkFailure` |
| CA-014 | HU-MOV-011 | STREAM CODE guardado | Inspeccionar el índice de descargas | No contiene URL ni contraseña | No ejecutado | Definido | `DownloadRecord` |
| CA-015 | HU-MOV-012 | API vacía | Entrar a una sección sin ítems | Estado vacío, no un error falso | No ejecutado | Definido | textos `iptvEmptySection` |
| CA-016 | Sin HU | Cuenta iniciada, STREAM CODE guardado | Salir y pulsar STREAM CODE otra vez | Aparecen Administrar conexiones y Nueva conexión; no entra solo | No ejecutado | Definido por el comportamiento actual del código | `IptvMethodPage._select` ya no llama a reanudar Xtream |
| CA-017 | Sin HU | Dentro de STREAM CODE | Desconectar servicio y confirmar | El servidor desaparece de la lista y se vuelve al acceso STREAM CODE | No ejecutado | Definido | `unlinkXtream` |
| CA-018 | Sin HU | Dentro de STREAM CODE | Salir y confirmar | Se vuelve al selector y el servidor sigue en la lista | No ejecutado | Definido | `leaveXtream` |
| CA-019 | Sin HU | Película con archivo progresivo | Descargar | El archivo queda bajo documentos de la app | No ejecutado | Definido | `DownloadController` |
| CA-020 | Sin HU | — | Buscar escáner QR en la UI | No forma parte del flujo visible | No ejecutado | Definido | no hay `mobile_scanner` en `pubspec.yaml` |

## Criterios definidos frente a pruebas

Los CA-001 a CA-015 provienen de las historias. Los CA-016 a CA-020 describen comportamiento presente en el código que no tiene historia original. Ninguno se marca Aprobado.

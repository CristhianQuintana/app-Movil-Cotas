# Documentación de la aplicación móvil COTAS

**Versión documentada:** 1.0.0+1 (`pubspec.yaml`)  
**Fecha de actualización:** 23 de noviembre de 2026  
**Alcance:** auditoría documental del cliente Flutter existente. No modifica código ni configuración.

## Propósito

Esta carpeta describe la aplicación móvil **COTAS TV** (paquete Dart `appcotasiptv`, identificador Android `com.cotasperu.iptv`) para que desarrollo, QA, operaciones y usuarios finales puedan entenderla, ejecutarla y validarla a partir del repositorio.

La fuente de verdad es el código, las pruebas y la documentación original en `Document/`. Lo que no pudo comprobarse se marca como `No identificado` o `Pendiente de confirmación`.

## Qué es la aplicación

Cliente IPTV de COTAS PERU S.A.C. Tras iniciar sesión de cuenta (correo y contraseña o Google), la persona elige uno de dos accesos:

- **STREAM CODE:** catálogo y reproducción contra un panel Xtream/XUI con credenciales de ese servidor.
- **LOGIN:** catálogo y reproducción contra la API COTAS (`/api/v1`), con una sesión de línea distinta de la sesión de cuenta.

El nombre visible en Android es `COTAS TV` (`android/app/src/main/AndroidManifest.xml`). En iOS, `CFBundleDisplayName` sigue siendo `COTAS IPTV` (`ios/Runner/Info.plist`).

## Estructura

| Carpeta | Contenido |
| --- | --- |
| [01-general](01-general/informe-de-la-aplicacion.md) | Informe, alcance V1 y stack |
| [02-requirements](02-requirements/informe-de-historias-de-usuario.md) | Historias originales, requisitos y criterios |
| [03-architecture](03-architecture/arquitectura-general.md) | Arquitectura, componentes y navegación |
| [04-development](04-development/instalacion-y-ejecucion.md) | Instalación, configuración y árbol del repo |
| [05-user-manual](05-user-manual/manual-de-usuario.md) | Manual de la interfaz actual |
| [06-integrations](06-integrations/backend-api.md) | API COTAS, Xtream, Google y servicios del dispositivo |
| [07-security](07-security/seguridad.md) | Seguridad, sesiones, permisos y privacidad |
| [08-operations](08-operations/pruebas.md) | Logs, pruebas, build, mantenimiento y compatibilidad |
| [informe-final.md](informe-final.md) | Cobertura, pendientes y observaciones |

## Perfiles de lectura

| Perfil | Empezar por |
| --- | --- |
| Desarrollo | [instalación](04-development/instalacion-y-ejecucion.md), [estructura](04-development/estructura-del-proyecto.md), [arquitectura](03-architecture/arquitectura-general.md), [API](06-integrations/backend-api.md) |
| QA | [criterios](02-requirements/criterios-de-aceptacion.md), [pruebas](08-operations/pruebas.md), [manual](05-user-manual/manual-de-usuario.md), [flujos](03-architecture/flujos-de-navegacion.md) |
| Operaciones | [compilación](08-operations/compilacion-y-publicacion.md), [configuración](04-development/configuracion.md), [logs](08-operations/logs-y-diagnostico.md), [mantenimiento](08-operations/mantenimiento.md) |
| Usuario | [manual](05-user-manual/manual-de-usuario.md) |

## Trazabilidad

La matriz historia → requisito → pantalla → archivo → integración → prueba está en [informe de historias](02-requirements/informe-de-historias-de-usuario.md#matriz-de-trazabilidad).

## Fuentes revisadas

- Código en `lib/`, `android/`, `ios/`, `test/`, `pubspec.yaml`, `codemagic.yaml`.
- Historias y requisitos originales: `Document/01_Analisis/`.
- Plan y decisiones: `Document/planificación/`.
- Notas posteriores de diseño y entrega en `Document/02_Design`, `Document/03_Testing` y `Document/04_Entrega`, y notas técnicas en `docs/`.

## Método de cobertura

Se contrastó cada historia original HU-MOV-001 a HU-MOV-012 y cada RF-MOV-001 a RF-MOV-020 con clases y pruebas del repositorio. Las funciones posteriores (Google, STREAM CODE, descargas, dispositivos) se documentan como comportamiento implementado **sin** inventar una historia original. Las pruebas se listan como existentes; esta auditoría **no ejecutó** `flutter test`.

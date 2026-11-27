# Mantenimiento

**Objetivo:** proponer un plan a partir de componentes reales. Donde no hay una política aprobada, la periodicidad es **recomendación**, no una norma de la empresa.  
**Fecha:** 23 de noviembre de 2026.

No hay responsables nominales en el repo. El rol es el puesto, no una persona.

No hay monitoreo automático (no hay Crashlytics ni salud de la app en un tablero). No se inventa un sistema de alertas.

## Diarias (recomendación)

| Actividad | Rol | Procedimiento | Evidencia |
| --- | --- | --- | --- |
| Mirar fallos que impiden entrar | Desarrollo de guardia, si existe ese turno | Revisar reportes de soporte y, si el backend tiene logs, el login y `/playback/authorizations`. La app no envía un id de error | Nota del incidente. Hoy: no hay canal definido en el repo |
| Comprobar que la API pública responde | Quien opere el backend | `GET /api/v1/health/live` y `/ready` están declarados. La app no los muestra al usuario | Respuesta HTTP. Esta auditoría no los llamó |

## Semanales (recomendación)

| Actividad | Rol | Procedimiento | Evidencia |
| --- | --- | --- | --- |
| Revisar incidencias de STREAM CODE y LOGIN | Desarrollo | Separar fallo de cuenta, de línea y de panel. No pedir contraseñas ni URLs de stream | Ticket sin secretos |
| Revisar descargas atascadas | Desarrollo Android | El servicio es `CotasDownloadService`. Hace falta un aparato | Nota de reproducción |

## Mensuales (recomendación)

| Actividad | Rol | Procedimiento | Evidencia |
| --- | --- | --- | --- |
| Dependencias | Desarrollo | `flutter pub outdated`. No actualizar en el mismo gesto sin prueba | Salida del comando |
| Compatibilidad del SDK Flutter | Desarrollo | Anotar `flutter --version` frente a `sdk: ^3.13.3` | Texto de versión |
| Suite automatizada | Desarrollo | `flutter test` | Log con código de salida. No existe en CI |

## Trimestrales (recomendación)

| Actividad | Rol | Procedimiento | Evidencia |
| --- | --- | --- | --- |
| Secretos y logs | Desarrollo | `flutter test test/secret_scan_test.dart` y una muestra de logcat sin tokens | Resultado del test |
| Firma | Operaciones | Sustituir la firma debug del release antes de cualquier tienda | Keystore fuera del repo |
| Deuda conocida | Desarrollo | Lista de [seguridad](../07-security/seguridad.md): cámara iOS, nombres distintos, mensaje de red | Acta breve |

## Anuales (recomendación)

| Actividad | Rol | Procedimiento | Evidencia |
| --- | --- | --- | --- |
| Revisar si el panel y la API siguen con los contratos que el cliente llama | Desarrollo y backend | Contrastar `ApiPaths` y las `action` de Xtream | Diferencias escritas |
| Ciclo de minSdk 24 | Desarrollo | Decidir si se mantiene. Hoy es un hecho del Gradle, no una política firmada | Decisión |

## Lo que no se agenda porque no existe

Tableros, pagers, despliegue continuo de Android, tienda y revisión de accesibilidad formal.

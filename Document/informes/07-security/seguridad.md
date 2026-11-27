# Seguridad

**Objetivo:** describir controles que están en el cliente. No se declara cumplimiento de una norma.  
**Fecha:** 23 de noviembre de 2026.  
**Referencia de intención:** `Document/03_Testing/Medidas de seguridad.md` y los RNF de seguridad.

## Controles presentes

| Control | Cómo está hecho | Límite |
| --- | --- | --- |
| Transporte de la API pública | HTTPS obligatorio fuera de development | El login de línea usa HTTP hacia un host interno. Es deliberado y está limitado por la config de red Android |
| Tokens | `flutter_secure_storage` | El cifrado depende del sistema. No se auditó el dispositivo |
| Contraseña de cuenta | Solo viaja en el cuerpo del login o del enlace Google. No se guarda | — |
| Contraseñas IPTV | Se guardan en el almacén seguro para reconectar | Contradice el texto literal de HU-MOV-011 si se lee como «ninguna contraseña» |
| Logs | `SafeLogger` redacta `idToken` y el reproductor no imprime la ruta del stream | No se revisó Logcat de una sesión real |
| Descargas | El índice no guarda URL ni contraseña. La ruta del archivo son tres segmentos sin `..` | El archivo de video queda en el almacenamiento de la app |
| Redirecciones | El cliente de API y el de Xtream no siguen redirecciones | — |
| Backup Android | `android:allowBackup="false"` | — |
| Entradas de dispositivo | `AccountApi.revokeDevice` rechaza id con `/`, `..` o espacios | — |
| Sesión Google | El ID token no se persiste | — |

## Riesgos y pendientes

| Hallazgo | Dónde se ve | No se corrigió (esta tarea es documental) |
| --- | --- | --- |
| Release Android firmado con clave debug | `android/app/build.gradle.kts` | Sí |
| Permiso de cámara iOS sin función de QR en la UI | `ios/Runner/Info.plist` | Sí |
| Nombre visible distinto: COTAS TV en Android y COTAS IPTV en iOS | Manifiesto e `Info.plist` | Sí |
| `LOGIN_NETWORK_RESTRICTED` se muestra como credenciales incorrectas | `app_failure.dart` y `connectCotas` | Sí |
| No hay pinning de certificados | No aparece en el código | — |
| No hay informe de pentest en el repo | — | — |

No se afirma ISO, OWASP MASVS ni una certificación. No hay evidencia de esa evaluación.

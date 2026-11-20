# Informe de despliegue — App móvil COTAS IPTV

**Plataformas:** Android e iOS  
**Estado:** guía propuesta; completar con repositorio, cuentas y políticas reales  
**Versión:** 1.0

## 1. Objetivo

Definir el proceso controlado para compilar, validar, firmar y distribuir la app móvil de COTAS. El despliegue de la app móvil es diferente al despliegue del backend: la app se distribuye como paquete Android/iOS, mientras que el backend permanece en la infraestructura central.

## 2. Componentes

- **App Flutter:** código Dart compartido con carpetas nativas Android e iOS.
- **API central:** NestJS, accesible por HTTPS.
- **Base de datos:** PostgreSQL accesible únicamente desde el backend.
- **Servicios IPTV:** XUI/Astra/VOD integrados por backend.
- **Distribución:** Google Play, App Store o canal interno aprobado por COTAS.

## 3. Requisitos previos

- Repositorio, rama y commit de release identificados.
- Versiones de Flutter/Dart y dependencias confirmadas.
- Build y pruebas ejecutables.
- URL de API por entorno confirmada.
- Protocolos de reproducción y compatibilidad validados en ambos sistemas.
- Cuentas de desarrollador y permisos de publicación aprobados.
- Claves/certificados de firma protegidos.
- Política de versión, privacidad y permisos revisada.
- Procedimiento de soporte, retirada de versión y respuesta a incidentes.

## 4. Flujo de release

1. Revisar estado Git, commit, dependencias y cambios pendientes.
2. Ejecutar `dart format` en modo verificación según configuración del proyecto.
3. Ejecutar `flutter analyze`.
4. Ejecutar pruebas unitarias, widget e integración disponibles.
5. Validar login, catálogo y reproducción en dispositivos reales Android e iOS.
6. Confirmar que el build apunta al backend correcto.
7. Inspeccionar logs, configuración y artefactos para descartar secretos.
8. Generar builds de release con la configuración y herramientas del repositorio.
9. Firmar con las claves/certificados autorizados.
10. Probar la instalación del artefacto firmado en dispositivos representativos.
11. Publicar en canal de pruebas interno antes de producción.
12. Registrar versión, commit, responsable, fecha, evidencias y plan de rollback/retirada.

No asumir que un comando de build o una firma es correcta hasta verificarla con la versión instalada y configuración real.

## 5. Android

- Confirmar `applicationId`, `minSdk`, `targetSdk`, permisos y configuración de release.
- Proteger el keystore y sus contraseñas fuera del repositorio.
- Generar APK/AAB según el canal de distribución aprobado.
- Inspeccionar permisos, recursos y artefacto en busca de secretos.
- Probar instalación, actualización, login, reproducción, interrupciones y cierre.
- Registrar versión y firma del artefacto.

## 6. iOS

- Confirmar bundle identifier, deployment target, capabilities y permisos en `Info.plist`.
- Proteger certificados, perfiles y credenciales de publicación.
- Compilar y firmar mediante el entorno macOS/Xcode requerido.
- Probar instalación, login, reproducción, interrupciones, background/foreground según alcance y cierre.
- Validar privacidad y declaraciones requeridas por el canal de distribución.
- Publicar primero a un canal de pruebas autorizado, como TestFlight si corresponde.

## 7. Configuración y secretos

- La URL de API puede configurarse por entorno, pero no debe contener credenciales.
- No incluir claves XUI/Astra/VOD, PostgreSQL, tokens administrativos ni claves privadas en la app.
- Los valores compilados dentro de APK/IPA pueden extraerse.
- Mantener cuentas de prueba separadas de las cuentas de producción.
- No desactivar TLS para resolver problemas de conectividad.

## 8. Validación posterior al release

| ID | Verificación | Resultado esperado |
|---|---|---|
| REL-001 | Instalación Android | Instala y abre sin errores bloqueantes |
| REL-002 | Instalación iOS | Instala y abre sin errores bloqueantes |
| REL-003 | Login en ambos sistemas | Funciona con cuenta de prueba autorizada |
| REL-004 | Catálogo | Datos reales de API y estados de error correctos |
| REL-005 | Reproducción | Contenido autorizado reproduce formatos confirmados |
| REL-006 | Red/interrupciones | Error controlado y recuperación según diseño |
| REL-007 | Inspección de artefactos | Sin secretos ni datos de prueba sensibles |
| REL-008 | Verificación de API | No se contacta directamente con BD o servicios internos |
| REL-009 | Firma y versión | Artefacto corresponde al release aprobado |
| REL-010 | Registro de release | Commit, versión, fecha, responsable y evidencia registrados |

## 9. Rollback y retirada

Las apps móviles no siempre permiten revertir de inmediato todos los dispositivos a una versión anterior. Definir un plan que contemple detener la distribución, retirar o pausar el release cuando el canal lo permita, corregir el defecto y publicar una versión nueva. El backend debe mantener compatibilidad razonable con versiones soportadas o rechazar versiones inseguras según una política documentada.

## 10. Pendientes

- Definir versiones mínimas Android/iOS.
- Confirmar canales de distribución.
- Confirmar cuentas y responsables de publicación.
- Definir numeración de versiones.
- Proteger y custodiar claves/certificados.
- Confirmar pipeline CI/CD y entorno de compilación iOS.
- Establecer política de compatibilidad API y retirada de versiones.

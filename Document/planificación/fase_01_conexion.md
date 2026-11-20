# Fase 1 — Conexión con la API y la base de datos

**Fecha de la corrida de código:** 22 de octubre de 2026  
**Humo API real:** 23 de octubre de 2026  
**Estado:** fase 1 de código cerrada. Humo de salud + login + perfil + logout contra `127.0.0.1:3100` y conectividad a `10.10.0.31:3100` documentados. Emulador/celular pendientes. Catálogo y reproducción no forman parte de esta fase.

## 1. Qué quedó hecho

La app deja atrás el contador de ejemplo y arranca en una pantalla de conexión. Esa pantalla consulta la API, muestra si PostgreSQL responde a través del backend y permite iniciar o cerrar sesión.

La app no abre PostgreSQL. La comprobación de base es `GET /api/v1/health/ready`. Si el proceso responde y la base no, la pantalla lo dice y no abre el formulario. Si el proceso no responde, informa que la API no está disponible.

Rutas usadas, todas del OpenAPI 0.1.0:

| Uso | Método y ruta |
|---|---|
| Proceso vivo | `GET /api/v1/health/live` |
| PostgreSQL, vía backend | `GET /api/v1/health/ready` |
| Ingreso | `POST /api/v1/auth/login` |
| Renovación | `POST /api/v1/auth/refresh` |
| Cierre | `POST /api/v1/auth/logout` |
| Perfil | `GET /api/v1/auth/me` |

`/api/v1/health/dependencies` no se llama: exige rol de operador y sonda XUI.

## 2. Cómo se ejecuta en desarrollo

El backend de desarrollo escucha en `127.0.0.1:3100`. Desde la misma máquina:

```text
flutter run --dart-define=APP_ENV=development
```

Ese entorno usa `http://127.0.0.1:3100` si no se pasa otra URL. Para el servidor interno de pruebas:

```text
flutter run --dart-define=APP_ENV=development --dart-define=API_BASE_URL=http://10.10.0.31:3100
```

Para un emulador Android, `10.0.2.2` apunta al host. Para un teléfono físico: IP LAN del PC, `adb reverse`, o `10.10.0.31` si está en la red/VPN de la empresa. No pasar `…/api/v1` en `API_BASE_URL`.

Fuera de desarrollo hay que pasar `API_BASE_URL` con HTTPS. La app no arranca si esa URL falta, es HTTP, trae usuario, consulta, fragmento o ya incluye `/api/v1`.

## 3. Evidencia de esta corrida

Host Windows, sin emulador y sin celular.

| Comando | Resultado |
|---|---|
| `dart format --output=none --set-exit-if-changed lib test` | 31 archivos, 0 cambios |
| `flutter analyze` | Sin issues |
| `flutter test` | 23 pruebas aprobadas |

Sonda aparte, sin credenciales:

| URL | Resultado |
|---|---|
| `http://127.0.0.1:3100/api/v1/health/live` | No fue posible conectar con el servidor remoto |
| `http://127.0.0.1:3100/api/v1/health/ready` | No fue posible conectar con el servidor remoto |

Por eso las pruebas de contrato usan un doble HTTP. No demuestran que PostgreSQL del servidor de COTAS esté arriba.

## 4. Pruebas que cubre

Configuración de URL, redirecciones, reintento único de GET, cuerpo grande o malformado, fallo TLS, salud con base caída, login sin guardar la contraseña, descarte del token de enrolamiento MFA, logout que limpia el almacén aunque el backend falle, refresh de un solo vuelo, borrado de sesión si la renovación falla, redacción de logs, ausencia de secretos de infraestructura en `lib/` y la pantalla de conexión, ingreso y cierre.

El detalle por ID está en la sección 10 de `Document/03_Testing/Informe de pruebas.md`.

## 5. Ajustes nativos de esta fase

| Plataforma | Ajuste |
|---|---|
| Android | `com.cotasperu.iptv`, API 24, permiso `INTERNET`, `allowBackup` en falso, claro de red apagado en el manifiesto principal |
| Android debug | Claro de red solo hacia `localhost`, `127.0.0.1` y `10.0.2.2` |
| iOS | `com.cotasperu.iptv`, despliegue 15.0, nombre `COTAS IPTV`, ATS intacto y `NSAllowsLocalNetworking` |

El identificador y las versiones mínimas siguen provisionales hasta la fase 5.

## 6. Residuos

- No hay instalación en Android ni en iOS (dispositivo objetivo del informe general).
- No se inspeccionó un APK ni un IPA.
- El catálogo y el reproductor no forman parte de esta fase (fases 2 y 3).
- La URL de producción HTTPS no está confirmada.
- Los ítems de producción de `Medidas de seguridad.md` siguen sin marcar.
- El informe general multiplataforma está en `Document/01_Analisis/Informe general de conectividad.md`.

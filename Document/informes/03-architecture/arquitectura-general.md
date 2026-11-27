# Arquitectura general

**Objetivo:** describir la estructura real del cliente, sin atribuirle patrones que no usa.  
**Fecha:** 23 de noviembre de 2026.

## Estilo

Aplicación Flutter por **features**. Dentro de cada feature hay, cuando existe, `presentation`, `application`, `data` y `domain`. No hay un paquete de casos de uso separado ni un router declarativo.

El arranque es `lib/main.dart` → `AppConfig.resolve()` → `AppDependencies.production` → `CotasApp`.

## Capas

| Capa | Qué hace | Ejemplo |
| --- | --- | --- |
| Presentación | Widgets y páginas | `XtreamHomePage`, `CatalogHomePage` |
| Aplicación | `ChangeNotifier` que orquesta | `IptvConnectionController`, `CatalogController` |
| Datos | HTTP, almacenamiento, parseo | `AuthApi`, `XtreamClient`, `IptvConnectionStore` |
| Dominio | Modelos y reglas pequeñas | `XtreamEntry`, `LinkedDevice`, `PlaybackRequest` |
| Núcleo | Config, HTTP común, errores, logs | `lib/core/` |

La presentación no llama a Xtream con la contraseña en claro hacia COTAS. El controlador IPTV habla con `XtreamClient` o con `AuthRepository.openLine`.

## Flujo de una pantalla

```mermaid
flowchart TD
  UI[Pagina Flutter]
  Ctrl[ChangeNotifier]
  Repo[Api o cliente Xtream]
  Store[Almacen seguro o preferencias]
  UI -->|lee y llama metodos| Ctrl
  Ctrl -->|HTTP| Repo
  Ctrl -->|persiste sesion| Store
  Repo -->|modelo| Ctrl
  Ctrl -->|notifyListeners| UI
```

## Dos sesiones

```mermaid
flowchart TD
  Cuenta[Tokens de cuenta]
  Linea[Tokens de linea LOGIN]
  Xtream[Credenciales Xtream]
  Cliente[ApiClient]
  Cuenta --> Cliente
  Linea -->|solo si LineSessionPort.active| Cliente
  Xtream -->|cliente HTTP aparte| Panel[player_api.php]
```

`ApiClient.readAccessToken` elige el bearer. El handshake Xtream no usa ese bearer.

## Errores

`lib/core/error/app_failure.dart` traduce códigos HTTP y fallos de red a mensajes. LOGIN mapea el rechazo de red de la línea y los timeouts de esa conexión al texto «Credenciales incorrectas.» (`IptvConnectionController.connectCotas`). Es comportamiento del código, no un criterio de la historia original.

## Configuración

`AppConfig` lee `APP_ENV`, `API_BASE_URL` y `GOOGLE_SERVER_CLIENT_ID` con `String.fromEnvironment`. Valores por defecto y reglas de hosts están en `lib/core/config/app_config.dart`. Detalle en [configuración](../04-development/configuracion.md).

## Lo que no es

- No es una arquitectura hexagonal con puertos explícitos en todo el proyecto. `LineSessionPort` es una excepción local.
- No hay BLoC ni Riverpod.
- No hay módulo de backend dentro de esta app.

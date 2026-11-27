# Flujos de navegación

**Objetivo:** describir solo rutas que el código construye con `Navigator` y `ServiceShell`. No hay tabla de rutas con nombre.  
**Fecha:** 23 de noviembre de 2026.

## Arranque

```mermaid
flowchart TD
  main[main]
  intro[BrandIntroOverlay minimo 5 s]
  sesion{Hay sesion de cuenta?}
  login[CotasAccountLoginPage]
  shell[ServiceShell]
  main --> intro
  intro --> sesion
  sesion -->|no| login
  sesion -->|si| shell
  login -->|cuenta ok| shell
```

`CotasApp` muestra la intro hasta que el shell está listo y hasta cumplir `BrandIntroOverlay.minimumOnScreen` (5 segundos).

## Después de la cuenta

`ServiceShell` mira `IptvConnectionController`:

| Condición | Pantalla |
| --- | --- |
| `isCotasReady` | `CatalogHomePage` (LOGIN) |
| `isXtreamReady` | `XtreamHomePage` |
| `notConnected` o `staysOnSelector` | `IptvMethodPage` (STREAM CODE y LOGIN) |
| Otros fallos | `_UnconnectedHome` con reintento |

Al abrir la app con un enlace guardado, `restore` valida ese enlace y puede entrar directo al catálogo. Eso es el arranque en frío, distinto de pulsar STREAM CODE después de Salir.

## STREAM CODE

1. Tarjeta STREAM CODE: menú **Administrar conexiones** y **Nueva conexión**.
2. Administrar: bloques con nombre, host y usuario. Pulsar uno conecta. La X pide confirmación y borra ese bloque.
3. Nueva conexión o el bloque «+»: formulario nombre, usuario, contraseña, URL.
4. Conectado: `XtreamHomePage` con Canales, Películas y Series.
5. Serie: `XtreamSeriesPage`. Canal o película: `PlayerPage`.
6. Menú de cuenta dentro de STREAM CODE:
   - **Salir:** confirmación con botón Confirmar. Vuelve al selector. El servidor sigue en la lista. La siguiente pulsación de STREAM CODE abre el menú, no el catálogo.
   - **Desconectar servicio:** pregunta si el vínculo se va a eliminar. Al confirmar, lo quita de la lista y abre Administrar conexiones.

## LOGIN

1. Si hay línea guardada por un Salir anterior, pulsar LOGIN entra sin formulario (`resumeParkedCotas`).
2. Si no, formulario de usuario y contraseña de línea.
3. Catálogo con rails (Lo nuevo, canales, películas, series) más categorías.
4. Menú: **Salir** vuelve al selector sin borrar la línea. **Desvincular** borra la línea y el próximo LOGIN muestra el formulario.
5. Mis dispositivos lista `GET /devices` y, en este aparato, las conexiones STREAM CODE guardadas localmente.

## Reproducción y descargas

- LOGIN: detalle → autorización → `PlayerPage`.
- Archivo local ya descargado y sin red: `PlayerPage` con `localPath` y no pide autorización.
- Descargas: solo películas con contenedor progresivo. La página está en el menú de cuenta.

## Perfil, ajustes, soporte

Se abren como rutas nuevas desde `account_sheet.dart` y, al cerrarse, el menú se vuelve a mostrar (`openAndReturn`).

## Cierre de sesión de cuenta

En el selector, **Cerrar sesión** pide confirmación (`confirmSignOutDialog`, botón «Cerrar sesión») y llama a `logout`. Dentro de STREAM CODE ese botón no está. Dentro de LOGIN el botón inferior es Salir, no Cerrar sesión.

## Errores

Fallo de credenciales, red o respuesta: el controlador deja un mensaje y la pantalla de conexión o el catálogo muestran reintento. Un fallo de LOGIN no se muestra dentro del formulario de STREAM CODE (`failureMode` y `dismissFailure`).

## Flujos que no existen en la UI

- Asistente de onboarding de varias páginas: no está. Solo la intro de logo.
- Escáner QR: el endpoint sigue en `AccountApi`; no hay pantalla de cámara.
- Registro en una ruta aparte: el registro es la misma pantalla de login.

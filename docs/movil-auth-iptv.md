# Autenticación COTAS y conexión IPTV

La app distingue dos estados. La cuenta COTAS (correo o Google) identifica a la persona. La conexión IPTV (Xtream Codes o Acceso COTAS) decide de dónde sale el catálogo. Una no implica la otra.

## Arranque

1. Animación de inicio existente.
2. Si hay sesión COTAS válida, se recupera y se abre el home.
3. Si no, se muestra el login de cuenta. Ya no hay pantalla de bienvenida ni de dos opciones.
4. Sin conexión IPTV el home queda vacío, con perfil, ajustes, soporte, información y cierre de sesión.
5. Conectar servicio abre el selector: Xtream Codes arriba, Acceso COTAS abajo.

## Endpoints COTAS

Base: `https://api.cotasperu.com/api/v1`. Plataforma enviada: `android`. `deviceId` estable por instalación.

| Uso | Método | Ruta |
| --- | --- | --- |
| Cuenta por correo (`username` con `@`) | POST | `/auth/login` |
| Google Sign-In | POST | `/auth/google` |
| Vincular Google (`409 ACCOUNT_LINK_REQUIRED`) | POST | `/auth/google/link` |
| Línea XUI (usuario sin `@`) | POST | `/auth/login` |
| Renovar | POST | `/auth/refresh` |
| Cerrar sesión | POST | `/auth/logout` |
| Perfil | GET | `/auth/me` |

El ID token de Google no se usa como Bearer ni se guarda. Los tokens COTAS van a `flutter_secure_storage` (Android Keystore). El registro `POST /auth/register` no se muestra: la política de alta no está habilitada en la app. `GET /auth/session` no se llama: el contrato OpenAPI no está en este repositorio y el perfil sigue saliendo de `/auth/me`.

## Modos

- **Sin IPTV:** no hay canales, películas ni series. No se llama al catálogo COTAS.
- **Acceso COTAS:** el login de línea guarda sus tokens aparte y no reemplaza la sesión de la cuenta. El catálogo, el reproductor y las herramientas de línea (dispositivos, vincular TV) usan el token de la línea, igual que antes.
- **Xtream:** la app llama directo a `{servidor}/player_api.php`. Esas credenciales no se envían a COTAS. El reproductor actual abre la URL del panel.

Una caída del panel no borra la conexión. Credenciales rechazadas tampoco se borran en silencio: se pide corregirlas. Cerrar la cuenta COTAS revoca la sesión y borra los tokens y la conexión IPTV de esa cuenta. Otra cuenta no lee esa conexión.

## Compilar la prueba

```text
flutter pub get
flutter test
flutter build apk --debug
```

Google Sign-In usa el cliente OAuth web como `serverClientId` (`CotasGoogleOAuth.webClientId`). El cliente Android no se incrusta como `serverClientId`: Play Services lo asocia al paquete `com.cotasperu.iptv` y al SHA-1 registrado. No hay client secret ni JSON de credenciales en el repositorio.

Para apuntar a otro cliente web en una compilación concreta:

```text
flutter run --dart-define=GOOGLE_SERVER_CLIENT_ID=<cliente-web>
```

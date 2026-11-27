# Autenticación y sesiones

**Objetivo:** describir cada mecanismo sin mezclarlos.  
**Fecha:** 23 de noviembre de 2026.

## 1. Cuenta COTAS

- **Alta:** registro en la pantalla de login. `POST /api/v1/auth/register`.
- **Entrada:** correo (el usuario contiene `@`) y contraseña. `POST /api/v1/auth/login` al origen público, con `deviceId` y `platform`.
- **Google:** ver [google-signin](../06-integrations/google-signin.md). El resultado son tokens COTAS.
- **Guardado:** access, refresh y vencimiento en `SecureSessionStore`.
- **Uso:** `Authorization: Bearer` del access de cuenta, salvo que la línea esté activa.
- **Renovación:** `POST /api/v1/auth/refresh` desde `ApiClient` cuando el access no sirve.
- **Perfil:** `GET /api/v1/auth/me` siempre con el token de cuenta, aunque haya línea. Si los ids no coinciden, `SessionController` conserva la presentación de la cuenta.
- **Cierre:** `POST /api/v1/auth/logout`, borrado local y `signOut` de Google. Aunque el logout remoto falle, el almacén local se limpia (decisión DEC-MOV-04 en `Document/planificación/decisiones.md`, coherente con el código de cierre).

## 2. LOGIN (línea)

- No sustituye los tokens de cuenta.
- `AuthRepository.openLine` llama al login con el origen de red interna.
- Los tokens de línea viven en el enlace IPTV (`StoredIptvLink.lineSession`), no en el almacén de la cuenta.
- `LineSessionPort.active` hace que `ApiClient` use ese bearer.
- **Salir** desactiva la línea en memoria y vuelve al selector; el enlace sigue guardado (`leaveToSelector`).
- **Desvincular** borra el enlace (`disconnect`).
- Al volver a abrir la app, `restore` puede validar el enlace guardado y entrar al catálogo sin mostrar el formulario.

## 3. STREAM CODE

- No es una sesión de la API COTAS.
- Handshake al panel. Si pasa, se guarda el servidor y queda un enlace activo.
- **Salir** (`leaveXtream`) deja el modo en ninguno y no borra la lista. La siguiente vez hay que elegir el servidor.
- **Desconectar servicio** (`unlinkXtream`) borra ese servidor de la lista y el enlace activo, y abre Administrar conexiones.
- La contraseña no se manda a COTAS.

## 4. Dispositivos

`GET /api/v1/devices` lista sesiones de cuenta (plataforma, nombre, si es el aparato actual). `DELETE` revoca otra sesión. El método STREAM CODE no viaja en ese JSON (`LinkedDevice` solo lee un campo de acceso si el servidor lo enviara; hoy el modelo lo deja opcional).

## 5. Qué no mezcla el código

El formulario de cuenta no abre Xtream. El formulario Xtream no pide el correo de la cuenta. El menú de STREAM CODE no ofrece «Cerrar sesión» de la cuenta; el del selector sí.

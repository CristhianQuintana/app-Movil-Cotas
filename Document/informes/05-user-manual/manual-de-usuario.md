# Manual de usuario

**Objetivo:** explicar la interfaz actual de COTAS TV con los nombres que muestra la app.  
**Fecha:** 23 de noviembre de 2026. **Versión:** 1.0.0+1.

Esta auditoría no tomó capturas del dispositivo. Las pantallas se describen desde el código y los textos de `lib/app/ui_text.dart`. No se incluyen credenciales.

## Instalación

En un teléfono de prueba se instala el paquete Android generado por el equipo de desarrollo (`com.cotasperu.iptv`). La publicación en tiendas no está documentada en el repositorio. iOS: no hay un IPA firmado en el flujo de Codemagic (`--no-codesign`).

## Primer inicio

1. Al abrir, se ve el logo sobre fondo negro al menos 5 segundos.
2. Después aparece **Iniciar sesión**, con el texto «Tu entretenimiento comienza aquí».
3. Se puede entrar con correo y contraseña (botón **Comenzar**) o con **Continuar con Google**.
4. **Registrarme** está en la misma pantalla. Pide nombre, correo y contraseña. La contraseña de cuenta pide un mínimo de 12 caracteres (`account_credentials.dart`).

Si Google indica que la cuenta ya existe y hay que enlazarla, la app pide la contraseña de COTAS y llama al enlace. Si se cancela el selector de Google, no pasa nada.

## Elegir cómo ver

Con la cuenta abierta se ven dos tarjetas:

- **STREAM CODE.** Texto: «Conecta tus servidores y entra a ver cuando quieras.»
- **LOGIN.** Texto: «Entra con tu cuenta y continúa desde aquí.»

### STREAM CODE

1. **Administrar conexiones:** servidores ya guardados (nombre, servidor y usuario). La contraseña no se muestra.
2. **Nueva conexión:** nombre, usuario, contraseña y URL, en ese orden.
3. Al conectar se abre el catálogo con **Canales**, **Películas** y **Series**.
4. En películas y series cada título lleva el póster y una imagen de fondo.
5. En una serie se abre la lista de episodios.
6. **Salir** (botón naranja) pide confirmación. El botón de aceptar dice **Confirmar**. Vuelves a las dos tarjetas y el servidor **sigue** en Administrar conexiones. Si pulsas STREAM CODE otra vez, ves de nuevo Administrar conexiones y Nueva conexión; no entras solo.
7. **Desconectar servicio** pregunta «¿Estás seguro?» y avisa que el vínculo se va a eliminar. Si confirmas, ese servidor desaparece de la lista.

### LOGIN

1. La primera vez pide usuario y contraseña de línea.
2. Dentro están canales, películas, series y «Lo nuevo».
3. **Salir** vuelve a las dos tarjetas sin borrar la línea. La próxima vez que pulses LOGIN entras directo si la línea sigue guardada.
4. **Desvincular** borra esa línea. La próxima vez LOGIN muestra el formulario.

## Catálogo y reproductor

- Buscar filtra por el texto que escribes.
- En canales LOGIN puede haber guía y recordatorio. El aviso se programa en el teléfono.
- Al elegir un título se abre el reproductor. Si no hay autorización o el servidor no responde, verás un mensaje y podrás volver.
- El botón atrás sale del video.

## Descargas

En el menú de la persona, **Descargas**. Solo las películas cuyo archivo es de descarga directa (no un enlace de transmisión en vivo). Puedes pausar, reanudar, cancelar o eliminar. Eliminar pide confirmación. Si ya está descargada y no hay internet, se abre el archivo guardado.

## Perfil, dispositivos y ajustes

- **Perfil:** datos de la cuenta (`GET /auth/me`) y, si aplica, el usuario del servicio.
- **Mis dispositivos:** aparatos de la cuenta y, en este teléfono, las conexiones STREAM CODE guardadas aquí. Un televisor no muestra «STREAM CODE» en el teléfono de otra persona: el servidor de dispositivos no envía ese dato.
- **Configuración:** preferencias que la pantalla expone hoy (notificaciones del dispositivo entre ellas). No está el informe de «información de la aplicación» ni el reporte de problemas: se quitaron de la interfaz.
- **Soporte:** preguntas frecuentes.
- **Cerrar sesión** (en la pantalla de las dos tarjetas) cierra la cuenta en este teléfono.

## Problemas frecuentes

| Qué ves | Qué significa |
| --- | --- |
| Credenciales incorrectas en LOGIN | El servidor no aceptó la entrada. También puede ocurrir si el teléfono no está en la red que el servidor permite. La app no distingue ese caso en el texto |
| No se pudo validar el usuario o la contraseña | Usuario o contraseña rechazados |
| El servidor no está disponible | Red o panel sin respuesta. Puedes reintentar |
| Una película no ofrece descarga | El origen no entrega un archivo permitido |

## Lo que la app no hace

No cobra, no tiene control parental, no tiene favoritos, no emite a un televisor por Chromecast y no escanea un código QR para vincular un TV.

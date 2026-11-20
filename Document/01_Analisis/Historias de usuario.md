# Historias de usuario — App móvil COTAS IPTV

**Actor principal:** cliente autenticado  
**Plataformas:** Android e iOS  
**Estado:** historias propuestas; validar con reglas de negocio y contrato de API  
**Versión:** 1.0

## Épica 1: Acceso

### HU-MOV-001 — Iniciar sesión
**Como** cliente de COTAS, **quiero** iniciar sesión con mis credenciales, **para** acceder al catálogo autorizado.

**Criterios de aceptación**
- Credenciales válidas permiten acceder al contenido autorizado.
- Credenciales inválidas muestran un error genérico.
- La app no guarda la contraseña ni la registra en logs.
- Los estados de carga y fallo son visibles.
- Si la API no está disponible, se informa sin bloquear la interfaz.

### HU-MOV-002 — Cerrar sesión
**Como** cliente, **quiero** cerrar sesión, **para** impedir que otra persona use mi cuenta en el dispositivo.

**Criterios de aceptación**
- La app limpia el estado local de sesión.
- Se solicita invalidación al backend cuando el mecanismo lo permita.
- Las vistas protegidas dejan de estar accesibles.
- La navegación atrás no recupera contenido protegido.

### HU-MOV-003 — Manejar sesión expirada
**Como** cliente, **quiero** que la app detecte una sesión expirada, **para** autenticarme de nuevo de forma segura.

**Criterios de aceptación**
- Se reconoce el estado según el contrato de API.
- Se limpia o renueva la sesión conforme a la política aprobada.
- No hay bucles de reintento o redirección.
- No se mantiene contenido protegido accesible.

## Épica 2: Catálogo

### HU-MOV-004 — Explorar canales en vivo
**Como** cliente, **quiero** consultar los canales disponibles, **para** elegir un canal autorizado.

**Criterios de aceptación**
- La lista proviene de la API.
- Se muestran carga, vacío y error.
- Solo se ofrecen elementos permitidos por backend.

### HU-MOV-005 — Explorar películas
**Como** cliente, **quiero** consultar películas disponibles, **para** seleccionar una que desee ver.

**Criterios de aceptación**
- Se presentan los metadatos disponibles.
- La selección no inicia reproducción sin autorización/datos válidos.
- Los errores de API se manejan de forma controlada.

### HU-MOV-006 — Explorar series
**Como** cliente, **quiero** consultar series y episodios disponibles, **para** elegir un episodio compatible.

**Criterios de aceptación**
- La UI refleja la estructura que entregue la API.
- Si la API no ofrece episodios o detalle, la limitación queda documentada.
- La selección respeta las reglas de autorización.

### HU-MOV-007 — Buscar contenido (por validar)
**Como** cliente, **quiero** buscar o filtrar contenido, **para** encontrarlo con menos pasos.

**Criterios de aceptación**
- La función se habilita cuando el negocio la apruebe.
- Los filtros respetan la API y no filtran contenido no autorizado.
- Se distingue entre resultado vacío y error.

## Épica 3: Reproducción

### HU-MOV-008 — Reproducir contenido autorizado
**Como** cliente, **quiero** reproducir el contenido que tengo permitido, **para** verlo desde mi dispositivo móvil.

**Criterios de aceptación**
- La app solicita al backend autorización o los datos de reproducción definidos.
- Solo se inicia reproducción con una respuesta válida.
- Se muestra estado de carga y error.
- La compatibilidad de protocolo/códec está validada para el dispositivo.

### HU-MOV-009 — Salir del reproductor
**Como** cliente, **quiero** detener la reproducción y volver al catálogo, **para** seguir navegando.

**Criterios de aceptación**
- La reproducción se detiene.
- Se liberan recursos del reproductor.
- Se conserva un estado coherente del catálogo.
- No quedan sonidos ni streams activos inesperadamente.

### HU-MOV-010 — Recuperarse de pérdida de red
**Como** cliente, **quiero** recibir información cuando la conexión falle, **para** saber cuándo puedo reintentar.

**Criterios de aceptación**
- Se muestra un error comprensible.
- No se bloquea la UI.
- El reintento es controlado y no duplica operaciones.
- La recuperación se valida en Android e iOS.

## Épica 4: Seguridad y estado

### HU-MOV-011 — Evitar exposición de sesión
**Como** cliente, **quiero** que la app proteja mis credenciales y sesión, **para** reducir el riesgo de acceso no autorizado.

**Criterios de aceptación**
- No se persisten contraseñas.
- Los tokens no aparecen en logs ni URLs.
- El cierre de sesión limpia datos pertinentes.
- La implementación se prueba en ambos sistemas.

### HU-MOV-012 — Ver estados de carga, vacío y error
**Como** cliente, **quiero** comprender qué ocurre durante la carga o un fallo, **para** usar la app sin confusión.

**Criterios de aceptación**
- Los estados son visualmente distinguibles.
- Los mensajes no revelan información interna.
- Existe una acción de reintento cuando corresponde.

## Notas de alcance

Casting, descargas, favoritos, historial, perfil, control parental, pagos y reproducción en segundo plano quedan fuera del alcance inicial salvo aprobación explícita.

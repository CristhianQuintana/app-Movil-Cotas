# Requerimientos funcionales — App móvil COTAS IPTV

**Plataformas:** Android e iOS con Flutter  
**Estado:** propuesta inicial; validar con el negocio y la API  
**Versión:** 1.0

## 1. Requerimientos

| ID | Requerimiento | Prioridad | Criterio de aceptación |
|---|---|---|---|
| RF-MOV-001 | Iniciar sesión | Alta | Credenciales válidas crean sesión conforme a la API; inválidas no dan acceso |
| RF-MOV-002 | Cerrar sesión | Alta | Se limpia estado local y se solicita invalidación al backend cuando corresponda |
| RF-MOV-003 | Gestionar sesión expirada/revocada | Alta | Se bloquean datos protegidos y se aplica la política acordada |
| RF-MOV-004 | Consultar catálogo autenticado | Alta | Mostrar datos reales devueltos por la API |
| RF-MOV-005 | Consultar categorías | Media | Mostrar categorías si el backend las expone |
| RF-MOV-006 | Consultar canales en vivo | Alta | Mostrar canales autorizados según contrato de API |
| RF-MOV-007 | Consultar películas | Alta | Mostrar películas y metadatos disponibles en la API |
| RF-MOV-008 | Consultar series y episodios | Alta | Mostrar estructura de series si la API la soporta |
| RF-MOV-009 | Buscar o filtrar contenido | Media | Búsqueda/filtros según capacidades confirmadas del backend |
| RF-MOV-010 | Ver detalle del contenido | Alta | Mostrar metadatos disponibles y autorizados |
| RF-MOV-011 | Solicitar autorización/datos de reproducción | Alta | La app obtiene la información de reproducción mediante API COTAS |
| RF-MOV-012 | Reproducir contenido autorizado | Alta | El reproductor inicia el recurso compatible autorizado |
| RF-MOV-013 | Rechazar contenido no autorizado | Alta | No inicia reproducción y muestra error controlado |
| RF-MOV-014 | Gestionar errores de reproducción | Alta | Mensaje comprensible y salida/reintento controlado |
| RF-MOV-015 | Gestionar pérdida de red | Alta | No bloquea la UI; informa del error y permite reintento cuando corresponda |
| RF-MOV-016 | Mostrar carga, vacío y error | Alta | Cada estado es visualmente distinguible |
| RF-MOV-017 | Mantener navegación móvil coherente | Alta | Navegación atrás, orientación y estados de pantalla son consistentes |
| RF-MOV-018 | Gestionar perfil básico | Por validar | Solo si el backend define datos y operaciones de perfil |
| RF-MOV-019 | Recordar sesión de forma segura | Media | Solo si la política de producto lo permite y se usa almacenamiento apropiado |
| RF-MOV-020 | Actualizar versión de app | Alta | La distribución sigue el proceso de publicación aprobado |

## 2. Reglas funcionales

1. El backend es autoridad para el usuario, permisos, catálogo y autorización de reproducción.
2. La app no llama directamente a XUI, Astra, VOD ni PostgreSQL.
3. No se muestra reproducción exitosa hasta que el reproductor confirme el estado.
4. El cierre de sesión no debe dejar visible contenido protegido al volver a la app.
5. Los errores no deben exponer trazas, credenciales ni rutas internas.
6. La app debe diferenciar errores de autenticación, autorización, red, catálogo y reproducción.
7. Los filtros, búsqueda, favoritos, historial, perfil y otras funciones se implementan solo tras aprobación y confirmación de API.
8. No se presume compatibilidad de protocolo o DRM hasta completar pruebas técnicas.

## 3. Fuera de alcance inicial salvo aprobación

- Panel administrativo.
- Gestión de usuarios o cuentas de otros clientes.
- Pagos y facturación.
- Descargas offline.
- Casting, AirPlay, Chromecast o PiP.
- Perfiles múltiples.
- Control parental.
- Favoritos e historial de reproducción.
- DRM específico.

## 4. Pendientes

Confirmar endpoints, DTO, categorías, reglas de plan/suscripción, protocolos de reproducción, política de sesión, soporte de funciones opcionales y versiones mínimas de Android/iOS.

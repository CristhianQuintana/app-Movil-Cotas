# Pruebas

**Objetivo:** inventariar pruebas que existen en el repo y separarlas de las que esta auditoría ejecutó.  
**Fecha:** 23 de noviembre de 2026.

## Regla de lectura

Un archivo en `test/` demuestra que el caso **está escrito**. No demuestra que haya pasado. En esta redacción **no se ejecutó** `flutter test`. Todos los estados de ejecución de esta tabla son **No ejecutado**.

No hay carpeta `integration_test/`. No hay pruebas de instrumento Android ni de UI en dispositivo. No hay pruebas de rendimiento con cifras. No hay pruebas de seguridad ofensivas.

Conteo por búsqueda de `test(` y `testWidgets(` en `test/*_test.dart`: 32 archivos y del orden de 144 casos. El número exacto puede variar si un caso está generado en un bucle; la búsqueda no expande bucles.

## Automatizadas existentes

| ID | Archivo | Tipo | Módulo | Objetivo |
| --- | --- | --- | --- | --- |
| AUT-01 | `test/widget_test.dart` | Widget | Arranque y cuenta | Login y cierre de sesión del selector |
| AUT-02 | `test/google_sign_in_flow_test.dart` | Widget y unidad | Google | Flujos de token, enlace y cancelación |
| AUT-03 | `test/onboarding_test.dart` | Widget | Intro | Intro de marca |
| AUT-04 | `test/design_updates_test.dart` | Widget | STREAM CODE y descargas | Tarjetas de acceso y una tarjeta de descarga |
| AUT-05 | `test/iptv_mode_test.dart` | Unidad | IPTV | Origen de la línea y que un fallo de LOGIN no se vea en STREAM CODE |
| AUT-06 | `test/session_persist_test.dart` | Unidad | Sesión | Persistencia de sesión |
| AUT-07 | `test/auth_login_device_id_test.dart` | Unidad | Auth | `deviceId` en el login |
| AUT-08 | `test/api_client_test.dart` | Unidad | HTTP | Cliente, refresh y errores |
| AUT-09 | `test/backend_contract_test.dart` | Unidad | Contrato | Formas que el cliente espera |
| AUT-10 | `test/app_config_test.dart` | Unidad | Config | Ambientes y URL |
| AUT-11 | `test/catalog_test.dart` | Unidad | Catálogo | Parseo y listas |
| AUT-12 | `test/catalog_controller_home_test.dart` | Unidad | Inicio LOGIN | Rails de inicio |
| AUT-13 | `test/content_detail_test.dart` | Unidad | Series LOGIN | Detalle |
| AUT-14 | `test/channel_epg_test.dart` | Unidad | Guía | EPG |
| AUT-15 | `test/epg_search_parse_test.dart` | Unidad | Guía | Búsqueda EPG |
| AUT-16 | `test/playback_test.dart` | Unidad | Reproductor | Autorización y modelos |
| AUT-17 | `test/media_url_rewrite_test.dart` | Unidad | Medios | Reescritura de URL |
| AUT-18 | `test/device_link_test.dart` | Unidad | Dispositivos | Listado y approve |
| AUT-19 | `test/device_quota_test.dart` | Unidad | Dispositivos | Cupo |
| AUT-20 | `test/device_filters_test.dart` | Unidad | Dispositivos | Filtros |
| AUT-21 | `test/devices_remote_logout_test.dart` | Unidad | Dispositivos | Aviso de cierre remoto |
| AUT-22 | `test/user_profile_devices_test.dart` | Unidad | Perfil | Cupo en el perfil |
| AUT-23 | `test/device_id_store_test.dart` | Unidad | Dispositivo | Id local |
| AUT-24 | `test/security_basics_test.dart` | Unidad | Seguridad | Reglas básicas de sesión |
| AUT-25 | `test/secret_scan_test.dart` | Unidad | Seguridad | Barrido de secretos en el árbol |
| AUT-26 | `test/performance_system_test.dart` | Widget y unidad | Rendimiento | Perfiles |
| AUT-27 | `test/catalog_announcement_sync_test.dart` | Unidad | Novedades | Sincronización |
| AUT-28 | `test/catalog_announcement_api_test.dart` | Unidad | Novedades | API |
| AUT-29 | `test/catalog_announcement_preferences_test.dart` | Unidad | Novedades | Preferencia |
| AUT-30 | `test/catalog_new_badge_store_test.dart` | Unidad | Catálogo | Insignia nuevo |
| AUT-31 | `test/notifications_page_test.dart` | Widget | Bandeja | Página de avisos |
| AUT-32 | `test/flexible_parsers_test.dart` | Unidad | Parseo | Fechas y campos flexibles |

Precondiciones comunes: `flutter pub get` y los dobles de `test/support/` (`fakes.dart`, almacenes en memoria). No hace falta un teléfono.

Pasos: `flutter test test/<archivo>`. Esperado: el archivo termina con código 0. Obtenido: **No ejecutado**.

## Huecos

| Área | Tipo que no está |
| --- | --- |
| Reproducción en dispositivo | Manual o instrumento. No hay |
| Descarga en segundo plano, pantalla bloqueada y reinicio | No hay prueba nativa del servicio Kotlin |
| iOS | No hay corrida registrada |
| Compatibilidad de fabricantes | No hay matriz |
| Rendimiento medido | No hay |

## Pruebas manuales sugeridas por el producto actual

No están escritas como guion aprobado. Quedan como casos **no ejecutados** y sin evidencia:

| ID | Objetivo |
| --- | --- |
| MAN-01 | Cuenta válida llega al selector |
| MAN-02 | STREAM CODE nuevo, Salir, y al volver aparecen Administrar conexiones y Nueva conexión |
| MAN-03 | Desconectar servicio borra ese servidor de la lista |
| MAN-04 | LOGIN Salir conserva la línea; Desvincular la pide de nuevo |
| MAN-05 | Serie Xtream abre episodios sin pantalla roja de error |
| MAN-06 | Película progresiva se descarga y se ve sin red |

El detalle de esperado está en [criterios](../02-requirements/criterios-de-aceptacion.md).

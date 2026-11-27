# Informe final de cobertura

**Fecha:** 23 de noviembre de 2026.  
**Versión de la app documentada:** 1.0.0+1.  
**Carpeta:** `Document/informes/`.  
**Restricción cumplida:** no se modificó código, interfaz, dependencias ni configuración de la aplicación.

## Documentos elaborados

Índice, tres de visión general, cuatro de requisitos, tres de arquitectura, tres de desarrollo, el manual, cuatro de integraciones, tres de seguridad, cinco de operación y este informe. La estructura pedida está completa, ubicada donde se indicó (`Document/informes`) en lugar de `docs/`.

## Apartados no aplicables

Ningún archivo se dejó vacío. Estos temas no tienen producto equivalente y se dice en el documento correspondiente:

| Tema | Por qué no hay más |
| --- | --- |
| CI de Android y de pruebas | `codemagic.yaml` solo construye iOS sin firma |
| Analítica y crash reporting | No están en `pubspec.yaml` |
| Flavors con nombre | No existen |
| Firma de tienda | El release usa la firma debug; no hay certificado que documentar |
| Capturas del manual | No se tomaron en esta pasada. El manual describe la UI desde los textos y las pantallas del código |

## Historias

Fuente única: `Document/01_Analisis/Historias de usuario.md`.

Recuperadas sin reescribirlas como nuevas: HU-MOV-001 a HU-MOV-012.

También se revisaron `Requerimientos funcionales.md`, `Requerimientos no funcionales.md`, `plan_de_desarrollo.md` y `decisiones.md`. No hay otra lista de historias.

## Estado de funcionalidades

| Grupo | Estado |
| --- | --- |
| Login de cuenta, registro, Google, cierre, refresh | Implementada |
| Catálogo, detalle, búsqueda en cliente, reproductor | Implementada |
| STREAM CODE con varios servidores, Salir y Desconectar servicio | Implementada |
| LOGIN de línea, Salir y Desvincular | Implementada |
| Descargas de película progresiva, dispositivos, soporte, recordatorios, intro | Implementada |
| Red en iOS y pérdida de red medida | Parcial / no verificada |
| «No guardar ninguna contraseña» | Parcial: la de cuenta no; las de IPTV sí, en almacén seguro |
| QR de TV | Parcial: endpoint sin pantalla |
| Favoritos, pagos, control parental, casting | Pendiente (siguen fuera del código) |
| Tiendas, dispositivos de referencia, iOS físico | No verificada |

## Pruebas

32 archivos `*_test.dart`, del orden de 144 casos `test` / `testWidgets`. Existen. **No se ejecutaron** en esta auditoría. No hay pruebas de instrumento ni de dispositivo registradas.

## Pendiente de confirmar

- Versión exacta de Flutter en cada máquina (`flutter --version`).
- `targetSdk` numérico (lo inyecta Flutter).
- Número de despliegue iOS en el proyecto Xcode.
- Si `POST /devices/push-token` llega a usarse sin SDK FCM.
- Política de privacidad, retención y canal de tienda.
- Aprobación de negocio de la búsqueda (HU-MOV-007).
- Lista de teléfonos ya probados por el equipo.

## Limitaciones detectadas (no corregidas)

1. Release Android firmado con la clave de debug.
2. Etiqueta iOS «COTAS IPTV» frente a «COTAS TV» en Android.
3. Permiso de cámara iOS para un QR que la interfaz ya no ofrece.
4. El rechazo de red del login de línea se muestra como credenciales incorrectas.
5. Codemagic no corre pruebas ni firma iOS.
6. El manual no tiene capturas de esta versión.

## Cobertura documental

Método: se listaron los 12 HU, los 20 RF y los 8 RNF de seguridad con ID. Cada uno tiene estado y un archivo de código o la marca de no verificado. Las funciones sin historia se listaron aparte para no fabricar IDs.

Cobertura de la estructura pedida: 28 documentos de la estructura más este informe, todos con contenido. Cobertura de historias originales recuperadas: 12 de 12 fuentes encontradas. Cobertura de ejecución de pruebas: 0 de 32 archivos lanzados en esta auditoría. Esa última cifra es honesta: documentar no es lo mismo que haber vuelto a correr la suite.

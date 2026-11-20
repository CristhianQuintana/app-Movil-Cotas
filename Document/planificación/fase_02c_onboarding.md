# Fase 2c — Flujo de bienvenida, cuenta y soporte

**Fecha:** 28 de octubre de 2026  
**Especificación:** flujo funcional/UX v1.0 (27 oct 2026)  
**Estado:** iteraciones 1–4 implementadas en código con backend real de login; puntos de producto pendientes documentados.

## Objetivo

Tres pantallas de onboarding antes del catálogo:

1. Bienvenida  
2. Vinculación de cuenta XUI existente (provisional)  
3. Soporte y entrada a la app  

## Assets

| Uso | Archivo en app | Origen |
| --- | --- | --- |
| Fondo pasos 1–2 | `assets/branding/onboarding_welcome.png` | `Document/02_Design/mockups/paso 1 y 2.png` |
| Fondo paso 3 | `assets/branding/onboarding_support.png` | `Document/02_Design/mockups/paso 3.png` |
| Logo | `assets/branding/logo_cotas.png` | `Document/02_Design/mockups/logo sin fondo.png` |
| Icono de aplicación | `assets/branding/app_icon.png` + mipmaps/AppIcon | `Document/02_Design/mockups/image.png` |

Textos, burbuja de ayuda, botones y tarjetas de contacto se renderizan en Flutter; no dependen del texto incrustado en los mockups.

## Comportamiento

- Sin sesión: siempre el flujo de 3 pasos (Bienvenida → Cuenta → Soporte), con ingreso en el paso 2.
- Tras «Comenzar a disfrutar»: se marca completado en almacenamiento seguro y se abre el catálogo.
- Arranques posteriores con sesión válida: catálogo.
- Tras cerrar sesión: se limpia el flag y se vuelve a mostrar el flujo de 3 pasos.
- «Saltar» solo omite la bienvenida; no omite validación ni términos.
- Login vía `SessionController` → API COTAS HTTPS (sin acceso directo a XUI/PostgreSQL).
- Solo usuario y contraseña en el paso 2 (sin teléfono).
- Indicador 1–2–3: oculto en bienvenida; misma cabecera en pasos 2 y 3.
- «Siguiente» llama a `POST /api/v1/auth/login` (validación XUI vía backend); no bloquea por health previo.
- Correo de soporte: oculto hasta que `SupportChannels.supportEmail` tenga valor confirmado.
- URLs de términos/privacidad: mensaje informativo hasta confirmación (no se inventan enlaces).

## Pendientes de producto (no inventados)

- ¿Cuenta XUI existente vs. alta nueva? (hoy: existente)
- ¿Usuario, correo o ambos en XUI?
- Confirmar `988 118 021` / WhatsApp
- Correo oficial de soporte
- URLs legales vigentes
- Política de re-mostrar onboarding (logout / reinstalación / cambio de cuenta)

## Pruebas

`test/onboarding_test.dart` cubre ONB-01…05, 07, 09…13 y login post-onboarding.  
Criterio de host: `dart format`, `flutter analyze` (solo infos), `flutter test` en verde.

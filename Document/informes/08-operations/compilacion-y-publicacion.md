# Compilación y publicación

**Objetivo:** describir el proceso que el repo permite hoy, no un proceso de tienda que no está escrito.  
**Fecha:** 23 de noviembre de 2026. **Versión:** 1.0.0+1 (`version` en `pubspec.yaml` = versionName `1.0.0`, versionCode `1`).

## Identificadores

| Pieza | Valor |
| --- | --- |
| Android applicationId | `com.cotasperu.iptv` |
| Namespace | `com.cotasperu.iptv` |
| Nombre de launcher Android | COTAS TV |
| Nombre iOS | COTAS IPTV (`CFBundleDisplayName`) |
| Bundle iOS | El de `PRODUCT_BUNDLE_IDENTIFIER` en el proyecto Xcode. No se copia un valor no leído como constante de producto en este informe |

## Ambientes

| Ambiente | Cómo | Qué cambia |
| --- | --- | --- |
| Desarrollo | `APP_ENV` por defecto | Puede usar el origen público. Cleartext de debug según el manifiesto debug |
| Pruebas | `--dart-define=APP_ENV=staging` y `API_BASE_URL` HTTPS | `AppConfig` rechaza hosts prohibidos y HTTP |
| Producción | `--dart-define=APP_ENV=production` y URL HTTPS | Igual que staging en las reglas de `AppConfig` |

No hay flavors de Gradle con nombre. Un solo `applicationId`.

## Android

Depuración:

```powershell
flutter build apk --debug
```

Salida: `build/app/outputs/flutter-apk/app-debug.apk`.

Release:

```powershell
flutter build apk --release
```

o `flutter build appbundle --release`.

**Firma:** `buildTypes.release.signingConfig` usa la config **debug** (`android/app/build.gradle.kts`). No hay keystore de producción en el repo. No se documenta ninguna contraseña de firma porque no existe en los archivos. Publicar en Play con esta firma no es un flujo de producción.

`minSdk` 24. `compileSdk` y `targetSdk` los pone el Flutter instalado.

## iOS

`codemagic.yaml`, workflow `ios-cotas`:

1. `flutter pub get`
2. `pod install` en `ios/`
3. `flutter build ios --release --no-codesign`
4. Empaqueta `build/ios/iphoneos/Runner.app` en `unsigned_ipa/COTAS-unsigned.ipa`

El artefacto no está firmado. No hay certificados en el repo. Subirlo a App Store así no es posible. No hay workflow de TestFlight.

## Checklist antes de un build de prueba

- [ ] `flutter pub get` termina bien
- [ ] `APP_ENV` y `API_BASE_URL` son los del ambiente deseado
- [ ] No se espera firma de tienda: Android release sigue en debug
- [ ] iOS de CI es IPA sin firmar
- [ ] `flutter test` no forma parte del YAML de CI; hay que lanzarlo aparte

## Publicación

Canal de Play Console o App Store Connect: `Pendiente de confirmación`. No hay ficheros de ficha, política de privacidad ni capturas de tienda en el repo.

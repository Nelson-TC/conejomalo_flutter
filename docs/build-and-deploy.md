# Compilación y Despliegue

Requisitos:
- Flutter 3.35.6 (stable) / Dart 3.9.x
- Android SDK / Xcode según plataforma

Instalación:
- `flutter pub get`

Variables de entorno:
- `API_BASE_URL` se inyecta en tiempo de build con `--dart-define`.
  - Ejemplo: `--dart-define=API_BASE_URL=https://miapi.com/api`

Ejecución local:
- Web (dev): `flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:3000/api`
- Android (emulador): `flutter run -d emulator-5554 --dart-define=API_BASE_URL=http://10.0.2.2:3000/api`
- Android (dispositivo): `flutter run -d <deviceId> --dart-define=API_BASE_URL=http://<IP-host>:3000/api`

Builds:
- Android debug APK: `flutter build apk --dart-define=API_BASE_URL=https://api.prod.com/api`
- Android appbundle: `flutter build appbundle --dart-define=API_BASE_URL=https://api.prod.com/api`
- Web: `flutter build web --dart-define=API_BASE_URL=https://api.prod.com/api`

Notas Android:
- Se añadió permiso `INTERNET` en `AndroidManifest.xml`.
- El label de la app proviene de `@string/app_name` ("Conejo Malo").
- Iconos generados con `flutter_launcher_icons` (ver `pubspec.yaml`).

Troubleshooting build:
- Si ves errores de `JSObject`/`JSNumber` en Android, limpia caché y asegúrate de no importar `dio/browser.dart` fuera del adapter web.
- Si "Failed host lookup": revisa que la URL apunte a un host alcanzable y que tengas `INTERNET` en manifest.

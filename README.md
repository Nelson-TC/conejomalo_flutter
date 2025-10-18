# Conejo Malo (Flutter)

Aplicación Flutter de ecommerce con área de administración. Incluye catálogo, carrito, checkout, pedidos y módulo admin con dashboard, productos, categorías, órdenes, usuarios y roles.

Tecnologías principales:
- Flutter 3.35.6 (stable) / Dart 3.9.x
- Estado: flutter_riverpod 2.x
- Routing: go_router
- HTTP: dio con adapters condicionales (web/io)

## Inicio rápido

1) Dependencias
- Ejecuta `flutter pub get`.

2) API base
- Define la URL de la API en tiempo de ejecución con `--dart-define=API_BASE_URL=...`.
	- Web (dev): `http://localhost:3000/api`
	- Android (emulador): `http://10.0.2.2:3000/api`

3) Ejecutar
- Web: `flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:3000/api`
- Android: `flutter run -d <deviceId> --dart-define=API_BASE_URL=http://10.0.2.2:3000/api`

## Build

- Android APK:
	- `flutter build apk --dart-define=API_BASE_URL=https://api.prod.com/api`
- Android AppBundle:
	- `flutter build appbundle --dart-define=API_BASE_URL=https://api.prod.com/api`
- Web:
	- `flutter build web --dart-define=API_BASE_URL=https://api.prod.com/api`

Notas:
- Android incluye permiso `INTERNET` y el label de la app se define en `@string/app_name`.
- En Web se habilita `withCredentials`; configura el backend con CORS apropiado.

## Documentación

Consulta la carpeta `docs/` para detalles:
- Arquitectura: `docs/architecture.md`
- Estructura del proyecto: `docs/project-structure.md`
- Enrutamiento (GoRouter): `docs/routing.md`
- Estado (Riverpod): `docs/state-management.md`
- Red y API (Dio, CORS): `docs/networking-and-api.md`
- Compilación y despliegue: `docs/build-and-deploy.md`
- Solución de problemas: `docs/troubleshooting.md`
- Contribuir: `docs/contributing.md`

## Licencia

Uso educativo y interno.

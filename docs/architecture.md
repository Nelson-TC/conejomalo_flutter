# Arquitectura

El proyecto sigue una arquitectura modular por features, con una capa core compartida:

- `lib/core/`: utilidades comunes, configuración de tema, cliente HTTP (`ApiClient`), widgets generales.
- `lib/features/`: módulos funcionales (auth, catalog, cart, checkout, orders, admin).
- `lib/widgets/`: layout general (`AppScaffold`) y componentes compartidos.

Principios:
- UI declarativa con Flutter + Material 3.
- Estado gestionado con Riverpod 2.x (StateNotifier + Providers).
- Navegación con GoRouter, rutas anidadas y guards.
- Acceso a red centralizado con Dio y adapters condicionales por plataforma.
- Configuración de entorno por `--dart-define` para la `API_BASE_URL`.

## Flujo alto nivel

- Al iniciar, `main.dart` crea el `ProviderScope` y monta `App`.
- `App` configura `GoRouter` y wrappers (`AuthInitializer`, `CartInitializer`).
- Las pantallas consumen providers para obtener estado/repositorios.
- Los repositorios usan `ApiClient` para llamadas HTTP.

## Decisiones clave

- Dio con adapters condicionales para evitar `dart:js_interop` en Android/iOS: 
  - `adapter_stub.dart` (default)
  - `adapter_io.dart` en `dart.library.io`
  - `adapter_web.dart` en `dart.library.html`
- Cookies: CookieManager sólo en no web; en web se usa `withCredentials`.
- Riverpod 2.x por compatibilidad con patrones StateNotifier existentes.
- GoRouter con `redirect` para proteger el área de admin.

## Errores comunes mitigados

- Build Android fallando por imports web: se evita con imports condicionales.
- Permisos de red Android: `INTERNET` en `AndroidManifest`.
- API base en emulador Android: `http://10.0.2.2:3000/api` por defecto.

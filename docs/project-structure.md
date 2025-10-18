# Estructura del Proyecto

Raíz:
- `pubspec.yaml`: dependencias y config (icons, assets, overrides).
- `analysis_options.yaml`: lints.
- `README.md`: guía rápida.
- `docs/`: documentación técnica.

Código fuente (`lib/`):
- `main.dart`: entrada, ProviderScope.
- `app.dart`: tema, router, providers globales.
- `core/`:
  - `api_client.dart`: cliente Dio, baseUrl, interceptores, adapters.
  - `theme.dart`: colores, estilos.
  - `network/adapter_*.dart`: adapters condicionales (web/io/stub).
  - `widgets/`: utilidades (shimmer, etc.).
- `features/` por áreas:
  - `auth/`: login, session provider, guards.
  - `catalog/`: categorías, productos, repositorio y widgets.
  - `cart/`: carrito, repositorio, inicializador.
  - `checkout/`: checkout UI.
  - `orders/`: confirmación de pedido.
  - `admin/`: dashboard, productos, categorías, órdenes, usuarios, roles, auditoría.
- `widgets/` (raíz): `AppScaffold` con navegación inferior/drawer.

Plataformas:
- `android/`, `ios/`, `web/`, `linux/`, `macos/`, `windows/` generados por Flutter.

Assets:
- `assets/images/`: imágenes y logotipo para íconos.

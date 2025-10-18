# Enrutamiento (GoRouter)

Se usa `go_router` para navegación declarativa, con rutas anidadas y redirecciones.

Entrada principal en `lib/app.dart`:
- Ruta `/` → `HomeScreen`
- Subruta `/admin` protegida por `redirect`: requiere sesión y permiso `canAccessAdmin`.
- Subrutas admin: `dashboard`, `categories`, `products`, `orders(/:id)`, `users`, `roles`, `audit`.
- Rutas tienda: `categories`, `products/:id`, `cart`, `checkout`, `orders/confirm/:id`, `auth`.

Patrones usados:
- `ProviderScope.containerOf(context)` para obtener `ref` en builders de GoRoute y lanzar cargas iniciales (`Future.microtask`).
- Construcción de URLs absolutas cuando procede con `ApiClient.origin`.

Ejemplo de guard:
- En `app.dart`, ruta `admin` hace redirect a `/auth?mode=login` si no hay sesión, o a `/` si el usuario no tiene rol admin.

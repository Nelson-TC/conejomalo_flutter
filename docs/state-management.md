# Gestión de Estado (Riverpod)

Se usa `flutter_riverpod` 2.x con los siguientes patrones:

- `Provider` para dependencias ligeras (repositorios, `CatalogRepository`, `CartRepository`).
- `StateNotifierProvider` + `StateNotifier` para listas, formularios y dashboards (`adminDashboardProvider`, `adminProductsProvider`, etc.).
- `FutureProvider.family` para cargas puntuales (p.ej. `orderFutureProvider`).

Buenas prácticas aplicadas:
- Al entrar a una ruta, se disparan cargas con `Future.microtask` desde los builders.
- Estados inmutables con clases `copyWith` sencillas.
- Separación UI/estado/repositorio.

Migración/compatibilidad:
- Fijado a Riverpod ^2.5.1 para compatibilidad con el patrón existente.

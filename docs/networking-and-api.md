# Red y API (Dio, CORS, adapters)

Cliente central: `lib/core/api_client.dart`
- Configura `Dio` con `baseUrl`, timeouts y headers.
- Interceptor `CookieManager` en plataformas no web para manejar cookies.
- Imports condicionales para seleccionar el adapter según plataforma:
  - `adapter_io.dart` → `IOHttpClientAdapter` en Android/iOS/desktop.
  - `adapter_web.dart` → `BrowserHttpClientAdapter` con `withCredentials = true` en Web.
  - `adapter_stub.dart` → null (deja el default).

Base URL
- Se resuelve así:
  1) Si existe `--dart-define=API_BASE_URL=...`, tiene prioridad.
  2) Web: `http://localhost:3000/api` por defecto.
  3) Android: `http://10.0.2.2:3000/api` para acceder a localhost del host.
  4) Resto: `http://localhost:3000/api`.

CORS y cookies (Web)
- El adapter web habilita `withCredentials`, por lo que el servidor debe permitir:
  - `Access-Control-Allow-Origin` (origen concreto, no `*` si hay credenciales)
  - `Access-Control-Allow-Credentials: true`
  - Exponer/setear cookies `HttpOnly` según sea necesario.

Errores resueltos
- Fallos de build Android por `dart:js_interop`: se evita usando adapters condicionales (no se importan paquetes web en móvil).
- "Failed host lookup" en Android release: agregado permiso `INTERNET` en `AndroidManifest.xml`.

Helpers
- `ApiClient.origin` devuelve el origen sin path, útil para construir URLs absolutas de imágenes/descargas.
- `ApiClient.get()` implementa un pequeño retry para errores de red transitorios en Web.

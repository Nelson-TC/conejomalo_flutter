# Solución de problemas

- Error: `'JSNumber' isn't a type` o `dart:js_interop is not available in runtime` al compilar Android
  - Causa: uso de imports Web en código compartido (p.ej. `dio/browser.dart`).
  - Solución: mantener imports condicionales (`if (dart.library.html)`) y no referenciar tipos web en código común.

- Android: `Failed host lookup`
  - Causa: permiso de red o URL incorrecta.
  - Solución: verifica `INTERNET` en manifest y la `API_BASE_URL` apuntando a un host resolvible.

- No se mantienen cookies en Web
  - Causa: CORS sin credenciales.
  - Solución: habilitar `withCredentials` (ya está) y configurar el servidor con `Access-Control-Allow-Credentials: true` y `Access-Control-Allow-Origin` específico.

- Riverpod errores de API (métodos inexistentes)
  - Causa: versión 3.x incompatible.
  - Solución: usar `flutter_riverpod: ^2.5.1` como en `pubspec.yaml`.

- Imágenes con rutas relativas no cargan
  - Solución: construir URLs absolutas con `ApiClient.origin`.

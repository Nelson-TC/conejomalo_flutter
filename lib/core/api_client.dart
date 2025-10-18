import 'package:dio/dio.dart';
import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio_cookie_manager/dio_cookie_manager.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:io' show Platform;
import 'network/adapter_stub.dart'
  if (dart.library.io) 'network/adapter_io.dart'
  if (dart.library.html) 'network/adapter_web.dart';

/// Simple API client encapsulating Dio configuration for the ecommerce API.
class ApiClient {
  ApiClient._internal()
      : dio = Dio(BaseOptions(
          baseUrl: _resolveBaseUrl(),
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 15),
          headers: {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
          },
        )) {
    // Cookie persistence (in-memory for now). For production you can
    // implement persistence using PersistCookieJar with path_provider.
    // En web NO usar CookieManager (el navegador gestiona cookies automáticamente)
    // y se debe permitir credenciales para que se envíen las cookies httpOnly.
    if (!kIsWeb) {
      final jar = CookieJar();
      dio.interceptors.add(CookieManager(jar));
    }
    // Set platform-specific adapter if provided by conditional import
    final platformAdapter = createAdapter();
    if (platformAdapter != null) {
      dio.httpClientAdapter = platformAdapter;
    }
    // Nota para Web: el adapter_web habilita withCredentials y requiere CORS con Allow-Credentials: true.
    dio.interceptors.add(
      LogInterceptor(
        requestBody: true,
        responseBody: true,
        logPrint: (obj) {
          // ignore: avoid_print
          print(obj);
        },
      ),
    );
  }

  static final ApiClient _instance = ApiClient._internal();
  static ApiClient get I => _instance;

  final Dio dio;

  /// Generic GET with simple retry for transient network layer issues.
  Future<Response<T>> get<T>(String path,
      {Map<String, dynamic>? query, int retries = 1}) async {
    int attempt = 0;
    while (true) {
      attempt++;
      try {
        final res = await dio.get<T>(path, queryParameters: query);
        return res;
      } on DioException catch (e) {
        // XMLHttpRequest generic network error (Flutter Web) -> map to message
        final isNetLayer = e.type == DioExceptionType.unknown &&
            e.message != null &&
            e.message!.contains('XMLHttpRequest');
        if (isNetLayer && attempt <= retries) {
          await Future.delayed(const Duration(milliseconds: 350));
          continue; // retry
        }
        rethrow;
      }
    }
  }

  // Permite inyectar la URL base en tiempo de ejecución con:
  //   --dart-define=API_BASE_URL=https://conejomalo-r9ym.vercel.app/api
  // Útil para builds nativas apuntando a producción sin tocar el código.
  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');

  static String _resolveBaseUrl() {
    // 1) Si viene definida por --dart-define, usarla siempre.
    if (_envBaseUrl.isNotEmpty) return _envBaseUrl;

    if (kIsWeb) {
      // En web asumimos mismo host (si sirves Flutter desde otro puerto ajusta aquí):
      // Usa window.location.origin (pero para evitar import dart:html aquí puedes dejar fijo o inyectar).
      return 'http://localhost:3000/api';
    }
    try {
      if (Platform.isAndroid) return 'http://10.0.2.2:3000/api';
    } catch (_) {
      // ignore: avoid_print
      print('No se pudo detectar plataforma, usando localhost');
    }
    return 'http://localhost:3000/api';
  }

  /// Origin sin path (por ejemplo: http://localhost:3000) útil para construir URLs absolutas
  static String get origin {
    final u = Uri.parse(ApiClient.I.dio.options.baseUrl);
    final port = (u.hasPort && u.port != 0) ? ':${u.port}' : '';
    return '${u.scheme}://${u.host}$port';
  }
}

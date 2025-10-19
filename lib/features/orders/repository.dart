import 'package:conejomalo_flutter/core/api_client.dart';
import 'package:dio/dio.dart' as dio;

// Optional overrides via --dart-define to match backend paths precisely
const String _ordersMinePathOverride = String.fromEnvironment('ORDERS_MINE_PATH');

class OrdersRepository {
  final _dio = ApiClient.I.dio;

  List<Map<String, dynamic>> _asListOfMap(
    dynamic data, {
    List<String> tryKeys = const [
      'data',
      'items',
      'list',
      'results',
      'orders',
      'content', // common in Spring Data
      'rows', // some table-like APIs
    ],
  }) {
    if (data == null) return const [];
    if (data is List) return data.cast<Map>().map((e) => e.cast<String, dynamic>()).toList();
    if (data is Map) {
      final m = data.cast<String, dynamic>();
      for (final k in tryKeys) {
        final v = m[k];
        if (v is List) return v.cast<Map>().map((e) => e.cast<String, dynamic>()).toList();
        if (v is Map && v['items'] is List) {
          return (v['items'] as List).cast<Map>().map((e) => e.cast<String, dynamic>()).toList();
        }
      }
      // some APIs wrap in {orders: {items: []}}
      if (m['orders'] is Map && (m['orders'] as Map)['items'] is List) {
        return ((m['orders'] as Map)['items'] as List).cast<Map>().map((e) => e.cast<String, dynamic>()).toList();
      }
    }
    return const [];
  }

  

  Future<Map<String, dynamic>> createOrder({
    required String customer,
    required String email,
    required String phone,
    required String address,
  }) async {
    final payload = {
      'customer': customer,
      'email': email,
      'phone': phone,
      'address': address,
    };
    // Algunos backends usan rutas distintas; probamos alternativas si 404.
    final candidates = <String>[
      '/orders',
      '/order',
      '/checkout/orders',
      '/checkout/order',
      '/shop/orders',
      '/store/orders',
    ];
    dio.Response res;
    dio.DioException? last404;
    for (final path in candidates) {
      try {
        res = await _dio.post(path, data: payload);
        if (res.statusCode != null && res.statusCode! >= 200 && res.statusCode! < 300) {
          return (res.data is Map) ? (res.data as Map).cast<String, dynamic>() : <String, dynamic>{'raw': res.data};
        }
      } on dio.DioException catch (e) {
        if (e.response?.statusCode == 404) {
          last404 = e; // intenta siguiente ruta
          continue;
        }
        rethrow; // otros códigos: propagar
      }
    }
    // Si llegamos aquí, todas las rutas fallaron con 404.
    throw last404 ?? dio.DioException(requestOptions: dio.RequestOptions(path: candidates.first), message: 'Order endpoint not found');
  }

  Future<Map<String, dynamic>> getOrder(String id) async {
    final cleanId = id.startsWith('#') ? id.substring(1) : id;
    final candidates = <String>[
      '/api/orders/mine/$cleanId',
      '/orders/mine/$cleanId',
      '/orders/$cleanId',
      '/order/$cleanId',
      '/orders/code/$cleanId',
      '/order/code/$cleanId',
      '/orders/by-code/$cleanId',
      '/checkout/orders/$cleanId',
      '/shop/orders/$cleanId',
      '/store/orders/$cleanId',
    ];
    for (final path in candidates) {
      try {
        final res = await _dio.get(path);
        if (res.statusCode != null && res.statusCode! >= 200 && res.statusCode! < 300) {
          return (res.data is Map) ? (res.data as Map).cast<String, dynamic>() : <String, dynamic>{'raw': res.data};
        }
      } on dio.DioException catch (e) {
        if (e.response?.statusCode == 404) {
          continue; // probar siguiente
        }
        rethrow;
      }
    }
    // Intentos finales con query params por id/code
    for (final qp in [
      {'id': cleanId},
      {'code': cleanId},
    ]) {
      try {
        final res = await _dio.get('/orders', queryParameters: qp);
        if (res.statusCode != null && res.statusCode! >= 200 && res.statusCode! < 300) {
          return (res.data is Map) ? (res.data as Map).cast<String, dynamic>() : <String, dynamic>{'raw': res.data};
        }
      } on dio.DioException catch (e) {
        if (e.response?.statusCode == 404) {
          continue;
        }
        rethrow;
      }
    }
    final tried = [...candidates, '/orders?id=$cleanId', '/orders?code=$cleanId'].join(', ');
    throw dio.DioException(
      requestOptions: dio.RequestOptions(path: '/orders'),
      message: 'Order not found (tried: $tried)',
    );
  }

  Future<List<Map<String, dynamic>>> listMine({int page = 1, int? per, String? status}) async {
    // Canónico según especificación: /api/orders/mine
    final qp = <String, dynamic>{
      'page': page,
      if (per != null) 'per': per,
      if (status != null && status.isNotEmpty) 'status': status,
    };
    final primary = _ordersMinePathOverride.isNotEmpty ? _ordersMinePathOverride : '/api/orders/mine';
    try {
      final res = await _dio.get(primary, queryParameters: qp);
      if (res.statusCode != null && res.statusCode! >= 200 && res.statusCode! < 300) {
        return _asListOfMap(res.data, tryKeys: const ['items', 'data', 'orders', 'content', 'rows']);
      }
    } on dio.DioException catch (e) {
      // Si 404 o 405, intentamos rutas legacy como respaldo.
      if (![404, 405].contains(e.response?.statusCode)) rethrow;
    }

    // Fallbacks legacy (por compatibilidad previa)
    final candidates = <String>[
      '/orders',
      '/orders/mine',
      '/account/orders',
      '/me/orders',
      '/users/me/orders',
      '/user/orders',
      '/my/orders',
      '/customer/orders',
      '/shop/orders/mine',
      '/store/orders/mine',
    ];
    dio.DioException? lastErr;
    for (final path in candidates) {
      try {
        final res = await _dio.get(path, queryParameters: qp);
        if (res.statusCode != null && res.statusCode! >= 200 && res.statusCode! < 300) {
          return _asListOfMap(res.data);
        }
      } on dio.DioException catch (e) {
        lastErr = e;
        if ([401, 403, 404, 405].contains(e.response?.statusCode)) continue;
        rethrow;
      }
    }
    throw lastErr ?? dio.DioException(requestOptions: dio.RequestOptions(path: primary), message: 'Orders list endpoint not found');
  }
}

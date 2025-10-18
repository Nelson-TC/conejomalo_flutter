import 'package:conejomalo_flutter/core/api_client.dart';
import 'package:conejomalo_flutter/features/catalog/models.dart';

class CartRepository {
  final _dio = ApiClient.I.dio;

  Future<Map<String, dynamic>> getCart() async {
    final res = await _dio.get('/cart');
    return res.data as Map<String, dynamic>;
  }

  Future<void> add(String productId, int qty) async {
    await _dio.post('/cart', data: {'productId': productId, 'qty': qty});
  }

  Future<void> update(String productId, int qty) async {
    await _dio.put('/cart', data: {'productId': productId, 'qty': qty});
  }

  Future<void> remove(String productId) async {
    await _dio.delete('/cart', data: {'productId': productId});
  }
}

class CartState {
  final List<CartLine> lines;
  final double subtotal;
  final bool loading;
  final String? error;

  CartState({
    required this.lines,
    required this.subtotal,
    required this.loading,
    this.error,
  });

  factory CartState.initial() => CartState(
        lines: const [],
        subtotal: 0,
        loading: false,
      );

  CartState copyWith({
    List<CartLine>? lines,
    double? subtotal,
    bool? loading,
    String? error,
  }) =>
      CartState(
        lines: lines ?? this.lines,
        subtotal: subtotal ?? this.subtotal,
        loading: loading ?? this.loading,
        error: error,
      );
}

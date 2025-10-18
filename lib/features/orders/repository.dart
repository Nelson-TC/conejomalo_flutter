import 'package:conejomalo_flutter/core/api_client.dart';

class OrdersRepository {
  final _dio = ApiClient.I.dio;

  Future<Map<String, dynamic>> createOrder({
    required String customer,
    required String email,
    required String phone,
    required String address,
  }) async {
    final res = await _dio.post('/orders', data: {
      'customer': customer,
      'email': email,
      'phone': phone,
      'address': address,
    });
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getOrder(String id) async {
    final res = await _dio.get('/orders/$id');
    return res.data as Map<String, dynamic>;
  }
}

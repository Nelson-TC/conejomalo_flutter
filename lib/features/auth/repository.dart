import 'package:conejomalo_flutter/core/api_client.dart';
import 'models.dart';

class AuthRepository {
  final _dio = ApiClient.I.dio;

  Future<Session?> me() async {
    final res = await _dio.get('/auth/me', options: null);
    final data = res.data as Map<String, dynamic>;
    final authed = data['authenticated'] == true;
    if (!authed) return null;
    return Session(
      sub: (data['sub'] ?? '').toString(),
      email: (data['email'] ?? '').toString(),
      name: (data['name'] ?? '').toString(),
      role: (data['role'] ?? '').toString(),
      permissions: (data['permissions'] as List?)?.map((e) => e.toString()).toList() ?? const [],
    );
  }

  Future<void> login({required String email, required String password}) async {
    await _dio.post('/auth/login', data: {
      'email': email,
      'password': password,
    });
  }

  Future<void> register({required String name, required String email, required String password}) async {
    await _dio.post('/auth/register', data: {
      'name': name,
      'email': email,
      'password': password,
    });
  }

  Future<void> logout() async {
    await _dio.post('/auth/logout');
  }
}

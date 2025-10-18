import '../../core/api_client.dart';
import '../catalog/models.dart' as catalog;
import 'package:dio/dio.dart' as dio;
import 'dart:typed_data';
import 'dart:convert';

class Paginated<T> {
  final List<T> items;
  final int page;
  final int per;
  final int total;
  final int totalPages;
  Paginated({required this.items, required this.page, required this.per, required this.total, required this.totalPages});
}

class AdminRepository {
  final _dio = ApiClient.I.dio;
  String? _mapGranularity(String? g) {
    if (g == null) return null;
    switch (g) {
      case 'd':
        return 'day';
      case 'w':
        return 'week';
      case 'm':
        return 'month';
      default:
        return g; // passthrough if already in long form
    }
  }

  // ---- Response parsing helpers ----
  Map<String, dynamic> _asMap(dynamic data) {
    if (data == null) return <String, dynamic>{};
    if (data is Map) return data.cast<String, dynamic>();
    // Try to unwrap common envelope keys if given a Map-like object
    try {
      final m = Map<String, dynamic>.from(data as Map);
      if (m.containsKey('data') && m['data'] is Map) return Map<String, dynamic>.from(m['data'] as Map);
      if (m.containsKey('summary') && m['summary'] is Map) return Map<String, dynamic>.from(m['summary'] as Map);
      return m;
    } catch (_) {
      return <String, dynamic>{};
    }
  }

  List<Map<String, dynamic>> _asListOfMap(dynamic data, {List<String> tryKeys = const ['data', 'items', 'list', 'results', 'timeseries', 'series']}) {
    if (data == null) return <Map<String, dynamic>>[];
    if (data is List) {
      return data
          .where((e) => e is Map)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList(growable: false);
    }
    if (data is Map) {
      for (final k in tryKeys) {
        final v = data[k];
        if (v is List) {
          return v
              .where((e) => e is Map)
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList(growable: false);
        }
      }
      // Sometimes categories/status come as an object {label: value}
      // Convert into list of {label, value}
      final entries = data.entries
          .where((e) => e.value is num)
          .map((e) => <String, dynamic>{'label': e.key, 'value': e.value})
          .toList(growable: false);
      if (entries.isNotEmpty) return entries;
    }
    return <Map<String, dynamic>>[];
  }

  Future<Paginated<catalog.Product>> fetchProducts({int page = 1, int per = 20, String? q, String? cat, String? sort, String active = 'all'}) async {
    final res = await _dio.get('/admin/products', queryParameters: {
      'page': page,
      'per': per,
      if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
      if (cat != null && cat.trim().isNotEmpty) 'cat': cat.trim(),
      if (sort != null && sort.isNotEmpty) 'sort': sort,
      if (active.isNotEmpty) 'active': active,
    });
    final data = res.data as Map<String, dynamic>;
    final items = (data['items'] as List).map((e) => catalog.Product.fromJson(e as Map<String, dynamic>)).toList();
    return Paginated(
      items: items,
      page: (data['page'] ?? 1) as int,
      per: (data['per'] ?? items.length) as int,
      total: (data['total'] ?? items.length) as int,
      totalPages: (data['totalPages'] ?? 1) as int,
    );
  }

  Future<catalog.Product> createProduct({required String name, required String slug, required double price, String? description, String? imageUrl, String? categoryId, bool active = true}) async {
    final res = await _dio.post('/admin/products', data: {
      'name': name,
      'slug': slug,
      'price': price,
      'description': description,
      'imageUrl': imageUrl,
      'categoryId': categoryId,
      'active': active,
    });
    return catalog.Product.fromJson((res.data as Map).cast<String, dynamic>());
  }

  Future<catalog.Product> updateProduct(String id, {String? name, String? slug, double? price, String? description, String? imageUrl, String? categoryId, bool? active}) async {
    final body = <String, dynamic>{};
    if (name != null) body['name'] = name;
    if (slug != null) body['slug'] = slug;
    if (price != null) body['price'] = price;
    if (description != null) body['description'] = description;
    if (imageUrl != null) body['imageUrl'] = imageUrl;
    if (categoryId != null) body['categoryId'] = categoryId;
    if (active != null) body['active'] = active;
    final res = await _dio.put('/admin/products/$id', data: body);
    return catalog.Product.fromJson((res.data as Map).cast<String, dynamic>());
  }

  Future<void> deleteProduct(String id) async {
    await _dio.delete('/admin/products/$id');
  }

  // ---- Upload helpers ----
  Future<String> uploadImage({required Uint8List bytes, required String filename, String kind = 'generic'}) async {
    final form = dio.FormData.fromMap({
      'file': dio.MultipartFile.fromBytes(bytes, filename: filename),
      'kind': kind,
    });
    final res = await _dio.post('/admin/uploads/image', data: form, options: dio.Options(contentType: 'multipart/form-data'));
    final data = res.data is Map ? (res.data as Map).cast<String, dynamic>() : <String, dynamic>{};
    return (data['url'] ?? data['imageUrl'] ?? data['location'] ?? '').toString();
  }

  Future<Paginated<catalog.Category>> fetchCategories({int page = 1, int per = 20, String? q}) async {
    final res = await _dio.get('/admin/categories', queryParameters: {
      'page': page,
      'per': per,
      if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
    });
    final raw = res.data;
    List list = const [];
    int outPage = 1, outPer = 0, outTotal = 0, outTotalPages = 1;
    if (raw is List) {
      list = raw;
      outPer = list.length;
      outTotal = list.length;
    } else if (raw is Map) {
      final m = raw.cast<String, dynamic>();
      list = (m['items'] as List?) ?? (m['categories'] as List?) ?? (m['data'] as List?) ?? (m['results'] as List?) ?? (m['list'] as List?) ?? const [];
      // algunos backends envuelven items en m['data']['items']
      if (list.isEmpty && m['data'] is Map) {
        final d = (m['data'] as Map);
        list = (d['items'] as List?) ?? (d['categories'] as List?) ?? const [];
      }
      outPage = (m['page'] ?? m['currentPage'] ?? 1) as int;
  outPer = (m['per'] ?? m['pageSize'] ?? (list.length)) as int;
  outTotal = (m['total'] ?? m['count'] ?? (list.length)) as int;
      outTotalPages = (m['totalPages'] ?? m['pages'] ?? 1) as int;
    }
    final items = list
        .whereType<Map>()
        .map((e) => e.cast<String, dynamic>())
        .map((e) => catalog.Category(
              id: (e['id'] ?? e['_id'] ?? '').toString(),
              name: (e['name'] ?? e['title'] ?? '').toString(),
              active: (e['active'] == true) || (e['isActive'] == true) || (e['enabled'] == true) || ((e['status'] ?? '').toString().toLowerCase() == 'active'),
              slug: (e['slug'] ?? e['handle']) as String?,
              imageUrl: (e['imageUrl'] ?? e['image_url'] ?? e['image']) as String?,
            ))
        .toList(growable: false);
    return Paginated(
      items: items,
      page: outPage,
      per: outPer == 0 ? items.length : outPer,
      total: outTotal == 0 ? items.length : outTotal,
      totalPages: outTotalPages,
    );
  }

  Future<catalog.Category> createCategory({required String name, bool active = true, String? slug, String? imageUrl}) async {
    final res = await _dio.post('/admin/categories', data: {
      'name': name,
      'active': active,
      if (slug != null && slug.trim().isNotEmpty) 'slug': slug.trim(),
      if (imageUrl != null && imageUrl.trim().isNotEmpty) 'imageUrl': imageUrl.trim(),
    });
    final data = res.data is Map ? (res.data as Map).cast<String, dynamic>() : <String, dynamic>{};
    return catalog.Category(
      id: (data['id']).toString(),
      name: (data['name'] ?? name) as String,
      active: (data['active'] ?? active) == true,
      slug: data['slug'] as String?,
      imageUrl: data['imageUrl'] as String?,
    );
  }

  Future<catalog.Category> updateCategory(String id, {String? name, bool? active, String? slug, String? imageUrl}) async {
    final body = <String, dynamic>{};
    if (name != null) body['name'] = name;
    if (active != null) body['active'] = active;
    if (slug != null) body['slug'] = slug;
    if (imageUrl != null) body['imageUrl'] = imageUrl;
    final res = await _dio.put('/admin/categories/$id', data: body);
    final data = res.data is Map ? (res.data as Map).cast<String, dynamic>() : <String, dynamic>{};
    return catalog.Category(
      id: (data['id'] ?? id).toString(),
      name: (data['name'] ?? name ?? '') as String,
      active: (data['active'] ?? active ?? true) == true,
      slug: data['slug'] as String?,
      imageUrl: data['imageUrl'] as String?,
    );
  }

  Future<void> deleteCategory(String id) async {
    await _dio.delete('/admin/categories/$id');
  }

  Future<Paginated<UserRow>> fetchUsers({int page = 1, int per = 20, String? q}) async {
    final res = await _dio.get('/admin/users', queryParameters: {
      'page': page,
      'per': per,
      if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
    });
    final raw = res.data;
    List list = const [];
    int outPage = 1, outPer = per, outTotal = 0, outTotalPages = 1;
    if (raw is List) {
      list = raw;
      outPer = list.length;
      outTotal = list.length;
    } else if (raw is Map) {
      final m = raw.cast<String, dynamic>();
      list = (m['items'] as List?) ?? (m['users'] as List?) ?? (m['data'] as List?) ?? (m['results'] as List?) ?? const [];
      if (list.isEmpty && m['data'] is Map) {
        final d = (m['data'] as Map);
        list = (d['items'] as List?) ?? (d['users'] as List?) ?? const [];
      }
      outPage = (m['page'] ?? m['currentPage'] ?? 1) as int;
      outPer = (m['per'] ?? m['pageSize'] ?? (list.length)) as int;
      outTotal = (m['total'] ?? m['count'] ?? (list.length)) as int;
      outTotalPages = (m['totalPages'] ?? m['pages'] ?? 1) as int;
    }
  final items = list
        .whereType<Map>()
        .map((e) => e.cast<String, dynamic>())
        .map((e) => UserRow(
              id: e['id'].toString(),
              email: (e['email'] ?? '').toString(),
              name: (e['name'] ?? '').toString(),
        role: (e['role'] ?? (e['roles'] is List && (e['roles'] as List).isNotEmpty ? (e['roles'] as List).first : '')).toString(),
        roles: (e['roles'] is List) ? (e['roles'] as List).map((r) => r.toString()).toList() : ((e['role'] != null) ? [e['role'].toString()] : <String>[]),
        createdAt: (e['createdAt'] ?? e['created_at'] ?? e['created'] ?? '')?.toString(),
            ))
        .toList(growable: false);
    return Paginated(
      items: items,
      page: outPage,
      per: outPer == 0 ? items.length : outPer,
      total: outTotal == 0 ? items.length : outTotal,
      totalPages: outTotalPages,
    );
  }

  Future<List<RoleRow>> fetchRoles() async {
    final res = await _dio.get('/admin/roles');
    final raw = res.data;
    List list = const [];
    if (raw is List) {
      list = raw;
    } else if (raw is Map) {
      final m = raw.cast<String, dynamic>();
      list = (m['items'] as List?) ?? (m['roles'] as List?) ?? (m['data'] as List?) ?? (m['results'] as List?) ?? const [];
      if (list.isEmpty && m['data'] is Map) {
        final d = (m['data'] as Map);
        list = (d['items'] as List?) ?? (d['roles'] as List?) ?? const [];
      }
    }
    return list
        .whereType<Map>()
        .map((e) => e.cast<String, dynamic>())
        .map((e) => RoleRow(
              id: (e['id'] ?? e['_id'])?.toString(),
              name: (e['name'] ?? '').toString(),
              label: (e['label'] ?? e['displayName'])?.toString(),
              description: (e['description'] ?? '')?.toString(),
              permissions: ((e['permissions'] as List?) ?? const []).map((p) => p.toString()).toList(),
              usersCount: (() {
                final u = e['users'];
                final uc = e['usersCount'] ?? e['users_count'];
                if (uc is int) return uc;
                if (u is int) return u;
                if (u is List) return u.length;
                final s = (uc ?? '0').toString();
                return int.tryParse(s) ?? 0;
              })(),
            ))
        .toList(growable: false);
  }

  Future<RoleRow?> fetchRole(String name) async {
    final res = await _dio.get('/admin/roles/$name');
    final d = res.data is Map ? (res.data as Map).cast<String, dynamic>() : <String, dynamic>{};
    final data = d.containsKey('data') && d['data'] is Map ? (d['data'] as Map).cast<String, dynamic>() : d;
    if (data.isEmpty) return null;
    return RoleRow(
      id: (data['id'] ?? data['_id'])?.toString(),
      name: (data['name'] ?? name).toString(),
      label: (data['label'] ?? data['displayName'])?.toString(),
      description: (data['description'] ?? '')?.toString(),
      permissions: ((data['permissions'] as List?) ?? const []).map((p) => p.toString()).toList(),
      usersCount: (data['usersCount'] ?? data['users_count'] ?? 0) is int
          ? (data['usersCount'] ?? data['users_count'] ?? 0) as int
          : int.tryParse(((data['usersCount'] ?? data['users_count'] ?? '0').toString())) ?? 0,
    );
  }

  Future<RoleRow> createRole({required String name, required String label, String? description, required List<String> permissions}) async {
    final res = await _dio.post('/admin/roles', data: {
      'name': name,
      'label': label,
      if (description != null) 'description': description,
      'permissions': permissions,
    });
    final d = res.data is Map ? (res.data as Map).cast<String, dynamic>() : <String, dynamic>{};
    return RoleRow(
      id: (d['id'] ?? d['_id'])?.toString(),
      name: (d['name'] ?? name).toString(),
      label: (d['label'] ?? d['displayName'])?.toString(),
      description: (d['description'] ?? '')?.toString(),
      permissions: ((d['permissions'] as List?) ?? permissions).map((p) => p.toString()).toList(),
      usersCount: (d['usersCount'] ?? d['users_count'] ?? 0) is int ? (d['usersCount'] ?? d['users_count'] ?? 0) as int : 0,
    );
  }

  Future<RoleRow> updateRole(String name, {String? label, String? description, List<String>? permissions}) async {
    final body = <String, dynamic>{};
    if (label != null) body['label'] = label;
    if (description != null) body['description'] = description;
    if (permissions != null) body['permissions'] = permissions;
    final res = await _dio.put('/admin/roles/$name', data: body);
    final d = res.data is Map ? (res.data as Map).cast<String, dynamic>() : <String, dynamic>{};
    return RoleRow(
      id: (d['id'] ?? d['_id'])?.toString(),
      name: (d['name'] ?? name).toString(),
      label: (d['label'] ?? d['displayName'])?.toString(),
      description: (d['description'] ?? '')?.toString(),
      permissions: ((d['permissions'] as List?) ?? const []).map((p) => p.toString()).toList(),
      usersCount: (d['usersCount'] ?? d['users_count'] ?? 0) is int ? (d['usersCount'] ?? d['users_count'] ?? 0) as int : 0,
    );
  }

  Future<void> deleteRole(String name) async {
    await _dio.delete('/admin/roles/$name');
  }

  // ---- Role assignments (users <-> roles) ----
  Future<List<UserRow>> fetchRoleUsers(String roleName) async {
    final res = await _dio.get('/admin/roles/$roleName/users');
    final raw = res.data;
    List list = const [];
    if (raw is List) {
      list = raw;
    } else if (raw is Map) {
      final m = raw.cast<String, dynamic>();
      list = (m['items'] as List?) ?? (m['users'] as List?) ?? (m['data'] as List?) ?? (m['results'] as List?) ?? const [];
      if (list.isEmpty && m['data'] is Map) {
        final d = (m['data'] as Map);
        list = (d['items'] as List?) ?? (d['users'] as List?) ?? const [];
      }
    }
    return list
        .whereType<Map>()
        .map((e) => e.cast<String, dynamic>())
        .map((e) => UserRow(
              id: (e['id'] ?? e['_id'] ?? '').toString(),
              email: (e['email'] ?? '').toString(),
              name: (e['name'] ?? '').toString(),
              role: (e['role'] ?? (e['roles'] is List && (e['roles'] as List).isNotEmpty ? (e['roles'] as List).first : '')).toString(),
              roles: (e['roles'] is List) ? (e['roles'] as List).map((r) => r.toString()).toList() : const <String>[],
              createdAt: (e['createdAt'] ?? '')?.toString(),
            ))
        .toList(growable: false);
  }

  Future<bool> assignUserToRole(String roleName, {String? userId, String? email}) async {
    final body = <String, dynamic>{};
    if (userId != null && userId.isNotEmpty) body['userId'] = userId;
    if (email != null && email.isNotEmpty) body['email'] = email;
    final res = await _dio.post('/admin/roles/$roleName/assign', data: body);
    return res.statusCode != null && res.statusCode! >= 200 && res.statusCode! < 300;
  }

  Future<bool> removeUserFromRole(String roleName, String userId) async {
    final res = await _dio.delete('/admin/roles/$roleName/users/$userId');
    return res.statusCode != null && res.statusCode! >= 200 && res.statusCode! < 300;
  }

  Future<UserRow> updateUserRole(String id, String role) async {
    final res = await _dio.put('/admin/users/$id/role', data: {'role': role});
    final d = res.data is Map ? (res.data as Map).cast<String, dynamic>() : <String, dynamic>{};
    return UserRow(
      id: (d['id'] ?? id).toString(),
      email: (d['email'] ?? '') as String,
      name: (d['name'] ?? '') as String,
      role: (d['role'] ?? role) as String,
    );
  }

  Future<UserRow> createUser({required String email, String? name, required List<String> roles, required String password}) async {
    final res = await _dio.post('/admin/users', data: {
      'email': email,
      if (name != null && name.trim().isNotEmpty) 'name': name.trim(),
      'roles': roles,
      'password': password,
    });
    final d = res.data is Map ? (res.data as Map).cast<String, dynamic>() : <String, dynamic>{};
    return UserRow(
      id: (d['id'] ?? '').toString(),
      email: (d['email'] ?? email) as String,
      name: (d['name'] ?? (name ?? '')) as String,
      role: (d['role'] ?? (d['roles'] is List && (d['roles'] as List).isNotEmpty ? (d['roles'] as List).first : '')).toString(),
      roles: (d['roles'] is List) ? (d['roles'] as List).map((r) => r.toString()).toList() : ((d['role'] != null) ? [d['role'].toString()] : <String>[]),
      createdAt: (d['createdAt'] ?? '').toString(),
    );
  }

  Future<UserRow> updateUser(String id, {String? email, String? name, List<String>? roles, String? password}) async {
    final body = <String, dynamic>{};
    if (email != null) body['email'] = email;
    if (name != null) body['name'] = name;
    if (roles != null) body['roles'] = roles;
    if (password != null && password.isNotEmpty) body['password'] = password;
    final res = await _dio.put('/admin/users/$id', data: body);
    final d = res.data is Map ? (res.data as Map).cast<String, dynamic>() : <String, dynamic>{};
    return UserRow(
      id: (d['id'] ?? id).toString(),
      email: (d['email'] ?? email ?? '') as String,
      name: (d['name'] ?? name ?? '') as String,
      role: (d['role'] ?? (d['roles'] is List && (d['roles'] as List).isNotEmpty ? (d['roles'] as List).first : '')).toString(),
      roles: (d['roles'] is List) ? (d['roles'] as List).map((r) => r.toString()).toList() : ((d['role'] != null) ? [d['role'].toString()] : <String>[]),
      createdAt: (d['createdAt'] ?? '').toString(),
    );
  }

  Future<Paginated<AuditRow>> fetchAudit({int limit = 50, String? cursor, String? q}) async {
    final res = await _dio.get('/admin/audit', queryParameters: {
      'limit': limit,
      if (cursor != null) 'cursor': cursor,
      if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
    });
    final data = res.data as Map<String, dynamic>;
    final items = (data['items'] as List)
        .map((e) => AuditRow(
              id: e['id'].toString(),
              createdAt: e['createdAt'] as String,
              userEmail: (e['userEmail'] ?? '') as String,
              action: e['action'] as String,
              entity: e['entity'] as String,
              entityId: (e['entityId'] ?? '') as String,
              metadata: (() {
                final m = (e['metadata'] ?? e['meta'] ?? e['payload']);
                if (m == null) return null;
                if (m is String) return m;
                try { return jsonEncode(m); } catch (_) { return m.toString(); }
              })(),
            ))
        .toList();
    return Paginated(items: items, page: 1, per: items.length, total: items.length, totalPages: 1);
  }

  // Cursor-based audit pagination
  Future<AuditPage> fetchAuditCursor({int limit = 50, String? cursor, String? q}) async {
    final res = await _dio.get('/admin/audit', queryParameters: {
      'limit': limit,
      if (cursor != null) 'cursor': cursor,
      if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
    });
    final data = res.data is Map ? (res.data as Map).cast<String, dynamic>() : <String, dynamic>{};
    final list = (data['items'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => e.cast<String, dynamic>())
        .map((e) => AuditRow(
              id: (e['id'] ?? '').toString(),
              createdAt: (e['createdAt'] ?? '') as String,
              userEmail: (e['userEmail'] ?? '') as String,
              action: (e['action'] ?? '') as String,
              entity: (e['entity'] ?? '') as String,
              entityId: (e['entityId'] ?? '') as String,
              metadata: (() {
                final m = (e['metadata'] ?? e['meta'] ?? e['payload']);
                if (m == null) return null;
                if (m is String) return m;
                try { return jsonEncode(m); } catch (_) { return m.toString(); }
              })(),
            ))
        .toList(growable: false);
    final next = (data['nextCursor'] ?? data['next'] ?? data['cursor'] ?? null);
    final nextCursor = next == null ? null : next.toString().isEmpty ? null : next.toString();
    return AuditPage(items: list, nextCursor: nextCursor);
  }

  // -------- Orders --------
  Future<Paginated<OrderRow>> fetchOrders({int page = 1, int per = 20, String? q, String status = 'PENDING'}) async {
    final res = await _dio.get('/admin/orders', queryParameters: {
      'page': page,
      'per': per,
      if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
      if (status.isNotEmpty && status.toUpperCase() != 'ALL') 'status': status.toUpperCase(),
    });
    final raw = res.data;
    List list = const [];
    int outPage = 1, outPer = per, outTotal = 0, outTotalPages = 1;
    if (raw is List) {
      list = raw;
      outPer = list.length;
      outTotal = list.length;
    } else if (raw is Map) {
      final m = raw.cast<String, dynamic>();
      list = (m['items'] as List?) ?? (m['data'] as List?) ?? (m['orders'] as List?) ?? (m['results'] as List?) ?? const [];
      if (list.isEmpty && m['data'] is Map) {
        final d = (m['data'] as Map);
        list = (d['items'] as List?) ?? (d['orders'] as List?) ?? const [];
      }
      outPage = (m['page'] ?? m['currentPage'] ?? 1) as int;
      outPer = (m['per'] ?? m['pageSize'] ?? (list.length)) as int;
      outTotal = (m['total'] ?? m['count'] ?? (list.length)) as int;
      outTotalPages = (m['totalPages'] ?? m['pages'] ?? 1) as int;
    }
    final items = list
        .whereType<Map>()
        .map((e) => e.cast<String, dynamic>())
        .map((e) => OrderRow(
              id: (e['id'] ?? e['_id'] ?? '').toString(),
              status: ((e['status'] ?? 'PENDING') as String).toUpperCase(),
              customerName: (e['customerName'] ?? e['name'] ?? '') as String,
              customerEmail: (e['customerEmail'] ?? e['email'] ?? '') as String,
        itemsCount: (e['itemsCount'] is int)
          ? (e['itemsCount'] as int)
          : (e['items'] is List ? (e['items'] as List).length : 0),
              subtotal: _toDouble(e['subtotal']),
              total: _toDouble(e['total']),
              createdAt: (e['createdAt'] ?? e['date'] ?? '') as String,
            ))
        .toList(growable: false);
    return Paginated(items: items, page: outPage, per: outPer, total: outTotal == 0 ? items.length : outTotal, totalPages: outTotalPages);
  }

  Future<OrderDetails> fetchOrder(String id) async {
    final res = await _dio.get('/admin/orders/$id');
    final d = res.data is Map ? (res.data as Map).cast<String, dynamic>() : <String, dynamic>{};
    final data = d.containsKey('data') && d['data'] is Map ? (d['data'] as Map).cast<String, dynamic>() : d;
    final items = (data['items'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => e.cast<String, dynamic>())
        .map((e) => OrderItem(
              productName: (e['productName'] ?? e['name'] ?? '') as String,
              productSlug: (e['productSlug'] ?? e['slug'] ?? e['productId'] ?? '') as String,
              qty: (e['qty'] ?? e['quantity'] ?? 1) as int,
              unitPrice: _toDouble(e['unitPrice'] ?? e['price']),
              total: _toDouble(e['total'] ?? ((e['qty'] ?? 1) as int) * _toDouble(e['unitPrice'] ?? e['price'])),
            ))
        .toList(growable: false);
    return OrderDetails(
      id: (data['id'] ?? '').toString(),
      status: ((data['status'] ?? 'PENDING') as String).toUpperCase(),
      customerName: (data['customerName'] ?? data['name'] ?? '') as String,
      customerEmail: (data['customerEmail'] ?? data['email'] ?? '') as String,
      customerPhone: (data['customerPhone'] ?? data['phone'] ?? '') as String,
      customerAddress: (data['customerAddress'] ?? data['address'] ?? '') as String,
      subtotal: _toDouble(data['subtotal']),
      total: _toDouble(data['total']),
      createdAt: (data['createdAt'] ?? data['date'] ?? '') as String,
      userEmail: (data['userEmail'] ?? data['user'] ?? '') as String,
      items: items,
    );
  }

  Future<OrderDetails> updateOrderStatus(String id, String status) async {
    final res = await _dio.put('/admin/orders/$id/status', data: {'status': status.toUpperCase()});
    final d = res.data is Map ? (res.data as Map).cast<String, dynamic>() : <String, dynamic>{};
    if (d.isEmpty) {
      // fallback to refetch
      return fetchOrder(id);
    }
    // try to parse same as fetchOrder
    final data = d.containsKey('data') && d['data'] is Map ? (d['data'] as Map).cast<String, dynamic>() : d;
    final items = (data['items'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => e.cast<String, dynamic>())
        .map((e) => OrderItem(
              productName: (e['productName'] ?? e['name'] ?? '') as String,
              productSlug: (e['productSlug'] ?? e['slug'] ?? e['productId'] ?? '') as String,
              qty: (e['qty'] ?? e['quantity'] ?? 1) as int,
              unitPrice: _toDouble(e['unitPrice'] ?? e['price']),
              total: _toDouble(e['total'] ?? ((e['qty'] ?? 1) as int) * _toDouble(e['unitPrice'] ?? e['price'])),
            ))
        .toList(growable: false);
    return OrderDetails(
      id: (data['id'] ?? id).toString(),
      status: ((data['status'] ?? status) as String).toUpperCase(),
      customerName: (data['customerName'] ?? data['name'] ?? '') as String,
      customerEmail: (data['customerEmail'] ?? data['email'] ?? '') as String,
      customerPhone: (data['customerPhone'] ?? data['phone'] ?? '') as String,
      customerAddress: (data['customerAddress'] ?? data['address'] ?? '') as String,
      subtotal: _toDouble(data['subtotal']),
      total: _toDouble(data['total']),
      createdAt: (data['createdAt'] ?? data['date'] ?? '') as String,
      userEmail: (data['userEmail'] ?? data['user'] ?? '') as String,
      items: items,
    );
  }

  // -------- Metrics --------
  Future<Map<String, dynamic>> metricsSummary({String? from, String? to, String? g}) async {
    final res = await _dio.get('/admin/metrics/export/summary', queryParameters: {
      'format': 'json',
      if (from != null) 'from': from,
      if (to != null) 'to': to,
      if (_mapGranularity(g) != null) 'g': _mapGranularity(g),
    });
    final d = res.data;
    if (d is Map && d.containsKey('summary')) return _asMap(d['summary']);
    return _asMap(d);
  }

  Future<List<Map<String, dynamic>>> metricsTimeseries({String? from, String? to, String? g}) async {
    // Prefer new endpoint
    try {
      final res = await _dio.get('/admin/metrics/timeseries', queryParameters: {
        if (from != null) 'from': from,
        if (to != null) 'to': to,
        if (_mapGranularity(g) != null) 'g': _mapGranularity(g),
      });
      final d = res.data;
      if (d is Map) {
        final m = d.cast<String, dynamic>();
        if (m.containsKey('series')) return _asListOfMap(m['series']);
      }
      return _asListOfMap(d);
    } catch (_) {
      final res = await _dio.get('/admin/metrics/export/timeseries', queryParameters: {
        'format': 'json',
        if (from != null) 'from': from,
        if (to != null) 'to': to,
        if (_mapGranularity(g) != null) 'g': _mapGranularity(g),
      });
      return _asListOfMap(res.data, tryKeys: const ['data', 'items', 'list', 'results', 'timeseries', 'series']);
    }
  }

  Future<List<Map<String, dynamic>>> metricsTopProducts({String? from, String? to, String? g, int limit = 10}) async {
    try {
      final res = await _dio.get('/admin/metrics/top-products', queryParameters: {
        if (from != null) 'from': from,
        if (to != null) 'to': to,
        if (_mapGranularity(g) != null) 'g': _mapGranularity(g),
        'limit': limit,
      });
      final d = res.data;
      if (d is Map) {
        final m = d.cast<String, dynamic>();
        return _asListOfMap(m['products'] ?? m['items'] ?? m['top']);
      }
      return _asListOfMap(d);
    } catch (_) {
      final res = await _dio.get('/admin/metrics/export/top-products', queryParameters: {
        'format': 'json',
        if (from != null) 'from': from,
        if (to != null) 'to': to,
        if (_mapGranularity(g) != null) 'g': _mapGranularity(g),
        'limit': limit,
      });
      return _asListOfMap(res.data, tryKeys: const ['data', 'items', 'list', 'results', 'top', 'products']);
    }
  }

  Future<List<Map<String, dynamic>>> metricsCategories({String? from, String? to, String? g}) async {
    try {
      final res = await _dio.get('/admin/metrics/categories', queryParameters: {
        if (from != null) 'from': from,
        if (to != null) 'to': to,
        if (_mapGranularity(g) != null) 'g': _mapGranularity(g),
      });
      final d = res.data;
      if (d is Map) {
        final m = d.cast<String, dynamic>();
        return _asListOfMap(m['categories'] ?? m['items']);
      }
      return _asListOfMap(d);
    } catch (_) {
      final res = await _dio.get('/admin/metrics/export/categories', queryParameters: {
        'format': 'json',
        if (from != null) 'from': from,
        if (to != null) 'to': to,
        if (_mapGranularity(g) != null) 'g': _mapGranularity(g),
      });
      return _asListOfMap(res.data, tryKeys: const ['data', 'items', 'list', 'results', 'categories']);
    }
  }

  Future<List<Map<String, dynamic>>> metricsOrdersStatus({String? from, String? to, String? g}) async {
    try {
      final res = await _dio.get('/admin/metrics/orders-status', queryParameters: {
        if (from != null) 'from': from,
        if (to != null) 'to': to,
        if (_mapGranularity(g) != null) 'g': _mapGranularity(g),
      });
      final d = res.data;
      if (d is Map) {
        final m = d.cast<String, dynamic>();
        return _asListOfMap(m['breakdown'] ?? m['series'] ?? m['items']);
      }
      return _asListOfMap(d);
    } catch (_) {
      final res = await _dio.get('/admin/metrics/export/orders-status', queryParameters: {
        'format': 'json',
        if (from != null) 'from': from,
        if (to != null) 'to': to,
        if (_mapGranularity(g) != null) 'g': _mapGranularity(g),
      });
      return _asListOfMap(res.data, tryKeys: const ['data', 'items', 'list', 'results', 'statuses', 'ordersStatus']);
    }
  }

  Future<List<Map<String, dynamic>>> metricsUsersSeries({String? from, String? to, String? g}) async {
    final res = await _dio.get('/admin/metrics/users', queryParameters: {
      if (from != null) 'from': from,
      if (to != null) 'to': to,
      if (_mapGranularity(g) != null) 'g': _mapGranularity(g),
    });
    final d = res.data;
    if (d is Map) {
      final m = d.cast<String, dynamic>();
      return _asListOfMap(m['series'] ?? m['items']);
    }
    return _asListOfMap(d);
  }

  Future<Map<String, dynamic>> metricsOrdersStatusTotals({String? from, String? to, String? g}) async {
    final res = await _dio.get('/admin/metrics/orders-status-totals', queryParameters: {
      if (from != null) 'from': from,
      if (to != null) 'to': to,
      if (_mapGranularity(g) != null) 'g': _mapGranularity(g),
    });
    final d = res.data;
    if (d is Map) {
      final m = d.cast<String, dynamic>();
      if (m['totals'] is Map) return (m['totals'] as Map).cast<String, dynamic>();
      return m;
    }
    return <String, dynamic>{};
  }

  Future<List<Map<String, dynamic>>> metricsRecentOrders({String? from, String? to, String? g, int limit = 8}) async {
    final res = await _dio.get('/admin/metrics/recent-orders', queryParameters: {
      if (from != null) 'from': from,
      if (to != null) 'to': to,
      if (_mapGranularity(g) != null) 'g': _mapGranularity(g),
      'limit': limit,
    });
    final d = res.data;
    if (d is Map) {
      final m = d.cast<String, dynamic>();
      return _asListOfMap(m['items'] ?? m['orders'] ?? m['data']);
    }
    return _asListOfMap(d);
  }

  Future<Map<String, dynamic>> metricsDashboard({String? from, String? to, String? g, int topLimit = 5, int recentLimit = 8}) async {
    final res = await _dio.get('/admin/metrics/dashboard', queryParameters: {
      if (from != null) 'from': from,
      if (to != null) 'to': to,
      if (_mapGranularity(g) != null) 'g': _mapGranularity(g),
      'topLimit': topLimit,
      'recentLimit': recentLimit,
    });
    final raw = res.data;
    final m = raw is Map ? raw.cast<String, dynamic>() : <String, dynamic>{};
    final data = m.containsKey('data') && m['data'] is Map ? (m['data'] as Map).cast<String, dynamic>() : m;
    final out = <String, dynamic>{};
    out['summary'] = _asMap(data['summary']);
    out['timeseries'] = _asListOfMap(data['timeseries'], tryKeys: const ['series']);
    out['users'] = _asListOfMap(data['users'], tryKeys: const ['series']);
    out['topProducts'] = _asListOfMap(data['topProducts'], tryKeys: const ['products', 'items']);
    out['categories'] = _asListOfMap(data['categories'], tryKeys: const ['categories', 'items']);
    if (data['ordersStatus'] is Map) {
      final os = (data['ordersStatus'] as Map).cast<String, dynamic>();
      out['ordersStatusBreakdown'] = _asListOfMap(os['breakdown'] ?? os['series']);
      out['ordersStatusTotals'] = _asMap(os['totals']);
    } else {
      out['ordersStatusBreakdown'] = _asListOfMap(data['ordersStatus'], tryKeys: const ['breakdown', 'series']);
      out['ordersStatusTotals'] = _asMap(data['ordersStatusTotals']);
    }
    out['recentOrders'] = _asListOfMap(data['recentOrders'], tryKeys: const ['items']);
    return out;
  }

  /// Helper para construir URL de export (CSV/JSON) respetando baseUrl
  String buildMetricsExportUrl(String kind, {String format = 'csv', String? from, String? to, String? g, int? limit}) {
    final base = ApiClient.I.dio.options.baseUrl; // .../api
    final origin = ApiClient.origin; // http://host:port
    final u = Uri.parse(base);
    final path = '${u.path}/admin/metrics/export/$kind';
    final qs = <String, String>{
      'format': format,
      if (from != null) 'from': from,
      if (to != null) 'to': to,
      if (_mapGranularity(g) != null) 'g': _mapGranularity(g)!,
      if (limit != null) 'limit': '$limit',
    };
    final url = Uri.parse(origin).replace(path: path, queryParameters: qs).toString();
    return url;
  }
}

class UserRow {
  final String id;
  final String email;
  final String name;
  final String role;
  final List<String> roles;
  final String? createdAt;
  UserRow({required this.id, required this.email, required this.name, required this.role, this.roles = const [], this.createdAt});
}

class RoleRow {
  final String? id;
  final String name; // machine name (e.g., "admin", "manager")
  final String? label; // display label (e.g., "ADMIN")
  final String? description;
  final List<String> permissions;
  final int usersCount;
  RoleRow({this.id, required this.name, this.label, this.description, required this.permissions, this.usersCount = 0});
}

class AuditRow {
  final String id;
  final String createdAt;
  final String userEmail;
  final String action;
  final String entity;
  final String entityId;
  final String? metadata; // raw JSON/text
  AuditRow({required this.id, required this.createdAt, required this.userEmail, required this.action, required this.entity, required this.entityId, this.metadata});
}

class AuditPage {
  final List<AuditRow> items;
  final String? nextCursor;
  const AuditPage({required this.items, this.nextCursor});
}

// -------- Orders models --------
class OrderRow {
  final String id;
  final String status; // PENDING|PAID|SHIPPED|COMPLETED|CANCELED
  final String customerName;
  final String customerEmail;
  final int itemsCount;
  final double subtotal;
  final double total;
  final String createdAt; // ISO string
  OrderRow({
    required this.id,
    required this.status,
    required this.customerName,
    required this.customerEmail,
    required this.itemsCount,
    required this.subtotal,
    required this.total,
    required this.createdAt,
  });
}

class OrderItem {
  final String productName;
  final String productSlug;
  final int qty;
  final double unitPrice;
  final double total;
  OrderItem({required this.productName, required this.productSlug, required this.qty, required this.unitPrice, required this.total});
}

class OrderDetails {
  final String id;
  final String status;
  final String customerName;
  final String customerEmail;
  final String customerPhone;
  final String customerAddress;
  final double subtotal;
  final double total;
  final String createdAt;
  final String userEmail;
  final List<OrderItem> items;
  OrderDetails({
    required this.id,
    required this.status,
    required this.customerName,
    required this.customerEmail,
    required this.customerPhone,
    required this.customerAddress,
    required this.subtotal,
    required this.total,
    required this.createdAt,
    required this.userEmail,
    required this.items,
  });
}

double _toDouble(dynamic v) {
  if (v is num) return v.toDouble();
  if (v is String) {
    final parsed = double.tryParse(v.trim());
    if (parsed != null) return parsed;
  }
  return 0;
}

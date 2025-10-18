import 'package:conejomalo_flutter/core/api_client.dart';
import 'models.dart';

class CatalogRepository {
  final _dio = ApiClient.I.dio;

  /// Devuelve todos los productos (endpoint actual no paginado).
  /// Si en el futuro soporta `?page=&per=` este método se puede adaptar.
  Future<List<Product>> fetchAllProducts() async {
    final res = await _dio.get('/products');
    final raw = res.data;
    // Manejo flexible: puede ser List directo o envoltorio { items: [] }
    final List data;
    if (raw is List) {
      data = raw;
    } else if (raw is Map && raw['items'] is List) {
      data = raw['items'] as List;
    } else {
      throw Exception('Formato inesperado en /products');
    }
    return data
        .map((e) => Product.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<Category>> fetchCategories() async {
    final res = await _dio.get('/categories');
    final list = (res.data['categories'] as List);
    return list
        .map((e) => Category.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Búsqueda paginada server-side.
  Future<PaginatedProducts> search({
    required String query,
    int page = 1,
    int per = 24,
    String? category,
    String? sort,
  }) async {
    final hasQuery = query.trim().length >= 2;
    final hasCategory = category != null && category.isNotEmpty;
    if (!hasQuery && !hasCategory) {
      return PaginatedProducts.empty();
    }
    final params = <String, dynamic>{
      'page': page,
      'per': per,
      if (hasQuery) 'q': query,
      if (hasCategory) 'cat': category,
      if (sort != null && sort.isNotEmpty) 'sort': sort,
    };
    // Endpoint unificado: /products con filtros devuelve objeto paginado,
    // pero en algunos entornos puede seguir devolviendo List directamente.
    final res = await _dio.get('/products', queryParameters: params);
    return PaginatedProducts.fromAny(res.data, fallbackPage: page, fallbackPer: per);
  }

  /// Listado paginado sin filtros (cat/q vacíos). Usa /products?page=&per=&sort
  Future<PaginatedProducts> list({
    int page = 1,
    int per = 24,
    String? sort,
  }) async {
    final params = <String, dynamic>{
      'page': page,
      'per': per,
      if (sort != null && sort.isNotEmpty) 'sort': sort,
    };
    final res = await _dio.get('/products', queryParameters: params);
    return PaginatedProducts.fromAny(res.data, fallbackPage: page, fallbackPer: per);
  }

  /// Obtiene un producto por id desde lista completa como fallback rápido.
  /// Si no existiera, podríamos crear un endpoint /products/:id y llamarlo aquí.
  Future<Product?> findProduct(String id) async {
    try {
      final all = await fetchAllProducts();
      for (final p in all) {
        if (p.id == id) return p;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Intenta obtener un producto por id de forma robusta:
  /// 1) GET /products/:id (si está soportado)
  /// 2) Si falla, pagina sobre /products?page=&per= para encontrarlo
  Future<Product?> getProductById(String id) async {
    // 1) Intento directo por ruta RESTful
    try {
      final encodedId = Uri.encodeComponent(id);
      final res = await _dio.get('/products/$encodedId');
      final data = res.data;
      if (data is Map<String, dynamic>) {
        // respuesta directa o envuelta en alguna clave conocida
        final obj = (data['product'] is Map)
            ? data['product'] as Map<String, dynamic>
            : data;
        return Product.fromJson(obj);
      }
    } catch (_) {
      // Ignorar, pasamos al plan B
    }

    // 2) Paginando sobre /products hasta encontrarlo
    try {
      int page = 1;
      const per = 60; // máx sugerido por la API para búsqueda
      while (true) {
        final res = await _dio.get('/products', queryParameters: {'page': page, 'per': per});
        if (res.data is Map<String, dynamic>) {
          final map = res.data as Map<String, dynamic>;
          final items = (map['items'] as List)
              .map((e) => Product.fromJson(e as Map<String, dynamic>))
              .toList();
          Product? hit;
          for (final p in items) {
            if (p.id == id) {
              hit = p;
              break;
            }
          }
          if (hit != null) return hit;
          final totalPages = (map['totalPages'] ?? page) as int;
          if (page >= totalPages) break;
          page++;
        } else if (res.data is List) {
          final items = (res.data as List)
              .map((e) => Product.fromJson(e as Map<String, dynamic>))
              .toList();
          for (final p in items) {
            if (p.id == id) return p;
          }
          break; // sin paginación, ya revisamos todos
        } else {
          break;
        }
      }
    } catch (_) {
      // swallow y devolvemos null
    }

    return null;
  }
}

class PaginatedProducts {
  final List<Product> items;
  final int page;
  final int per;
  final int total;
  final int totalPages;

  PaginatedProducts({
    required this.items,
    required this.page,
    required this.per,
    required this.total,
    required this.totalPages,
  });

  factory PaginatedProducts.fromJson(Map<String, dynamic> j) {
    final rawItems = j['items'];
    final list = (rawItems is List) ? rawItems : const [];
    return PaginatedProducts(
      items: list.map((e) => Product.fromJson(e as Map<String, dynamic>)).toList(),
      page: (j['page'] ?? 1) as int,
      per: (j['per'] ?? list.length) as int,
      total: (j['total'] ?? list.length) as int,
      totalPages: (j['totalPages'] ?? 1) as int,
    );
  }

  /// Parser tolerante para respuestas que pueden ser List o Map con `items`.
  factory PaginatedProducts.fromAny(dynamic raw, {int? fallbackPage, int? fallbackPer}) {
    if (raw is List) {
      final items = raw.map((e) => Product.fromJson(e as Map<String, dynamic>)).toList();
      final per = fallbackPer ?? items.length;
      return PaginatedProducts(
        items: items,
        page: fallbackPage ?? 1,
        per: per,
        total: items.length,
        totalPages: 1,
      );
    }
    if (raw is Map<String, dynamic>) {
      return PaginatedProducts.fromJson(raw);
    }
    // Desconocido: devolver vacío con defaults razonables
    return PaginatedProducts(
      items: const [],
      page: fallbackPage ?? 1,
      per: fallbackPer ?? 0,
      total: 0,
      totalPages: 1,
    );
  }

  factory PaginatedProducts.empty() => PaginatedProducts(
        items: const [],
        page: 1,
        per: 0,
        total: 0,
        totalPages: 0,
      );
}

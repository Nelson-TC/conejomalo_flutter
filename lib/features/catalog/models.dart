class Category {
  final String id;
  final String name;
  final bool active;
  final String? slug;
  final String? imageUrl;

  Category({required this.id, required this.name, required this.active, this.slug, this.imageUrl});

  factory Category.fromJson(Map<String, dynamic> j) => Category(
        id: j['id'].toString(),
        name: j['name'] as String,
        active: j['active'] == true,
        slug: j['slug'] as String?,
        imageUrl: j['imageUrl'] as String?,
      );
}

class Product {
  final String id;
  final String name;
  final String slug;
  final String? imageUrl;
  final String? description;
  final double price;
  final Category? category;

  Product({
    required this.id,
    required this.name,
    required this.slug,
    required this.price,
    this.imageUrl,
    this.description,
    this.category,
  });

  factory Product.fromJson(Map<String, dynamic> j) => Product(
        id: j['id'].toString(),
        name: j['name'] as String,
        slug: j['slug'] as String,
        price: _toDouble(j['price']),
        imageUrl: j['imageUrl'] as String?,
        description: j['description'] as String?,
        category: j['category'] != null ? Category.fromJson(j['category']) : null,
      );
}

class CartLine {
  final Product product;
  final int qty;

  CartLine({required this.product, required this.qty});

  double get lineTotal => product.price * qty;
}

double _toDouble(dynamic v) {
  if (v is num) return v.toDouble();
  if (v is String) {
    final parsed = double.tryParse(v.trim());
    if (parsed != null) return parsed;
  }
  return 0; // fallback seguro; podrías lanzar excepción si prefieres
}

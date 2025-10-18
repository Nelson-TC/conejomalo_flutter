import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'repository.dart';
import '../catalog/models.dart';

final cartRepositoryProvider = Provider((ref) => CartRepository());

final cartProvider = StateNotifierProvider<CartNotifier, CartState>((ref) {
  return CartNotifier(ref.read(cartRepositoryProvider));
});

final cartCountProvider = Provider<int>((ref) {
  final state = ref.watch(cartProvider);
  return state.lines.fold(0, (acc, l) => acc + l.qty);
});

final cartSubtotalProvider = Provider<double>((ref) {
  final state = ref.watch(cartProvider);
  return state.subtotal;
});

class CartNotifier extends StateNotifier<CartState> {
  CartNotifier(this._repo) : super(CartState.initial());
  final CartRepository _repo;

  Future<void> load() async {
    if (state.loading) return;
    state = state.copyWith(loading: true, error: null);
    try {
      final data = await _repo.getCart();
      final enriched = (data['enriched'] as List?) ?? const [];
      final lines = <CartLine>[];
      for (final raw in enriched) {
        try {
          final m = raw as Map<String, dynamic>;
          final id = (m['productId'] ?? '').toString();
          final name = (m['name'] ?? '').toString();
          final price = double.tryParse((m['price'] ?? '0').toString()) ?? 0;
          final qty = int.tryParse((m['qty'] ?? '0').toString()) ?? 0;
          String? imageUrl;
          if (m['imageUrl'] != null) {
            imageUrl = m['imageUrl'].toString();
          } else if (m['image'] != null) {
            imageUrl = m['image'].toString();
          } else if (m['image_url'] != null) {
            imageUrl = m['image_url'].toString();
          }
          if (id.isEmpty || qty <= 0) continue;
          lines.add(CartLine(product: Product(id: id, name: name, slug: '', price: price, imageUrl: imageUrl), qty: qty));
        } catch (_) {
          // ignore malformed line
        }
      }
      final subtotal = double.tryParse((data['subtotal'] ?? '0').toString()) ??
          lines.fold<double>(0, (acc, l) => acc + l.lineTotal);
      state = state.copyWith(lines: lines, subtotal: subtotal, loading: false);
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
    }
  }

  Future<void> add(String productId, {int qty = 1}) async {
    // optimista: sumar cantidad si existe
    final existing = [...state.lines];
    var updated = false;
    for (var i = 0; i < existing.length; i++) {
      if (existing[i].product.id == productId) {
        existing[i] = CartLine(product: existing[i].product, qty: existing[i].qty + qty);
        updated = true;
        break;
      }
    }
    if (!updated) {
      existing.add(CartLine(product: Product(id: productId, name: '', slug: '', price: 0), qty: qty));
    }
    state = state.copyWith(lines: existing);
    try {
      await _repo.add(productId, qty);
      await load();
    } catch (e) {
      await load(); // revert with server truth
    }
  }

  Future<void> updateQty(String productId, int qty) async {
    state = state.copyWith(lines: [
      for (final l in state.lines)
        if (l.product.id == productId) CartLine(product: l.product, qty: qty) else l,
    ]);
    try {
      await _repo.update(productId, qty);
      await load();
    } catch (_) {
      await load();
    }
  }

  Future<void> remove(String productId) async {
    state = state.copyWith(lines: state.lines.where((l) => l.product.id != productId).toList());
    try {
      await _repo.remove(productId);
      await load();
    } catch (_) {
      await load();
    }
  }

  void clear() {
    state = CartState.initial();
  }
}

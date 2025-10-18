import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'repository.dart';
import 'models.dart';
import '../../widgets/app_scaffold.dart';
import 'package:go_router/go_router.dart';
import '../cart/providers.dart' as cart;
import '../../core/api_client.dart';
import '../../core/widgets/shimmer.dart';
import 'package:intl/intl.dart';

final productDetailProvider = FutureProvider.family<Product?, String>((ref, id) async {
  // Usa el endpoint robusto por id; si no está, cae a búsqueda paginada interna
  return CatalogRepository().getProductById(id);
});

class ProductDetailScreen extends ConsumerWidget {
  const ProductDetailScreen({super.key, required this.productSlugOrId});
  final String productSlugOrId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
  final async = ref.watch(productDetailProvider(productSlugOrId));
    final f = NumberFormat.currency(locale: 'es_GT', symbol: 'Q ');

    return AppScaffold(
      title: 'Producto',
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, st) => Center(child: Text('Error: $e')),
        data: (p) {
          if (p == null) return const Center(child: Text('Producto no encontrado'));
          return LayoutBuilder(
            builder: (context, c) {
              final isWide = c.maxWidth > 900;
              // breadcrumbs
              final crumbs = Row(
                children: [
                  TextButton(onPressed: () => context.go('/'), child: const Text('Inicio')),
                  const Text('/'),
                  TextButton(onPressed: () => context.go('/products'), child: const Text('Productos')),
                  if (p.category != null) ...[
                    const Text('/'),
                    TextButton(
                      onPressed: () => context.go('/products?cat=${p.category!.slug ?? p.category!.id}') ,
                      child: Text(p.category!.name),
                    ),
                  ],
                ],
              );
              final image = ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: AspectRatio(
                  aspectRatio: 1,
                  child: p.imageUrl != null
                      ? Image.network(_abs(p.imageUrl!), fit: BoxFit.cover, errorBuilder: (_, __, ___) => const _PH())
                      : const _PH(),
                ),
              );
              final cartState = ref.watch(cart.cartProvider);
              final inCart = cartState.lines.firstWhere(
                (l) => l.product.id == p.id,
                orElse: () => CartLine(product: p, qty: 0),
              );
              final qty = inCart.qty;
              final info = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  crumbs,
                  Text(p.name, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  if (p.description != null) Text(p.description!),
                  const SizedBox(height: 14),
                  Text(f.format(p.price), style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      if (qty > 0) ...[
                        _QtyButton(
                          onMinus: () {
                            final newQty = qty - 1;
                            if (newQty <= 0) {
                              ref.read(cart.cartProvider.notifier).remove(p.id);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Producto eliminado')),
                              );
                            } else {
                              ref.read(cart.cartProvider.notifier).updateQty(p.id, newQty);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Cantidad: $newQty')),
                              );
                            }
                          },
                          onPlus: () {
                            final newQty = qty + 1;
                            ref.read(cart.cartProvider.notifier).updateQty(p.id, newQty);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Cantidad: $newQty')),
                            );
                          },
                          qty: qty,
                        ),
                      ] else ...[
                        ElevatedButton(
                          onPressed: () {
                            ref.read(cart.cartProvider.notifier).add(p.id);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: const Text('Añadido al carrito'),
                                action: SnackBarAction(
                                  label: 'Ver',
                                  onPressed: () => context.go('/cart'),
                                ),
                              ),
                            );
                          },
                          child: const Text('Añadir al carrito'),
                        ),
                      ],
                    ],
                  ),
                ],
              );

              if (isWide) {
                return Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: image),
                      const SizedBox(width: 24),
                      Expanded(child: info),
                    ],
                  ),
                );
              }
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [image, const SizedBox(height: 16), info],
              );
            },
          );
        },
      ),
    );
  }
}

class _PH extends StatelessWidget {
  const _PH();
  @override
  Widget build(BuildContext context) => const SkeletonBox();
}

String _abs(String url) {
  final u = Uri.parse(url);
  if (u.hasScheme) return url;
  return '${ApiClient.origin}$url';
}

class _QtyButton extends StatelessWidget {
  const _QtyButton({required this.onMinus, required this.onPlus, required this.qty});
  final VoidCallback onMinus;
  final VoidCallback onPlus;
  final int qty;
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.black26),
        borderRadius: BorderRadius.circular(8),
      ),
      height: 40,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(icon: const Icon(Icons.remove), onPressed: onMinus, visualDensity: VisualDensity.compact),
          Text('$qty', style: const TextStyle(fontWeight: FontWeight.w600)),
          IconButton(icon: const Icon(Icons.add), onPressed: onPlus, visualDensity: VisualDensity.compact),
        ],
      ),
    );
  }
}

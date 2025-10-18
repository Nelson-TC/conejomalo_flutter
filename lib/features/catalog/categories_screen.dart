import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../widgets/app_scaffold.dart';
import 'models.dart';
import 'repository.dart';
import '../../core/widgets/shimmer.dart';
import '../../core/api_client.dart';
import 'package:go_router/go_router.dart';

final categoriesFutureProvider = FutureProvider<List<Category>>((ref) async {
  return CatalogRepository().fetchCategories();
});

class CategoriesScreen extends ConsumerStatefulWidget {
  const CategoriesScreen({super.key});

  @override
  ConsumerState<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends ConsumerState<CategoriesScreen> {
  String _q = '';
  @override
  Widget build(BuildContext context) {
    final async = ref.watch(categoriesFutureProvider);
    return AppScaffold(
      title: 'Categorías',
      body: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Explora las agrupaciones del catálogo.', style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 10),
            TextField(
              decoration: const InputDecoration(
                hintText: 'Buscar categoría...',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (v) => setState(() => _q = v.trim().toLowerCase()),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: async.when(
                loading: () => GridView.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, childAspectRatio: .82, crossAxisSpacing: 8, mainAxisSpacing: 8),
                  itemCount: 6,
                  itemBuilder: (_, __) => const _CategoryCardSkeleton(),
                ),
                error: (e, st) => Center(child: Text('Error: $e')),
                data: (list) {
                  final filtered = list.where((c) => _q.isEmpty || c.name.toLowerCase().contains(_q)).toList();
                  return GridView.builder(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, childAspectRatio: .82, crossAxisSpacing: 8, mainAxisSpacing: 8),
                    itemCount: filtered.length,
                    itemBuilder: (_, i) => _CategoryCard(cat: filtered[i]),
                  );
                },
              ),
            )
          ],
        ),
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({required this.cat});
  final Category cat;
  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
  onTap: () => context.go('/products?cat=${cat.slug ?? cat.id}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                child: Container(
                  color: Colors.black.withOpacity(.04),
                  child: cat.imageUrl != null
                      ? Image.network(_absolute(cat.imageUrl!), fit: BoxFit.cover, errorBuilder: (_, __, ___) => const _ImgPH())
                      : const _ImgPH(),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(cat.name, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  Row(children: const [Icon(Icons.visibility, size: 16, color: Colors.orangeAccent), SizedBox(width: 6), Text('Ver productos')]),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }
}

class _CategoryCardSkeleton extends StatelessWidget {
  const _CategoryCardSkeleton();
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: const [
          Expanded(child: SkeletonBox()),
          SizedBox(height: 10),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 12),
            child: SkeletonBox(height: 14, width: 120, borderRadius: 6),
          ),
          SizedBox(height: 12),
        ],
      ),
    );
  }
}

class _ImgPH extends StatelessWidget {
  const _ImgPH();
  @override
  Widget build(BuildContext context) => Container(color: Colors.black.withOpacity(.04));
}

String _absolute(String url) {
  final uri = Uri.parse(url);
  if (uri.hasScheme) return url;
  return '${ApiClient.origin}$url';
}

import 'package:flutter/material.dart';
import 'models.dart';
import '../../core/theme.dart';
import 'package:intl/intl.dart';
import '../../core/api_client.dart';
import '../../core/widgets/shimmer.dart';

class ProductCard extends StatelessWidget {
  const ProductCard({super.key, required this.product, this.onAdd, this.onTap});
  final Product product;
  final VoidCallback? onAdd;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final f = NumberFormat.currency(locale: 'es_GT', symbol: 'Q ');
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Flexible(
                child: AspectRatio(
                  aspectRatio: 1,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      color: AppColors.surfaceAlt,
                      child: product.imageUrl != null
                          ? Image.network(
                              _absolute(product.imageUrl!),
                              fit: BoxFit.cover,
                              errorBuilder: (c, e, st) => _ImagePlaceholder(text: 'Sin imagen'),
                              loadingBuilder: (c, child, progress) => progress == null ? child : const SkeletonBox(),
                            )
                          : const _ImagePlaceholder(text: 'SIN IMAGEN'),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                product.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  Text(
                    f.format(product.price),
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(color: AppColors.brand, fontWeight: FontWeight.w700),
                  ),
                  if (onAdd != null)
                    ElevatedButton.icon(
                      onPressed: onAdd,
                      icon: const Icon(Icons.add_shopping_cart, size: 18),
                      label: const Text('Añadir'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.carrot,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(0, 36),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      ),
                    ),
                ],
              )
            ],
          ),
        ),
      ),
    );
  }
}

String _absolute(String url) {
  final uri = Uri.parse(url);
  if (uri.hasScheme) return url; // ya es absoluta
  return '${ApiClient.origin}$url';
}

class _ImagePlaceholder extends StatelessWidget {
  const _ImagePlaceholder({this.text});
  final String? text;
  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.surfaceAlt,
      alignment: Alignment.center,
      child: Text(text ?? '—', style: const TextStyle(color: Colors.black38)),
    );
  }
}

class CategoryChip extends StatelessWidget {
  const CategoryChip({super.key, required this.label, this.selected = false, this.onTap});
  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap?.call(),
    );
  }
}

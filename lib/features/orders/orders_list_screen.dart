import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../widgets/app_scaffold.dart';
import 'order_confirmation_screen.dart';

final ordersListProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final repo = ref.read(orderRepoProvider);
  return repo.listMine(page: 1, per: 20);
});

class OrdersListScreen extends ConsumerWidget {
  const OrdersListScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(ordersListProvider);
    final currency = NumberFormat.currency(locale: 'es_GT', symbol: 'Q ');
    double _toNum(dynamic v, [double fallback = 0.0]) {
      if (v is num) return v.toDouble();
      if (v is String) {
        final s = v.replaceAll(',', '.');
        return double.tryParse(s) ?? fallback;
      }
      return fallback;
    }
    return AppScaffold(
      title: 'Mis pedidos',
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, st) => Center(child: Text('Error: $e')),
        data: (orders) {
          if (orders.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Aún no tienes pedidos'),
                  const SizedBox(height: 8),
                  ElevatedButton(onPressed: () => context.go('/products'), child: const Text('Ir a la tienda')),
                ],
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: orders.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final o = orders[i];
              final id = (o['id'] ?? o['code'] ?? '').toString();
              final status = (o['status'] ?? '').toString();
              final createdAtRaw = (o['createdAt'] ?? o['date'] ?? '').toString();
              DateTime? createdAt;
              try { createdAt = DateTime.parse(createdAtRaw).toLocal(); } catch (_) {}
        final totalVal = _toNum(o['total'], 0.0);
              final total = totalVal > 0 ? currency.format(totalVal) : '';
              final itemsCount = (o['itemsCount'] ?? o['items_count'] ?? (o['items'] is List ? (o['items'] as List).length : null))?.toString() ?? '';
              final cleanId = id.startsWith('#') ? id.substring(1) : id;
              return ListTile(
                title: Text('Pedido ${cleanId.isNotEmpty ? '#$cleanId' : ''}', maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _StatusChip(status: status),
                        if (itemsCount.isNotEmpty) Text('$itemsCount ítems', style: const TextStyle(color: Colors.black54)),
                        if (createdAt != null)
                          Text(DateFormat('yyyy-MM-dd HH:mm').format(createdAt), style: const TextStyle(color: Colors.black54)),
                      ],
                    ),
                  ],
                ),
                trailing: ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 120),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (total.isNotEmpty) Text(total, style: const TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 6),
                      OutlinedButton(
                        onPressed: () => context.go('/order/$cleanId', extra: o),
                        child: const Text('Ver detalle'),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});
  final String status;
  @override
  Widget build(BuildContext context) {
    final s = status.toUpperCase();
    Color bg;
    Color fg;
    switch (s) {
      case 'PENDING':
        bg = Colors.orange.shade50; fg = Colors.orange.shade800; break;
      case 'PAID':
        bg = Colors.blue.shade50; fg = Colors.blue.shade800; break;
      case 'SHIPPED':
        bg = Colors.purple.shade50; fg = Colors.purple.shade800; break;
      case 'COMPLETED':
        bg = Colors.green.shade50; fg = Colors.green.shade800; break;
      case 'CANCELED':
        bg = Colors.red.shade50; fg = Colors.red.shade800; break;
      default:
        bg = Colors.grey.shade200; fg = Colors.grey.shade800;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Text(s, style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w600)),
    );
  }
}

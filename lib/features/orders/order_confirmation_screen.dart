import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';
import '../../widgets/app_scaffold.dart';
import 'repository.dart';

final orderRepoProvider = Provider((ref) => OrdersRepository());
final orderFutureProvider = FutureProvider.family<Map<String, dynamic>, String>((ref, id) async {
  return ref.read(orderRepoProvider).getOrder(id);
});

class OrderConfirmationScreen extends ConsumerWidget {
  const OrderConfirmationScreen({super.key, required this.orderId});
  final String orderId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final extra = GoRouterState.of(context).extra;
    AsyncValue<Map<String, dynamic>> async;
    if (extra is Map<String, dynamic>) {
      final hasItems = extra['items'] is List && (extra['items'] as List).isNotEmpty;
      // Si viene desde el listado (sin items), cargar detalle desde API
      async = hasItems ? AsyncValue.data(extra) : ref.watch(orderFutureProvider(orderId));
    } else {
      async = ref.watch(orderFutureProvider(orderId));
    }
    final f = NumberFormat.currency(locale: 'es_GT', symbol: 'Q ');
    return AppScaffold(
      title: 'Pedido #$orderId',
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, st) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48, color: Colors.black54),
              const SizedBox(height: 10),
              const Text('No pudimos encontrar tu pedido.', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Text('$e', textAlign: TextAlign.center, style: const TextStyle(color: Colors.black54)),
              const SizedBox(height: 12),
              Wrap(spacing: 8, children: [
                OutlinedButton(onPressed: () => context.go('/account'), child: const Text('Ir a Mi cuenta')),
                ElevatedButton(onPressed: () => context.go('/'), child: const Text('Ir al inicio')),
              ])
            ],
          ),
        ),
        data: (data) {
          final itemsList = (data['items'] ?? data['orderItems'] ?? data['lines'] ?? const []) as List? ?? const [];
          final items = itemsList.map<Map<String, dynamic>>((e) {
            if (e is Map) return e.cast<String, dynamic>();
            return <String, dynamic>{};
          }).toList();
          final createdAtRaw = (data['createdAt'] ?? '').toString();
          DateTime? createdAt;
          try { createdAt = DateTime.parse(createdAtRaw).toLocal(); } catch (_) {}
          final status = (data['status'] ?? '').toString();
          final customer = (data['customerName'] ?? data['customer'] ?? data['client'] ?? '').toString();
          final email = (data['customerEmail'] ?? data['email'] ?? '').toString();
          final phone = (data['customerPhone'] ?? data['phone'] ?? '').toString();
          final address = (data['customerAddress'] ?? data['address'] ?? data['shippingAddress'] ?? '').toString();
          double _toNum(dynamic v, [double fallback = 0.0]) {
            if (v is num) return v.toDouble();
            if (v is String) {
              final s = v.replaceAll('.', '.').replaceAll(',', '.');
              return double.tryParse(s) ?? fallback;
            }
            return fallback;
          }
          final subtotal = _toNum(data['subtotal'], 0.0);
          final total = _toNum(data['total'], subtotal);

          return LayoutBuilder(builder: (context, c) {
            final isWide = c.maxWidth >= 900;
            final header = Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Pedido #$orderId', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          _StatusChip(status: status),
                          if (createdAt != null) Text('Creado: ' + DateFormat('yyyy-MM-dd HH:mm').format(createdAt), style: const TextStyle(color: Colors.black54)),
                        ],
                      ),
                    ],
                  ),
                  ElevatedButton.icon(
                    onPressed: () => context.go('/account/orders'),
                    icon: const Icon(Icons.list_alt),
                    label: const Text('Volver a mis pedidos'),
                  ),
                ],
              ),
            );

            final itemsCard = Card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(12, 12, 12, 8),
                    child: Text('Items', style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                  const Divider(height: 1),
                  if (items.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(12.0),
                      child: Text('No hay items en este pedido.', style: TextStyle(color: Colors.black54)),
                    ),
                  for (final it in items)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text((it['name'] ?? '').toString(), maxLines: 2, overflow: TextOverflow.ellipsis),
                                const SizedBox(height: 4),
                                Text(
                                  '${(it['qty'] ?? it['quantity'] ?? 1)} × ' + f.format(
                                    _toNum(it['unitPrice'], _toNum(it['price'], 0.0)),
                                  ),
                                  style: const TextStyle(color: Colors.black54, fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            f.format(_toNum(it['total'], _toNum(it['unitPrice'], _toNum(it['price'], 0.0)))),
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            );

            final resumenCard = Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text('Resumen', style: TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    _rowKV('Cliente', customer.isNotEmpty ? customer : '—', rightBold: true),
                    _rowKV('Email', email.isNotEmpty ? email : '—'),
                    _rowKV('Teléfono', phone.isNotEmpty ? phone : '—'),
                    _rowKV('Dirección', address.isNotEmpty ? address : '—', multiline: true),
                    const Divider(),
                    _rowKV('Subtotal', f.format(subtotal)),
                    const SizedBox(height: 6),
                    _rowKV('Total', f.format(total), rightBold: true),
                  ],
                ),
              ),
            );

            if (isWide) {
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  header,
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: itemsCard),
                      const SizedBox(width: 16),
                      SizedBox(width: 340, child: resumenCard),
                    ],
                  ),
                ],
              );
            }

            // Mobile: apilar
            return ListView(
              padding: const EdgeInsets.all(12),
              children: [
                header,
                itemsCard,
                const SizedBox(height: 12),
                resumenCard,
              ],
            );
          });
        },
      ),
    );
  }
}

Widget _rowKV(String left, String right, {bool rightBold = false, bool multiline = false}) {
  final rightW = multiline
      ? Text(right, textAlign: TextAlign.right)
      : Text(right, style: TextStyle(fontWeight: rightBold ? FontWeight.w700 : FontWeight.w400));
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      crossAxisAlignment: multiline ? CrossAxisAlignment.start : CrossAxisAlignment.center,
      children: [
        Text(left),
        const Spacer(),
        SizedBox(width: 220, child: rightW),
      ],
    ),
  );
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

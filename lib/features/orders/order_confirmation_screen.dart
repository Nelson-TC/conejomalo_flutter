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
    final async = ref.watch(orderFutureProvider(orderId));
    final f = NumberFormat.currency(locale: 'es_GT', symbol: 'Q ');
    return AppScaffold(
      title: 'Pedido #$orderId',
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, st) => Center(child: Text('Error: $e')),
        data: (data) {
          final items = (data['items'] as List? ?? const []);
          final createdAt = (data['createdAt'] ?? '') as String;
          final customer = (data['customer'] ?? '') as String;
          final email = (data['email'] ?? '') as String;
          final phone = (data['phone'] ?? '') as String;
          final address = (data['address'] ?? '') as String;
          final subtotal = double.tryParse((data['subtotal'] ?? '0').toString()) ?? 0.0;
          final total = double.tryParse((data['total'] ?? subtotal).toString()) ?? subtotal;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Pedido #$orderId', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 6),
                      Text('Creado: $createdAt', style: const TextStyle(color: Colors.black54)),
                    ],
                  ),
                  ElevatedButton.icon(
                    onPressed: () => context.go('/'),
                    icon: const Icon(Icons.list_alt),
                    label: const Text('Volver a mis pedidos'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Items
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Items', style: TextStyle(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 8),
                        Card(
                          child: Column(
                            children: [
                              for (final it in items)
                                Padding(
                                  padding: const EdgeInsets.all(12.0),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text((it['name'] ?? '') as String),
                                            Text('1 × ${f.format(double.tryParse((it['unitPrice'] ?? it['price'] ?? '0').toString()) ?? 0)}',
                                                style: const TextStyle(color: Colors.black54, fontSize: 12)),
                                          ],
                                        ),
                                      ),
                                      Text(f.format(double.tryParse((it['unitPrice'] ?? it['price'] ?? '0').toString()) ?? 0)),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  // Resumen
                  SizedBox(
                    width: 380,
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text('Resumen', style: TextStyle(fontWeight: FontWeight.w700)),
                            const SizedBox(height: 8),
                            _rowKV('Cliente', customer, rightBold: true),
                            _rowKV('Email', email),
                            _rowKV('Teléfono', phone),
                            _rowKV('Dirección', address, multiline: true),
                            const Divider(),
                            _rowKV('Subtotal', f.format(subtotal)),
                            const SizedBox(height: 6),
                            _rowKV('Total', f.format(total), rightBold: true),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              )
            ],
          );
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

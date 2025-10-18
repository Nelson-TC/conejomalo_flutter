import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'admin_scaffold.dart';
import 'providers.dart';
import 'repository.dart';
import 'package:go_router/go_router.dart';

class AdminOrdersScreen extends ConsumerStatefulWidget {
  const AdminOrdersScreen({super.key});
  @override
  ConsumerState<AdminOrdersScreen> createState() => _AdminOrdersScreenState();
}

class _AdminOrdersScreenState extends ConsumerState<AdminOrdersScreen> {
  final _q = TextEditingController();
  String _status = 'PENDING';

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(adminOrdersProvider.notifier).load());
  }

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(adminOrdersProvider);
    final df = NumberFormat.currency(symbol: 'Q ');

    return AdminScaffold(
      title: 'Pedidos',
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _q,
                      decoration: const InputDecoration(hintText: 'Buscar id, cliente o email...'),
                      onChanged: (v) => ref.read(adminOrdersProvider.notifier).setQuery(v),
                    ),
                  ),
                  const SizedBox(width: 10),
                  DropdownButton<String>(
                    value: state.status,
                    items: const [
                      DropdownMenuItem(value: 'PENDING', child: Text('Pendiente')),
                      DropdownMenuItem(value: 'PAID', child: Text('Pagado')),
                      DropdownMenuItem(value: 'SHIPPED', child: Text('Enviado')),
                      DropdownMenuItem(value: 'COMPLETED', child: Text('Completado')),
                      DropdownMenuItem(value: 'CANCELED', child: Text('Cancelado')),
                    ],
                    onChanged: (v) {
                      if (v != null) {
                        ref.read(adminOrdersProvider.notifier).setStatus(v);
                        setState(() => _status = v);
                      }
                    },
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton.icon(
                    onPressed: () => ref.read(adminOrdersProvider.notifier).load(page: 1),
                    icon: const Icon(Icons.search),
                    label: const Text('Aplicar'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          if (state.loading) const LinearProgressIndicator(minHeight: 2),
          const SizedBox(height: 8),
          Text('Mostrando página ${state.page} de ${state.totalPages} — estado: ${_status[0]}${_status.substring(1).toLowerCase()}.', style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 12),
          ...state.items.map((o) => Card(
                child: ListTile(
                  leading: _StatusChip(status: o.status),
                  title: Text(o.customerName.isNotEmpty ? o.customerName : o.id, maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text('${o.customerEmail}\nItems: ${o.itemsCount} · Subtotal: ${df.format(o.subtotal)} · Total: ${df.format(o.total)}'),
                  isThreeLine: true,
                  trailing: ElevatedButton(
                    onPressed: () => context.go('/admin/orders/${o.id}'),
                    child: const Text('Ver'),
                  ),
                ),
              )),
        ],
      ),
    );
  }
}

class AdminOrderDetailScreen extends ConsumerStatefulWidget {
  const AdminOrderDetailScreen({super.key, required this.orderId});
  final String orderId;
  @override
  ConsumerState<AdminOrderDetailScreen> createState() => _AdminOrderDetailScreenState();
}

class _AdminOrderDetailScreenState extends ConsumerState<AdminOrderDetailScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(adminOrderDetailsProvider.notifier).fetch(widget.orderId));
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(adminOrderDetailsProvider);
    final theme = Theme.of(context);
    final df = NumberFormat.currency(symbol: 'Q ');

    return AdminScaffold(
      title: 'Pedido #${widget.orderId.substring(0, widget.orderId.length.clamp(0, 8))}',
      body: s.loading && s.order == null
          ? const Center(child: CircularProgressIndicator())
          : s.order == null
              ? Center(child: Text('No se encontró el pedido', style: theme.textTheme.bodyLarge))
              : ListView(
                  padding: const EdgeInsets.all(12),
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => context.go('/admin/orders'),
                      icon: const Icon(Icons.arrow_back),
                      label: const Text('Volver'),
                    ),
                    const SizedBox(height: 12),
                    _SummaryCard(order: s.order!, df: df),
                    const SizedBox(height: 12),
                    _StatusCard(
                      order: s.order!,
                      onChange: (st) async {
                        final ok = await ref.read(adminOrderDetailsProvider.notifier).updateStatus(s.order!.id, st);
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(ok ? 'Estado actualizado' : 'No se pudo actualizar el estado')),
                        );
                      },
                    ),
                  ],
                ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.order, required this.df});
  final OrderDetails order;
  final NumberFormat df;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('RESUMEN', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            _kv('ID', order.id),
            _kv('Estado', order.status),
            _kv('Cliente', order.customerName),
            _kv('Email', order.customerEmail),
            _kv('Teléfono', order.customerPhone),
            _kv('Dirección', order.customerAddress),
            _kv('Subtotal', df.format(order.subtotal)),
            _kv('Total', df.format(order.total), emphasize: true),
            _kv('Fecha', order.createdAt),
            _kv('Usuario', order.userEmail),
            const SizedBox(height: 12),
            ...order.items.map((it) => Card(
                  child: ListTile(
                    title: Text(it.productName),
                    subtitle: Text('Unit: ${df.format(it.unitPrice)}        Total: ${df.format(it.total)}'),
                    trailing: Text('x${it.qty}'),
                  ),
                )),
          ],
        ),
      ),
    );
  }

  Widget _kv(String k, String v, {bool emphasize = false}) {
    final style = emphasize ? const TextStyle(fontWeight: FontWeight.bold, color: Colors.orange) : null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          SizedBox(width: 100, child: Text(k, style: const TextStyle(fontWeight: FontWeight.w600))),
          Expanded(child: Text(v, style: style)),
        ],
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.order, required this.onChange});
  final OrderDetails order;
  final ValueChanged<String> onChange;
  @override
  Widget build(BuildContext context) {
    final options = const ['PENDING', 'PAID', 'SHIPPED', 'COMPLETED', 'CANCELED'];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('ESTADO', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Wrap(
              runSpacing: 8,
              children: options
                  .map((s) => SizedBox(
                        width: 160,
                        child: ElevatedButton(
                          onPressed: () => onChange(s),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _StatusChip(status: s),
                            ],
                          ),
                        ),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 8),
            const Text('Los cambios se registran en el log de auditoría.', style: TextStyle(color: Colors.black54)),
          ],
        ),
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
    final color = _statusColor(s);
    final label = _statusLabel(s);
    return Chip(
      label: Text(label, style: const TextStyle(color: Colors.white)),
      backgroundColor: color,
      visualDensity: VisualDensity.compact,
    );
  }

  Color _statusColor(String s) {
    switch (s) {
      case 'PENDING':
        return Colors.amber.shade700;
      case 'PAID':
        return Colors.blue.shade600;
      case 'SHIPPED':
        return Colors.deepPurple.shade500;
      case 'COMPLETED':
        return Colors.green.shade600;
      case 'CANCELED':
        return Colors.red.shade600;
      default:
        return Colors.grey.shade600;
    }
  }

  String _statusLabel(String s) {
    switch (s) {
      case 'PENDING':
        return 'PENDING';
      case 'PAID':
        return 'PAID';
      case 'SHIPPED':
        return 'SHIPPED';
      case 'COMPLETED':
        return 'COMPLETED';
      case 'CANCELED':
        return 'CANCELED';
      default:
        return s;
    }
  }
}

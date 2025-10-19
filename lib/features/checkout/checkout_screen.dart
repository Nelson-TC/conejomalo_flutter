import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';
import '../../widgets/app_scaffold.dart';
import '../cart/providers.dart' as cart;
import '../orders/repository.dart';

final ordersRepositoryProvider = Provider((ref) => OrdersRepository());

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});
  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  bool _submitting = false;
  Map<String, dynamic>? _orderResponse;

  String _extractOrderId(Map<String, dynamic> res) {
    String pick(Map<String, dynamic> m) {
      final keys = ['id', 'orderId', 'code', 'orderCode', 'uuid'];
      for (final k in keys) {
        final v = m[k];
        if (v != null && v.toString().trim().isNotEmpty) return v.toString();
      }
      return '';
    }
    // direct
    var id = pick(res);
    if (id.isNotEmpty) return id;
    // nested 'order'
    final ord = res['order'];
    if (ord is Map<String, dynamic>) {
      id = pick(ord);
      if (id.isNotEmpty) return id;
    }
    // nested 'data'
    final data = res['data'];
    if (data is Map<String, dynamic>) {
      id = pick(data);
      if (id.isNotEmpty) return id;
      final dataOrder = data['order'];
      if (dataOrder is Map<String, dynamic>) {
        id = pick(dataOrder);
        if (id.isNotEmpty) return id;
      }
    }
    return '';
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);
    try {
      final repo = ref.read(ordersRepositoryProvider);
      final res = await repo.createOrder(
        customer: _name.text.trim(),
        email: _email.text.trim(),
        phone: _phone.text.trim(),
        address: _address.text.trim(),
      );
      setState(() => _orderResponse = res);
  final idRaw = _extractOrderId(res);
  final id = idRaw.startsWith('#') ? idRaw.substring(1) : idRaw;
      // Clear cart locally; server is expected to clear cookie/cart on order creation.
      ref.read(cart.cartProvider.notifier).clear();
      if (!mounted) return;
      if (id.isNotEmpty) {
        context.go('/order/$id', extra: res);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Orden creada, abre tus pedidos desde Mi cuenta.')));
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final f = NumberFormat.currency(locale: 'es_GT', symbol: 'Q ');
    final cartState = ref.watch(cart.cartProvider);
    final tax = cartState.subtotal * 0.12;
    final total = cartState.subtotal + tax;

    return AppScaffold(
      title: 'Checkout',
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Ingresa tus datos para completar tu orden.', style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: 12),
          LayoutBuilder(builder: (context, c) {
            final isNarrow = c.maxWidth < 900; // stack on phones/tablets portrait
            final formCard = Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text('Datos de envío', style: TextStyle(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: _name,
                        decoration: const InputDecoration(labelText: 'Nombre'),
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Requerido' : null,
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _email,
                        decoration: const InputDecoration(labelText: 'Email'),
                        validator: (v) => (v == null || !v.contains('@')) ? 'Email inválido' : null,
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _phone,
                        decoration: const InputDecoration(labelText: 'Teléfono'),
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Requerido' : null,
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _address,
                        decoration: const InputDecoration(labelText: 'Dirección'),
                        maxLines: 3,
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Requerido' : null,
                      ),
                      const SizedBox(height: 10),
                      _row('Subtotal:', f.format(cartState.subtotal), context),
                      const SizedBox(height: 10),
                      ElevatedButton(
                        onPressed: _submitting ? null : _submit,
                        child: _submitting
                            ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Text('Confirmar orden'),
                      ),
                      if (_orderResponse != null) ...[
                        const SizedBox(height: 10),
                        const Divider(),
                        const Text('Confirmación', style: TextStyle(fontWeight: FontWeight.w800)),
                        const SizedBox(height: 6),
                        Text('Orden: ${_orderResponse!['id'] ?? ''}'),
                      ],
                    ],
                  ),
                ),
              ),
            );
            final summary = SizedBox(
              width: isNarrow ? double.infinity : 340,
              child: Column(
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text('Resumen', style: TextStyle(fontWeight: FontWeight.w800)),
                            const SizedBox(height: 8),
                            for (final l in cartState.lines)
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 6),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(color: Colors.black12, borderRadius: BorderRadius.circular(8)),
                                      child: const Icon(Icons.image_not_supported),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(l.product.name.isNotEmpty ? l.product.name : 'Producto'),
                                          Text('Qty: ${l.qty} • ${f.format(l.product.price)}', style: const TextStyle(color: Colors.black54, fontSize: 12)),
                                        ],
                                      ),
                                    ),
                                    Text(f.format(l.lineTotal)),
                                  ],
                                ),
                              ),
                            const Divider(),
                            _rowKV('Subtotal', f.format(cartState.subtotal)),
                            _rowKV('Impuestos (12%)', f.format(tax)),
                            const SizedBox(height: 6),
                            _rowKV('Total', f.format(total), bold: true),
                            const SizedBox(height: 10),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: () => context.go('/cart'),
                                child: const Text('Editar carrito'),
                              ),
                            )
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            Text('Política rápida:', style: TextStyle(fontWeight: FontWeight.w700)),
                            SizedBox(height: 8),
                            Text('• Revisa cantidades antes de confirmar.'),
                            Text('• Soporte: Contacto.'),
                            Text('• Envíos en 24-48h laborables.'),
                          ],
                        ),
                      ),
                    )
                  ],
                ),
              );

            if (isNarrow) {
              // On mobile: show summary first, then form, with spacing
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  summary,
                  const SizedBox(height: 12),
                  formCard,
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: formCard),
                const SizedBox(width: 16),
                summary,
              ],
            );
          })
        ],
      ),
    );
  }
}

Widget _row(String left, String right, BuildContext context) {
  return Row(
    children: [
      Text(left, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
      const Spacer(),
      Text(right, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700)),
    ],
  );
}

Widget _rowKV(String left, String right, {bool bold = false}) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        Text(left),
        const Spacer(),
        Text(right, style: TextStyle(fontWeight: bold ? FontWeight.w800 : FontWeight.w600)),
      ],
    ),
  );
}

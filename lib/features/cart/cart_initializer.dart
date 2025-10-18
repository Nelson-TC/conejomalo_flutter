import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'providers.dart';

class CartInitializer extends ConsumerStatefulWidget {
  const CartInitializer({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<CartInitializer> createState() => _CartInitializerState();
}

class _CartInitializerState extends ConsumerState<CartInitializer> {
  bool _loaded = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!_loaded) {
        _loaded = true;
        await ref.read(cartProvider.notifier).load();
      }
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

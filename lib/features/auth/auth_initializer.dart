import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'providers.dart';

class AuthInitializer extends ConsumerStatefulWidget {
  const AuthInitializer({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<AuthInitializer> createState() => _AuthInitializerState();
}

class _AuthInitializerState extends ConsumerState<AuthInitializer> {
  bool _loaded = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!_loaded) {
        _loaded = true;
        await ref.read(authProvider.notifier).checkSession();
      }
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

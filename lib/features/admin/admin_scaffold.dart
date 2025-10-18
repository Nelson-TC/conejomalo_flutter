import 'package:flutter/material.dart';
import '../../core/theme.dart';
import 'package:go_router/go_router.dart';

class AdminScaffold extends StatelessWidget {
  const AdminScaffold({super.key, required this.body, this.title});
  final Widget body;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width >= 900;
    final navContent = const _AdminNav();
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: isWide
          ? null
          : AppBar(
              backgroundColor: AppColors.nav,
              foregroundColor: Colors.white,
              title: Text(title ?? 'Admin'),
              actions: [
                TextButton.icon(
                  onPressed: () => context.go('/'),
                  style: TextButton.styleFrom(foregroundColor: Colors.white),
                  icon: const Icon(Icons.storefront_outlined),
                  label: const Text('Tienda'),
                ),
              ],
            ),
      drawer: isWide
          ? null
          : Drawer(
              backgroundColor: AppColors.nav,
              child: SafeArea(child: navContent),
            ),
      body: Row(
        children: [
          if (isWide)
            Container(
              width: 260,
              height: double.infinity,
              color: AppColors.nav,
              child: SafeArea(child: navContent),
            ),
          Expanded(
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: body,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminNav extends StatelessWidget {
  const _AdminNav();
  @override
  Widget build(BuildContext context) {
    final style = const TextStyle(color: Colors.white);
    final location = GoRouterState.of(context).uri.toString();
    Widget item(IconData icon, String label, String path, {bool selected = false}) {
      final bool isRoot = path == '/admin';
      final bool isSelected = selected || (isRoot ? location == path : (location == path || location.startsWith('$path/')));
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: ListTile(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          leading: Icon(icon, color: Colors.white),
          title: Text(label, style: style),
          tileColor: isSelected ? Colors.white.withOpacity(.08) : Colors.transparent,
          onTap: () {
            // Cerrar drawer en pantallas estrechas para que se oculte al navegar
            if (Scaffold.of(context).hasDrawer) {
              Navigator.of(context).pop();
            }
            context.go(path);
          },
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 10),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Text('Admin', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 18)),
        ),
        const SizedBox(height: 4),
        Expanded(
          child: ListView(
            children: [
              item(Icons.dashboard_outlined, 'Dashboard', '/admin'),
              item(Icons.category_outlined, 'Categorías', '/admin/categories'),
              item(Icons.storefront_outlined, 'Productos', '/admin/products'),
              item(Icons.shopping_cart_outlined, 'Pedidos', '/admin/orders'),
              item(Icons.people_alt_outlined, 'Usuarios', '/admin/users'),
              item(Icons.security_outlined, 'Roles', '/admin/roles'),
              item(Icons.rule_folder_outlined, 'Auditoría', '/admin/audit'),
              const Divider(color: Colors.white24),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                child: ListTile(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  leading: const Icon(Icons.storefront, color: Colors.white),
                  title: const Text('Tienda', style: TextStyle(color: Colors.white)),
                  onTap: () {
                    if (Scaffold.of(context).hasDrawer) {
                      Navigator.of(context).pop();
                    }
                    context.go('/');
                  },
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

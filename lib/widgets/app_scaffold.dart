import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/theme.dart';
import '../features/cart/providers.dart' as cart;
import '../features/catalog/providers.dart' as catalog;
import '../features/catalog/models.dart' as models;
import '../core/api_client.dart';
import '../features/auth/providers.dart' as auth;

class AppScaffold extends ConsumerWidget {
  const AppScaffold({super.key, required this.body, this.title});
  final Widget body;
  final String? title;

  int _indexForLocation(String location) {
    if (location.startsWith('/categories')) return 1;
    if (location.startsWith('/products')) return 2;
    if (location.startsWith('/cart')) return 3;
    if (location.startsWith('/account') || location.startsWith('/auth')) return 4;
    return 0;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final location = GoRouterState.of(context).uri.toString();
    final index = _indexForLocation(location);
    final count = ref.watch(cart.cartCountProvider);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.nav,
        foregroundColor: Colors.white,
        titleSpacing: 8,
        title: Row(
          children: [
            // Isotipo
            _LogoBox(),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title ?? 'Conejo Malo',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            // Account actions are only in bottom navigation for better mobile UX
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(56),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
            // Forzar reconstrucción al cambiar de ruta para limpiar el input/overlay
            child: _HeaderSearch(key: ValueKey(location)),
          ),
        ),
      ),
      body: body,
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) {
          switch (i) {
            case 0:
              context.go('/');
              break;
            case 1:
              context.go('/categories');
              break;
            case 2:
              // Resetear búsqueda al entrar a Productos desde la barra inferior
              ref.read(catalog.searchProvider.notifier).updateQuery('');
              ref.read(catalog.searchProvider.notifier).setCategory(null);
              ref.read(catalog.quickSearchProvider.notifier).updateQuery('');
              FocusScope.of(context).unfocus();
              context.go('/products');
              break;
            case 3:
              context.go('/cart');
              break;
            case 4:
              final session = ref.read(auth.authProvider).session;
              final isLogged = session != null;
              context.go(isLogged ? '/account' : '/auth?mode=login');
              break;
          }
        },
        destinations: [
          const NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Inicio'),
          const NavigationDestination(icon: Icon(Icons.category_outlined), label: 'Categorías'),
          const NavigationDestination(icon: Icon(Icons.storefront_outlined), label: 'Productos'),
          NavigationDestination(
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(Icons.shopping_cart_outlined),
                if (count > 0)
                  Positioned(
                    right: -6,
                    top: -6,
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(color: Colors.redAccent, shape: BoxShape.circle),
                      constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                      child: Center(
                        child: Text('$count', style: const TextStyle(color: Colors.white, fontSize: 11)),
                      ),
                    ),
                  ),
              ],
            ),
            label: 'Carrito',
          ),
          // Account destination con acceso rápido a admin con long-press para admins
          NavigationDestination(
            icon: GestureDetector(
              onLongPress: () {
                final session = ref.read(auth.authProvider).session;
                if (session?.isAdmin == true) {
                  // abrir admin manteniendo el índice de navegación actual
                  context.go('/admin');
                }
              },
              child: const Icon(Icons.person_outline),
            ),
            label: 'Cuenta',
          ),
        ],
      ),
    );
  }
}

class _LogoBox extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Image.asset(
        'assets/images/transparentisotype.png',
        width: 28,
        height: 28,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const Icon(Icons.pets),
      ),
    );
  }
}


class _HeaderSearch extends ConsumerStatefulWidget {
  const _HeaderSearch({super.key});
  @override
  ConsumerState<_HeaderSearch> createState() => _HeaderSearchState();
}

class _HeaderSearchState extends ConsumerState<_HeaderSearch> {
  final _ctrl = TextEditingController();
  final FocusNode _focus = FocusNode();
  final LayerLink _link = LayerLink();
  OverlayEntry? _overlay;
  @override
  void initState() {
    super.initState();
    // Al recrearse con una nueva ruta (por la key), aseguramos limpiar el estado
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(catalog.quickSearchProvider.notifier).updateQuery('');
      ref.read(catalog.searchProvider.notifier).updateQuery('');
      _ctrl.clear();
      _removeOverlay();
      if (kDebugMode) debugPrint('[Search] reset on route change');
    });
    _focus.addListener(() {
      if (_focus.hasFocus) {
        if (_ctrl.text.trim().length >= 2) _showOverlay();
      } else {
        if (kDebugMode) debugPrint('[Search] focus lost (keeping overlay until explicit close)');
      }
    });
  }
  @override
  void dispose() {
    _removeOverlay();
    _focus.dispose();
    _ctrl.dispose();
    super.dispose();
  }

  void _submit(String v) {
    // Nueva búsqueda: limpiar categoría activa para que no persista el filtro
    ref.read(catalog.searchProvider.notifier).setCategory(null);
    ref.read(catalog.searchProvider.notifier).updateQuery(v);
    _ctrl.clear();
    _navigateTo('/products');
  }

  void _navigateTo(String path, {bool push = false}) {
    // Cerrar teclado y overlay antes de navegar
    FocusScope.of(context).unfocus();
    _removeOverlay();
    // Navegar en el próximo frame para evitar conflictos con el overlay
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (kDebugMode) debugPrint('[Search] navigate -> path=$path push=$push');
      if (push) {
        context.push(path);
      } else {
        context.go(path);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return CompositedTransformTarget(
      link: _link,
      child: SizedBox(
        height: 40,
        child: TextField(
        controller: _ctrl,
        focusNode: _focus,
        onSubmitted: _submit,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: 'Buscar productos...',
          isDense: true,
          filled: true,
          fillColor: Colors.white,
          // Make suffix area match the input height
          suffixIconConstraints: const BoxConstraints(minHeight: 40, minWidth: 40),
          suffixIcon: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_ctrl.text.isNotEmpty)
                IconButton(
                  icon: const Icon(Icons.clear),
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  onPressed: () {
                    _ctrl.clear();
                    ref.read(catalog.quickSearchProvider.notifier).updateQuery('');
                    ref.read(catalog.searchProvider.notifier).clearQueryPreserveFilters();
                    setState(() {});
                    _removeOverlay();
                  },
                ),
              Padding(
                padding: const EdgeInsets.only(right: 0),
                child: Transform.translate(
                  offset: const Offset(4, 0), // ligero empuje hacia la derecha
                  child: SizedBox(
                    height: 40,
                    child: ElevatedButton(
                      onPressed: () => _submit(_ctrl.text),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                        backgroundColor: Theme.of(context).colorScheme.secondary,
                        foregroundColor: Colors.black,
                        minimumSize: const Size(40, 40),
                      ),
                      child: const Icon(Icons.search, size: 18),
                    ),
                  ),
                ),
              ),
            ],
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
        ),
        onChanged: (v) {
          setState(() {});
          if (v.trim().length >= 2) {
            ref.read(catalog.quickSearchProvider.notifier).updateQuery(v);
            if (_focus.hasFocus) _showOverlay();
          } else {
            ref.read(catalog.quickSearchProvider.notifier).updateQuery('');
            _removeOverlay();
          }
        },
      ),
     ),
    );
  }

  void _showOverlay() {
    if (_overlay != null) return;
    final overlay = Overlay.of(context);
    if (kDebugMode) debugPrint('[Search] overlay SHOW');
    _overlay = OverlayEntry(
      builder: (ctx) {
        final width = MediaQuery.of(ctx).size.width - 24; // padding 12 a cada lado
        return Stack(
          clipBehavior: Clip.none,
          children: [
            // Sombra y bloqueo de scroll/interacciones (debajo de resultados)
            Positioned(
              top: kToolbarHeight + 56, // deja libre AppBar + search bar
              left: 0,
              right: 0,
              bottom: 0,
              child: kDebugMode
                  ? IgnorePointer(
                      ignoring: true,
                      child: Container(color: Colors.transparent),
                    )
                  : GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        if (kDebugMode) debugPrint('[Search] scrim TAP -> close overlay');
                        _removeOverlay();
                      },
                      child: Container(color: Colors.black.withOpacity(0.15)),
                    ),
            ),
            // Resultados sobre todo lo demás para garantizar taps
            CompositedTransformFollower(
              link: _link,
              showWhenUnlinked: false,
              // mostrar debajo del input (44 alto) + 6px separación
              offset: const Offset(0, 50),
              child: Align(
                alignment: Alignment.topLeft,
                child: SizedBox(
                  width: width,
                  child: Material(
                    elevation: 12,
                    borderRadius: BorderRadius.circular(12),
                    clipBehavior: Clip.antiAlias,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        if (kDebugMode) debugPrint('[Search] results container TAP (no-op)');
                      },
                      child: _QuickResults(
                          onSelect: (p) {
                            if (kDebugMode) debugPrint('[Search] result TAP -> id=${p.id} name=${p.name}');
                            _ctrl.clear();
                            ref.read(catalog.quickSearchProvider.notifier).updateQuery('');
                            // Cerrar y navegar directamente a detalle (usar helper con push)
                            _navigateTo('/products/${p.slug.isNotEmpty ? p.slug : p.id}', push: true);
                          },
                          onViewAll: () {
                            if (kDebugMode) debugPrint('[Search] view-all TAP');
                            final q = ref.read(catalog.quickSearchProvider).query;
                            // Nueva búsqueda desde "Ver todos": limpiar categoría
                            ref.read(catalog.searchProvider.notifier).setCategory(null);
                            ref.read(catalog.searchProvider.notifier).updateQuery(q);
                            ref.read(catalog.quickSearchProvider.notifier).updateQuery('');
                            _navigateTo('/products');
                      }),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
    overlay.insert(_overlay!);
  }

  void _removeOverlay() {
    if (_overlay != null && kDebugMode) debugPrint('[Search] overlay HIDE');
    _overlay?.remove();
    _overlay = null;
  }
}

class _QuickResults extends ConsumerWidget {
  const _QuickResults({required this.onSelect, this.onViewAll});
  final void Function(models.Product p) onSelect;
  final VoidCallback? onViewAll;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(catalog.quickSearchProvider);
    if (state.query.trim().length < 2) return const SizedBox.shrink();
    return Material(
      elevation: 6,
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 320),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (state.loading)
              const LinearProgressIndicator(minHeight: 2),
            if (!state.loading && state.items.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    Icon(Icons.search_off, size: 18, color: Colors.black54),
                    SizedBox(width: 8),
                    Text('Sin resultados', style: TextStyle(color: Colors.black54)),
                  ],
                ),
              ),
            if (state.items.isNotEmpty)
              Flexible(
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  itemCount: state.items.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final p = state.items[i];
                    return ListTile(
                      dense: false,
                      leading: _QuickThumb(url: p.imageUrl),
                      title: Text(p.name, maxLines: 2, overflow: TextOverflow.ellipsis),
                      subtitle: p.category != null ? Text(p.category!.name) : null,
                      onTap: () => onSelect(p),
                    );
                  },
                ),
              ),
            if (!state.loading && state.items.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
                child: SizedBox(
                  width: double.infinity,
                  height: 36,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.secondary,
                      foregroundColor: Colors.black,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    icon: const Icon(Icons.search, size: 18),
                    label: const Text('Ver todos los resultados'),
                    onPressed: () {
                      if (onViewAll != null) {
                        onViewAll!.call();
                        return;
                      }
                      final q = state.query;
                      ref.read(catalog.searchProvider.notifier).updateQuery(q);
                      ref.read(catalog.quickSearchProvider.notifier).updateQuery('');
                      FocusScope.of(context).unfocus();
                      GoRouter.of(context).go('/products');
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _QuickThumb extends StatelessWidget {
  const _QuickThumb({this.url});
  final String? url;
  @override
  Widget build(BuildContext context) {
    const sz = 44.0;
    if (url == null || url!.isEmpty) {
      return Container(
        width: sz,
        height: sz,
        decoration: BoxDecoration(color: Colors.black12, borderRadius: BorderRadius.circular(8)),
        child: const Icon(Icons.image_not_supported_outlined, size: 20),
      );
    }
    final u = Uri.parse(url!);
    final abs = u.hasScheme ? url! : '${ApiClient.origin}$url';
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Image.network(
        abs,
        width: sz,
        height: sz,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Container(
          width: sz,
          height: sz,
          decoration: BoxDecoration(color: Colors.black12, borderRadius: BorderRadius.circular(8)),
          child: const Icon(Icons.broken_image_outlined, size: 20),
        ),
      ),
    );
  }
}

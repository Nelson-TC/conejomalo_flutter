import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'features/catalog/repository.dart';
import 'features/catalog/models.dart';
import 'features/catalog/providers.dart' as catalog;
import 'features/catalog/widgets.dart';
import 'core/widgets/shimmer.dart';
import 'widgets/app_scaffold.dart';
import 'features/catalog/categories_screen.dart';
import 'features/catalog/product_detail_screen.dart';
import 'features/cart/providers.dart' as cart;
import 'features/cart/cart_initializer.dart';
import 'features/cart/repository.dart';
import 'core/theme.dart';
import 'package:intl/intl.dart';
import 'core/api_client.dart';
import 'features/checkout/checkout_screen.dart';
import 'features/orders/order_confirmation_screen.dart';
import 'features/orders/orders_list_screen.dart';
import 'features/auth/auth_screen.dart';
import 'features/auth/auth_initializer.dart';
import 'features/auth/providers.dart' as auth;
import 'features/admin/dashboard_screen.dart';
import 'features/admin/products_screen.dart';
import 'features/admin/categories_screen.dart';
import 'features/admin/providers.dart' as admin;
import 'features/admin/orders_screens.dart';
import 'features/admin/users_screen.dart';
import 'features/admin/audit_screen.dart';
import 'features/admin/roles_screens.dart';

final catalogRepoProvider = Provider((ref) => CatalogRepository());
final cartRepoProvider = Provider((ref) => CartRepository());

// (legacy) categories direct use
final categoriesProvider = FutureProvider<List<Category>>((ref) async {
  final repo = ref.read(catalogRepoProvider);
  return repo.fetchCategories();
});

class RoutingConfig {
  static GoRouter build() => GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (c, s) => const HomeScreen(),
            routes: [
              // Admin zone
              GoRoute(
                path: 'admin',
                redirect: (c, s) {
                  final ref = ProviderScope.containerOf(c, listen: false);
                  final session = ref.read(auth.authProvider).session;
                  if (session == null) return '/auth?mode=login';
                  if (!session.canAccessAdmin) return '/';
                  return null;
                },
                builder: (c, s) {
                  final ref = ProviderScope.containerOf(c, listen: false);
                  Future.microtask(() => ref.read(admin.adminDashboardProvider.notifier).fetchAll());
                  return const AdminDashboardScreen();
                },
                routes: [
                  GoRoute(path: 'categories', builder: (c, s) => const AdminCategoriesScreen()),
                  GoRoute(
                    path: 'products',
                    builder: (c, s) {
                      // cargar listado al entrar
                      final ref = ProviderScope.containerOf(c, listen: false);
                      Future.microtask(() => ref.read(admin.adminProductsProvider.notifier).load(page: 1));
                      return const AdminProductsScreen();
                    },
                  ),
                  GoRoute(
                    path: 'orders',
                    builder: (c, s) {
                      final ref = ProviderScope.containerOf(c, listen: false);
                      Future.microtask(() => ref.read(admin.adminOrdersProvider.notifier).load(page: 1));
                      return const AdminOrdersScreen();
                    },
                    routes: [
                      GoRoute(
                        path: ':id',
                        builder: (c, s) {
                          final id = s.pathParameters['id']!;
                          final ref = ProviderScope.containerOf(c, listen: false);
                          Future.microtask(() => ref.read(admin.adminOrderDetailsProvider.notifier).fetch(id));
                          return AdminOrderDetailScreen(orderId: id);
                        },
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'users',
                    builder: (c, s) {
                      final ref = ProviderScope.containerOf(c, listen: false);
                      Future.microtask(() => ref.read(admin.adminUsersCrudProvider.notifier).load());
                      return const AdminUsersScreen();
                    },
                  ),
                  GoRoute(
                    path: 'roles',
                    builder: (c, s) {
                      final ref = ProviderScope.containerOf(c, listen: false);
                      Future.microtask(() => ref.read(admin.adminRolesCrudProvider.notifier).load());
                      return const AdminRolesScreen();
                    },
                  ),
                  GoRoute(
                    path: 'audit',
                    builder: (c, s) {
                      final ref = ProviderScope.containerOf(c, listen: false);
                      Future.microtask(() => ref.refresh(admin.adminAuditProvider));
                      return const AdminAuditScreen();
                    },
                  ),
                ],
              ),
              GoRoute(
                path: 'auth',
                builder: (c, s) => const AuthScreen(),
              ),
              GoRoute(
                path: 'account',
                builder: (c, s) => const AccountScreen(),
                routes: [
                  GoRoute(
                    path: 'orders',
                    builder: (c, s) => const OrdersListScreen(),
                  ),
                ],
              ),
              GoRoute(
                path: 'products',
                builder: (c, s) => const ProductsScreen(),
                routes: [
                  GoRoute(
                    path: ':slug',
                    builder: (c, s) => ProductDetailScreen(productSlugOrId: s.pathParameters['slug']!),
                  ),
                ],
              ),
              GoRoute(
                path: 'cart',
                builder: (c, s) => const CartScreen(),
              ),
              GoRoute(
                path: 'checkout',
                builder: (c, s) => const CheckoutScreen(),
              ),
              GoRoute(
                path: 'order/:id',
                builder: (c, s) => OrderConfirmationScreen(orderId: s.pathParameters['id']!),
              ),
              GoRoute(
                path: 'categories',
                builder: (c, s) => const CategoriesScreen(),
              ),
            ],
          ),
        ],
      );
}

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});
  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  @override
  void initState() {
    super.initState();
    // Pre-cargar productos para "destacados" (usamos la primera página del listado general).
    Future.microtask(() => ref.read(catalog.productListProvider.notifier).loadInitial());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final productsState = ref.watch(catalog.productListProvider);
    return AppScaffold(
      title: 'Conejo Malo',
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Hero/Banner (se mantiene igual que tenías)
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFFFFEDE7), Color(0xFFFDF8F8)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 14,
                    children: const [
                      Icon(Icons.verified, color: Colors.orangeAccent),
                      Text('Cuidado especializado', style: TextStyle(fontWeight: FontWeight.w600)),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text('Bienestar premium para tu conejo',
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      )),
                  const SizedBox(height: 8),
                  Text(
                    'Alimento nutritivo, juguetes enriquecedores y accesorios confiables seleccionados por amantes de conejos.',
                    style: theme.textTheme.bodyLarge?.copyWith(color: Colors.black54),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      ElevatedButton.icon(
                        onPressed: () => context.go('/products'),
                        icon: const Icon(Icons.storefront),
                        label: const Text('Ver catálogo'),
                      ),
                      const SizedBox(width: 12),
                      OutlinedButton.icon(
                        onPressed: () => context.go('/products'),
                        icon: const Icon(Icons.category),
                        label: const Text('Explorar categorías'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Wrap(
                    spacing: 20,
                    runSpacing: 8,
                    children: const [
                      _Feature(icon: Icons.spa, text: 'Ingredientes seleccionados'),
                      _Feature(icon: Icons.local_shipping, text: 'Envío rápido'),
                      _Feature(icon: Icons.lock, text: 'Pago seguro'),
                    ],
                  ),
                ],
              ),
            ),

            // Sección: Categorías para empezar
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
              child: Row(
                children: [
                  Text('Categorías para empezar', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                  const Spacer(),
                  TextButton(
                    onPressed: () => context.go('/categories'),
                    child: const Text('Ver todas →'),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 160,
              child: FutureBuilder(
                future: ref.read(categoriesProvider.future),
                builder: (context, snapshot) {
                  final cats = snapshot.data ?? <Category>[];
                  if (cats.isEmpty) {
                    return ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      scrollDirection: Axis.horizontal,
                      itemCount: 3,
                      separatorBuilder: (_, __) => const SizedBox(width: 14),
                      itemBuilder: (_, __) => const _CategoryBannerSkeleton(),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    scrollDirection: Axis.horizontal,
                    itemCount: cats.length.clamp(0, 10),
                    separatorBuilder: (_, __) => const SizedBox(width: 14),
                    itemBuilder: (_, i) {
                      final c = cats[i];
                      return _CategoryBanner(
                        category: c,
                        onTap: () => context.go('/products?cat=${Uri.encodeComponent(c.slug ?? c.id)}'),
                      );
                    },
                  );
                },
              ),
            ),

            // Sección: Productos destacados (usamos la primera página como destacados)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
              child: Row(
                children: [
                  Text('Productos destacados', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                  const Spacer(),
                  TextButton(onPressed: () => context.go('/products'), child: const Text('Ver todo')),
                ],
              ),
            ),
            LayoutBuilder(builder: (context, c) {
              final cross = c.maxWidth >= 1100
                  ? 4
                  : c.maxWidth >= 720
                      ? 3
                      : 2;
              if (productsState.items.isEmpty && productsState.loading) {
                return GridView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  physics: const NeverScrollableScrollPhysics(),
                  shrinkWrap: true,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: cross, mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: .78),
                  itemCount: cross * 2,
                  itemBuilder: (_, __) => const _ProductCardSkeleton(),
                );
              }
              final items = productsState.items.take(cross * 2).toList();
              return GridView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                physics: const NeverScrollableScrollPhysics(),
                shrinkWrap: true,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: cross, mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: .78),
                itemCount: items.length,
                itemBuilder: (_, i) => ProductCard(
                  product: items[i],
                  onTap: () => context.go('/products/${items[i].slug}'),
                ),
              );
            }),

            // Sección: ¿Por qué elegirnos? (beneficios)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 28, 16, 8),
              child: Text('¿Por qué elegirnos?', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: LayoutBuilder(builder: (context, c) {
                final cross = c.maxWidth >= 1200 ? 4 : c.maxWidth >= 900 ? 3 : c.maxWidth >= 600 ? 2 : 1;
                // Ratios más bajos = tarjetas más altas (evita overflow del texto)
                final ratio = cross >= 4 ? 1.5 : cross == 3 ? 1.6 : cross == 2 ? 1.7 : 1.4;
                return GridView.builder(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: cross,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: ratio,
                  ),
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: 4,
                  itemBuilder: (_, i) {
                    const items = [
                      (Icons.health_and_safety, 'Nutrición óptima', 'Productos con aporte nutricional pensado para la salud diaria.'),
                      (Icons.extension, 'Enriquecimiento', 'Juguetes que estimulan el ejercicio y fomentan conductas sanas.'),
                      (Icons.local_shipping, 'Envío ágil', 'Servicio y atención para pedidos confiables y rápidos.'),
                      (Icons.verified_user, 'Calidad experta', 'Artículos probados con nuestra amplia experiencia.'),
                    ];
                    final it = items[i];
                    return _BenefitCard(icon: it.$1, title: it.$2, desc: it.$3);
                  },
                );
              }),
            ),

            // Sección CTA (sin suscripción, solo un botón)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 28, 16, 40),
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(colors: [Color(0xFFFFD1B3), Color(0xFFFF9A9E)]),
                  borderRadius: BorderRadius.all(Radius.circular(16)),
                ),
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Convierte la rutina en bienestar', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                          const SizedBox(height: 6),
                          Text('Encuentra todo lo que necesitas en cuidado y diversión.', style: theme.textTheme.bodyMedium),
                        ],
                      ),
                    ),
                    ElevatedButton(
                      onPressed: () => context.go('/products'),
                      child: const Text('Ir a la tienda'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Feature extends StatelessWidget {
  const _Feature({required this.icon, required this.text});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: Colors.orangeAccent),
        const SizedBox(width: 8),
        Text(text),
      ],
    );
  }
}

class _CategoryBanner extends StatelessWidget {
  const _CategoryBanner({required this.category, this.onTap});
  final Category category;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final imageUrl = category.imageUrl;
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: Colors.black12,
            image: imageUrl != null && imageUrl.isNotEmpty
                ? DecorationImage(
                    image: NetworkImage(_absUrl(imageUrl)),
                    fit: BoxFit.cover,
                  )
                : null,
          ),
          child: Stack(
            children: [
              // degradado inferior
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.transparent, Colors.black.withOpacity(.65)],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(14.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Spacer(),
                    Text(
                      category.name,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16, shadows: [Shadow(blurRadius: 6, color: Colors.black54)]),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(color: cs.primary, borderRadius: BorderRadius.circular(20)),
                          child: const Text('Ver', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                        )
                      ],
                    )
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _absUrl(String url) {
  final u = Uri.parse(url);
  return u.hasScheme ? url : '${ApiClient.origin}$url';
}

class _CategoryBannerSkeleton extends StatelessWidget {
  const _CategoryBannerSkeleton();
  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: Card(
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: const SkeletonBox(),
      ),
    );
  }
}

class _ProductCardSkeleton extends StatelessWidget {
  const _ProductCardSkeleton();
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Expanded(child: SkeletonBox()),
            SizedBox(height: 10),
            SkeletonBox(height: 14, width: 120, borderRadius: 6),
            SizedBox(height: 8),
            SkeletonBox(height: 14, width: 80, borderRadius: 6),
          ],
        ),
      ),
    );
  }
}

// (antiguas tarjetas de categoría removidas: ahora usamos chips)

class _BenefitCard extends StatelessWidget {
  const _BenefitCard({required this.icon, required this.title, required this.desc});
  final IconData icon;
  final String title;
  final String desc;
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 0,
      color: cs.surface,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: Colors.orange),
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w700))),
              ],
            ),
            const SizedBox(height: 8),
            Text(desc, style: const TextStyle(color: Colors.black54)),
          ],
        ),
      ),
    );
  }
}

class ProductsScreen extends ConsumerStatefulWidget {
  const ProductsScreen({super.key});
  @override
  ConsumerState<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends ConsumerState<ProductsScreen> {
  final ScrollController _scroll = ScrollController();
  bool _didReadInitialQuery = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(catalog.productListProvider.notifier).loadInitial());
    _scroll.addListener(_onScroll);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final q = GoRouterState.of(context).uri.queryParameters['cat'];
    // Aplicar o limpiar categoría cada vez que cambie la ruta
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(catalog.searchProvider.notifier).setCategory((q != null && q.isNotEmpty) ? q : null);
    });
    // Solo una vez: cargar listado base
    if (!_didReadInitialQuery) {
      _didReadInitialQuery = true;
      Future.microtask(() => ref.read(catalog.productListProvider.notifier).loadInitial());
    }
  }

  void _onScroll() {
    if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 200) {
      // Detectar si hay filtrado (query o categoría)
      final s = ref.read(catalog.searchProvider);
      final hasQuery = s.query.trim().length >= 2;
  final hasCategory = (s.category?.isNotEmpty ?? false);
      // cargar más listado base solo si NO hay filtros activos
      if (!hasQuery && !hasCategory) {
        ref.read(catalog.productListProvider.notifier).loadMore();
      }
      // si hay filtrado (query o categoría), intenta cargar más server-side
      if ((hasQuery || hasCategory) && s.hasMore && !s.loading) {
        ref.read(catalog.searchProvider.notifier).loadMore();
      }
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final listState = ref.watch(catalog.productListProvider);
    final searchState = ref.watch(catalog.searchProvider);
    final bool hasQuery = searchState.query.trim().length >= 2;
  final bool hasCategory = (searchState.category?.isNotEmpty ?? false);
    final bool filtering = hasQuery || hasCategory;
  final products = filtering ? searchState.items : listState.items;

    return AppScaffold(
      title: 'Productos',
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Row(
              children: [
                  if (filtering)
                  Text('Resultados: ${searchState.items.length}${searchState.loading && searchState.hasMore ? "+" : ""}')
                else
                  Text('Mostrando ${products.length}${listState.endReached ? "" : "+"}'),
                const Spacer(),
                  if ((listState.loading && products.isEmpty) || (filtering && searchState.loading))
                  const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
              ],
            ),
          ),
          // categories quick filter (wired to searchProvider.setCategory)
          SizedBox(
            height: 46,
            child: FutureBuilder(
              future: ref.read(categoriesProvider.future),
              builder: (context, snapshot) {
                final cats = snapshot.data ?? <Category>[];
                if (cats.isEmpty) return const SizedBox.shrink();
                return ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  scrollDirection: Axis.horizontal,
                  itemCount: cats.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final cat = cats[i];
                    final selected = (searchState.category ?? '') == (cat.slug ?? cat.id);
                    return CategoryChip(
                      label: cat.name,
                      selected: selected,
                      onTap: () {
                        final value = selected ? null : (cat.slug ?? cat.id);
                        ref.read(catalog.searchProvider.notifier).setCategory(value);
                      },
                    );
                  },
                );
              },
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                if (filtering) {
                  await ref.read(catalog.searchProvider.notifier).fetch(page: 1, reset: true);
                } else {
                  ref.invalidate(catalog.productListProvider);
                  await ref.read(catalog.productListProvider.notifier).loadInitial();
                }
              },
              child: (products.isEmpty && (listState.loading || searchState.loading))
                  ? LayoutBuilder(builder: (context, c) {
                      final cross = c.maxWidth >= 1100
                          ? 4
                          : c.maxWidth >= 720
                              ? 3
                              : 2;
                      return GridView.builder(
                      padding: const EdgeInsets.all(8),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: cross,
                        mainAxisSpacing: 6,
                        crossAxisSpacing: 6,
                        childAspectRatio: .70,
                      ),
                      itemCount: 6,
                      itemBuilder: (_, __) => const _ProductCardSkeleton(),
                    );
                    })
                  : LayoutBuilder(builder: (context, c) {
                      final cross = c.maxWidth >= 1100
                          ? 4
                          : c.maxWidth >= 720
                              ? 3
                              : 2;
                      return GridView.builder(
                controller: _scroll,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: cross,
                  mainAxisSpacing: 6,
                  crossAxisSpacing: 6,
                  childAspectRatio: .70,
                ),
                itemCount: products.length + 1,
                itemBuilder: (c, i) {
                  if (i == products.length) {
                    final loading = filtering ? searchState.loading && searchState.hasMore : !listState.endReached;
                    if (loading) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    return const SizedBox.shrink();
                  }
                  final p = products[i];
                  return ProductCard(
                    product: p,
                    onAdd: () {
                      ref.read(cart.cartProvider.notifier).add(p.id);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: const Text('Añadido al carrito'),
                          action: SnackBarAction(
                            label: 'Ver',
                            onPressed: () => context.go('/cart'),
                          ),
                        ),
                      );
                    },
                    onTap: () => context.go('/products/${p.slug.isNotEmpty ? p.slug : p.id}'),
                  );
                },
              );
                    })
            ),
          ),
          if (listState.error != null && !filtering)
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Text('Error: ${listState.error}', style: const TextStyle(color: Colors.red)),
            ),
          if (searchState.error != null && filtering)
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Text('Error búsqueda: ${searchState.error}', style: const TextStyle(color: Colors.red)),
            ),
        ],
      ),
    );
  }
}

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Carrito',
      body: const _CartBody(),
    );
  }
}

class _CartBody extends ConsumerWidget {
  const _CartBody();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(cart.cartProvider);
    final f = NumberFormat.currency(locale: 'es_GT', symbol: 'Q ');
    final itemsCount = state.lines.fold<int>(0, (acc, l) => acc + l.qty);
    const taxRate = 0.12; // estimado
    final tax = state.subtotal * taxRate;
    final total = state.subtotal + tax;

    if (state.loading && state.lines.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.lines.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => ref.read(cart.cartProvider.notifier).load(),
        child: ListView(
          children: const [
            SizedBox(height: 40),
            Center(child: Text('Tu carrito está vacío')),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(cart.cartProvider.notifier).load(),
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text('Tu carrito', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                SizedBox(height: 6),
                Text('Revisa y ajusta los productos antes de proceder al pago.', style: TextStyle(color: Colors.black54)),
              ],
            ),
          ),
          ...state.lines.map((l) {
            return Card(
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _CartImage(url: l.product.imageUrl),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  l.product.name.isNotEmpty ? l.product.name : 'Producto',
                                  style: const TextStyle(fontWeight: FontWeight.w700),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              TextButton(
                                onPressed: () {
                                  ref.read(cart.cartProvider.notifier).remove(l.product.id);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Producto eliminado')),
                                  );
                                },
                                style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
                                child: const Text('Eliminar'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text('Unidad: ${f.format(l.product.price)}', style: const TextStyle(color: Colors.black54)),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              _QtyStepper(
                                qty: l.qty,
                                onMinus: () {
                                  final q = l.qty - 1;
                                  if (q <= 0) {
                                    ref.read(cart.cartProvider.notifier).remove(l.product.id);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('Producto eliminado')),
                                    );
                                  } else {
                                    ref.read(cart.cartProvider.notifier).updateQty(l.product.id, q);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text('Cantidad: $q')),
                                    );
                                  }
                                },
                                onPlus: () {
                                  final q = l.qty + 1;
                                  ref.read(cart.cartProvider.notifier).updateQty(l.product.id, q);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text('Cantidad: $q')),
                                  );
                                },
                              ),
                              const Spacer(),
                              Text(
                                f.format(l.lineTotal),
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ],
                          )
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Resumen', style: TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  _row('Artículos', '$itemsCount'),
                  _row('Subtotal', f.format(state.subtotal)),
                  _row('Impuestos (12%)', f.format(tax)),
                  const Divider(),
                  _row('Total estimado', f.format(total), bold: true),
                  const SizedBox(height: 10),
                  ElevatedButton(
                    onPressed: () => context.go('/checkout'),
                    child: const Text('Continuar al pago'),
                  )
                ],
              ),
            ),
          )
        ],
      ),
    );
  }
}

Widget _row(String left, String right, {bool bold = false}) {
  final style = TextStyle(fontWeight: bold ? FontWeight.w700 : FontWeight.w400);
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        Text(left, style: style),
        const Spacer(),
        Text(right, style: style),
      ],
    ),
  );
}

class _CartImage extends StatelessWidget {
  const _CartImage({this.url});
  final String? url;
  @override
  Widget build(BuildContext context) {
    final sz = 64.0;
    if (url == null || url!.isEmpty) {
      return Container(
        width: sz,
        height: sz,
        decoration: BoxDecoration(color: Colors.black12, borderRadius: BorderRadius.circular(8)),
        child: const Icon(Icons.inventory_2_outlined),
      );
    }
    final u = Uri.parse(url!);
    final abs = u.hasScheme ? url! : '${ApiClient.origin}$url';
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Image.network(abs, width: sz, height: sz, fit: BoxFit.cover, errorBuilder: (_, __, ___) {
        return Container(
          width: sz,
          height: sz,
          decoration: BoxDecoration(color: Colors.black12, borderRadius: BorderRadius.circular(8)),
          child: const Icon(Icons.broken_image_outlined),
        );
      }),
    );
  }
}

class _QtyStepper extends StatelessWidget {
  const _QtyStepper({required this.qty, required this.onMinus, required this.onPlus});
  final int qty;
  final VoidCallback onMinus;
  final VoidCallback onPlus;
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.black26),
        borderRadius: BorderRadius.circular(20),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 6),
      height: 36,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(Icons.remove),
            onPressed: onMinus,
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints(),
            padding: const EdgeInsets.symmetric(horizontal: 6),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text('$qty', style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: onPlus,
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints(),
            padding: const EdgeInsets.symmetric(horizontal: 6),
          ),
        ],
      ),
    );
  }
}

class AppRoot extends ConsumerWidget {
  const AppRoot({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = RoutingConfig.build();
    return MaterialApp.router(
      routerConfig: router,
      theme: AppTheme.light(),
    ).withCartInitializer().withAuthInitializer();
  }
}

extension _CartInit on Widget {
  Widget withCartInitializer() => CartInitializer(child: this);
}

extension _AuthInit on Widget {
  Widget withAuthInitializer() => AuthInitializer(child: this);
}

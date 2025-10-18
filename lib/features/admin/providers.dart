import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'repository.dart';
import '../catalog/models.dart' as catalog;
import '../auth/providers.dart' as authp;

final adminRepoProvider = Provider((ref) => AdminRepository());

class ProductListState {
  final List<catalog.Product> items;
  final int page;
  final int totalPages;
  final int per;
  final String q;
  final String active; // 'true'|'false'|'all'
  final bool loading;
  ProductListState({
    this.items = const [],
    this.page = 1,
    this.totalPages = 1,
    this.per = 20,
    this.q = '',
    this.active = 'all',
    this.loading = false,
  });

  ProductListState copyWith({
    List<catalog.Product>? items,
    int? page,
    int? totalPages,
    int? per,
    String? q,
    String? active,
    bool? loading,
  }) => ProductListState(
        items: items ?? this.items,
        page: page ?? this.page,
        totalPages: totalPages ?? this.totalPages,
        per: per ?? this.per,
        q: q ?? this.q,
        active: active ?? this.active,
        loading: loading ?? this.loading,
      );
}

class ProductListNotifier extends StateNotifier<ProductListState> {
  ProductListNotifier(this._repo) : super(ProductListState());
  final AdminRepository _repo;

  Future<void> load({int page = 1}) async {
    state = state.copyWith(loading: true);
    final res = await _repo.fetchProducts(page: page, per: state.per, q: state.q.isNotEmpty ? state.q : null, active: state.active);
    state = state.copyWith(items: res.items, page: res.page, totalPages: res.totalPages, per: res.per, loading: false);
  }

  void setQuery(String q) {
    state = state.copyWith(q: q);
  }

  void setActive(String v) {
    state = state.copyWith(active: v);
  }

  Future<void> setPer(int per) async {
    if (per == state.per) return;
    state = state.copyWith(per: per);
    await load(page: 1);
  }

  Future<void> refresh() async {
    await load(page: state.page);
  }
}

final adminProductsProvider = StateNotifierProvider<ProductListNotifier, ProductListState>((ref) {
  return ProductListNotifier(ref.read(adminRepoProvider));
});

class ProductPermissions {
  final bool canCreate;
  final bool canUpdate;
  final bool canDelete;
  ProductPermissions({required this.canCreate, required this.canUpdate, required this.canDelete});
}

final adminProductPermissionsProvider = Provider<ProductPermissions>((ref) {
  final authState = ref.watch(authp.authProvider);
  final sess = authState.session;
  final perms = (sess?.permissions ?? const <String>[]);
  final isAdmin = sess?.isAdmin == true;
  bool hasAny(List<String> list) => isAdmin || list.any((p) => perms.contains(p));
  return ProductPermissions(
    // accept both singular and plural keys
    canCreate: hasAny(['product:create', 'products:create']),
    canUpdate: hasAny(['product:update', 'products:update']),
    canDelete: hasAny(['product:delete', 'products:delete']),
  );
});

final adminCategoriesProvider = FutureProvider.autoDispose((ref) async {
  final repo = ref.read(adminRepoProvider);
  return repo.fetchCategories(page: 1, per: 50);
});

class CategoriesCrudState {
  final List<catalog.Category> items;
  final List<catalog.Category> all;
  final bool loading;
  final String? error;
  final String q;
  CategoriesCrudState({this.items = const [], this.all = const [], this.loading = false, this.error, this.q = ''});
  CategoriesCrudState copyWith({List<catalog.Category>? items, List<catalog.Category>? all, bool? loading, String? error, String? q}) =>
      CategoriesCrudState(items: items ?? this.items, all: all ?? this.all, loading: loading ?? this.loading, error: error, q: q ?? this.q);
}

class CategoriesCrudNotifier extends StateNotifier<CategoriesCrudState> {
  CategoriesCrudNotifier(this._ref, this._repo) : super(CategoriesCrudState());
  final Ref _ref;
  final AdminRepository _repo;

  bool get canCreate {
    final s = _ref.read(authp.authProvider).session;
    final perms = (s?.permissions ?? const []);
    return s?.isAdmin == true || perms.contains('categories:create') || perms.contains('category:create');
  }

  bool get canUpdate {
    final s = _ref.read(authp.authProvider).session;
    final perms = (s?.permissions ?? const []);
    return s?.isAdmin == true || perms.contains('categories:update') || perms.contains('category:update');
  }

  bool get canDelete {
    final s = _ref.read(authp.authProvider).session;
    final perms = (s?.permissions ?? const []);
    return s?.isAdmin == true || perms.contains('categories:delete') || perms.contains('category:delete');
  }

  Future<void> load() async {
    state = state.copyWith(loading: true, error: null);
    try {
      final res = await _repo.fetchCategories(page: 1, per: 200);
      state = state.copyWith(all: res.items, items: _applyFilter(res.items, state.q), loading: false);
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
    }
  }

  void setQuery(String q) {
    final filtered = _applyFilter(state.all, q);
    state = state.copyWith(q: q, items: filtered);
  }

  List<catalog.Category> _applyFilter(List<catalog.Category> source, String query) {
    final qq = query.trim().toLowerCase();
    if (qq.isEmpty) return List.unmodifiable(source);
    return List.unmodifiable(source.where((c) {
      final name = c.name.toLowerCase();
      final slug = (c.slug ?? '').toLowerCase();
      return name.contains(qq) || slug.contains(qq);
    }));
  }

  Future<bool> create({required String name, bool active = true, String? slug, String? imageUrl}) async {
    if (!canCreate) return false;
    try {
      await _repo.createCategory(name: name, active: active, slug: slug, imageUrl: imageUrl);
      await load();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> update(String id, {String? name, bool? active, String? slug, String? imageUrl}) async {
    if (!canUpdate) return false;
    try {
      await _repo.updateCategory(id, name: name, active: active, slug: slug, imageUrl: imageUrl);
      await load();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> remove(String id) async {
    if (!canDelete) return false;
    try {
      await _repo.deleteCategory(id);
      await load();
      return true;
    } catch (_) {
      return false;
    }
  }
}

final adminCategoriesCrudProvider = StateNotifierProvider<CategoriesCrudNotifier, CategoriesCrudState>((ref) {
  return CategoriesCrudNotifier(ref, ref.read(adminRepoProvider));
});

final adminUsersProvider = FutureProvider.autoDispose((ref) async {
  final repo = ref.read(adminRepoProvider);
  return repo.fetchUsers(page: 1, per: 20);
});

final adminRolesProvider = FutureProvider.autoDispose((ref) async {
  final repo = ref.read(adminRepoProvider);
  return repo.fetchRoles();
});

// -------- Roles management state --------
class RolesState {
  final List<RoleRow> items;
  final String q;
  final bool loading;
  // For dialog: users assigned to a selected role (ephemeral)
  final List<UserRow> selectedRoleUsers;
  final bool assigning;
  RolesState({this.items = const [], this.q = '', this.loading = false, this.selectedRoleUsers = const [], this.assigning = false});
  RolesState copyWith({List<RoleRow>? items, String? q, bool? loading, List<UserRow>? selectedRoleUsers, bool? assigning}) =>
      RolesState(items: items ?? this.items, q: q ?? this.q, loading: loading ?? this.loading, selectedRoleUsers: selectedRoleUsers ?? this.selectedRoleUsers, assigning: assigning ?? this.assigning);
}

class RolesNotifier extends StateNotifier<RolesState> {
  RolesNotifier(this._ref, this._repo) : super(RolesState());
  final Ref _ref;
  final AdminRepository _repo;

  bool get canRead {
    final s = _ref.read(authp.authProvider).session;
    return s?.isAdmin == true || (s?.permissions ?? const []).contains('roles:read') || (s?.permissions ?? const []).contains('role:read');
  }

  bool get canCreate {
    final s = _ref.read(authp.authProvider).session;
    return s?.isAdmin == true || (s?.permissions ?? const []).contains('roles:create') || (s?.permissions ?? const []).contains('role:create');
  }

  bool get canUpdate {
    final s = _ref.read(authp.authProvider).session;
    return s?.isAdmin == true || (s?.permissions ?? const []).contains('roles:update') || (s?.permissions ?? const []).contains('role:update');
  }

  bool get canDelete {
    final s = _ref.read(authp.authProvider).session;
    return s?.isAdmin == true || (s?.permissions ?? const []).contains('roles:delete') || (s?.permissions ?? const []).contains('role:delete');
  }

  Future<void> load() async {
    if (!canRead) {
      state = state.copyWith(items: const [], loading: false);
      return;
    }
    state = state.copyWith(loading: true);
    final list = await _repo.fetchRoles();
    final filtered = _applyFilter(list, state.q);
    state = state.copyWith(items: filtered, loading: false);
  }

  void setQuery(String q) async {
    state = state.copyWith(q: q);
    final list = await _repo.fetchRoles();
    state = state.copyWith(items: _applyFilter(list, q));
  }

  List<RoleRow> _applyFilter(List<RoleRow> src, String q) {
    final s = q.trim().toLowerCase();
    if (s.isEmpty) return List.unmodifiable(src);
    return List.unmodifiable(src.where((r) {
      final name = r.name.toLowerCase();
      final label = (r.label ?? '').toLowerCase();
      return name.contains(s) || label.contains(s);
    }));
  }

  Future<bool> create({required String name, required String label, String? description, required List<String> permissions}) async {
    if (!canCreate) return false;
    try {
      await _repo.createRole(name: name, label: label, description: description, permissions: permissions);
      await load();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> update(String name, {String? label, String? description, List<String>? permissions}) async {
    if (!canUpdate) return false;
    try {
      await _repo.updateRole(name, label: label, description: description, permissions: permissions);
      await load();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> remove(String name) async {
    if (!canDelete) return false;
    try {
      await _repo.deleteRole(name);
      await load();
      return true;
    } catch (_) {
      return false;
    }
  }

  // ---- Assignments ----
  Future<void> loadAssignedUsers(String roleName) async {
    try {
      final users = await _repo.fetchRoleUsers(roleName);
      state = state.copyWith(selectedRoleUsers: users);
    } catch (_) {
      state = state.copyWith(selectedRoleUsers: const []);
    }
  }

  Future<bool> assignUser(String roleName, {String? userId, String? email}) async {
    state = state.copyWith(assigning: true);
    try {
      final ok = await _repo.assignUserToRole(roleName, userId: userId, email: email);
      await loadAssignedUsers(roleName);
      state = state.copyWith(assigning: false);
      return ok;
    } catch (_) {
      state = state.copyWith(assigning: false);
      return false;
    }
  }

  Future<bool> unassignUser(String roleName, String userId) async {
    state = state.copyWith(assigning: true);
    try {
      final ok = await _repo.removeUserFromRole(roleName, userId);
      await loadAssignedUsers(roleName);
      state = state.copyWith(assigning: false);
      return ok;
    } catch (_) {
      state = state.copyWith(assigning: false);
      return false;
    }
  }
}

final adminRolesCrudProvider = StateNotifierProvider<RolesNotifier, RolesState>((ref) => RolesNotifier(ref, ref.read(adminRepoProvider)));

// -------- Audit state (cursor pagination) --------
class AuditState {
  final List<AuditRow> items;
  final String? nextCursor;
  final bool loading;
  final String? error;
  final String q;
  const AuditState({this.items = const [], this.nextCursor, this.loading = false, this.error, this.q = ''});
  AuditState copyWith({List<AuditRow>? items, String? nextCursor, bool? loading, String? error, String? q}) =>
      AuditState(items: items ?? this.items, nextCursor: nextCursor ?? this.nextCursor, loading: loading ?? this.loading, error: error, q: q ?? this.q);
}

class AuditNotifier extends StateNotifier<AuditState> {
  AuditNotifier(this._repo) : super(const AuditState());
  final AdminRepository _repo;

  Future<void> refresh({int limit = 50}) async {
    state = state.copyWith(loading: true, error: null);
    try {
      final page = await _repo.fetchAuditCursor(limit: limit, q: state.q.isNotEmpty ? state.q : null);
      state = state.copyWith(items: page.items, nextCursor: page.nextCursor, loading: false);
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
    }
  }

  Future<void> loadMore({int limit = 50}) async {
    if (state.loading || state.nextCursor == null) return;
    state = state.copyWith(loading: true);
    try {
      final page = await _repo.fetchAuditCursor(limit: limit, cursor: state.nextCursor, q: state.q.isNotEmpty ? state.q : null);
      state = state.copyWith(items: [...state.items, ...page.items], nextCursor: page.nextCursor, loading: false);
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
    }
  }

  void setQuery(String q) {
    state = state.copyWith(q: q);
  }
}

final adminAuditProvider = StateNotifierProvider<AuditNotifier, AuditState>((ref) => AuditNotifier(ref.read(adminRepoProvider)));

// -------- Users management state --------
class UsersState {
  final List<UserRow> items;
  final String q;
  final bool loading;
  UsersState({this.items = const [], this.q = '', this.loading = false});
  UsersState copyWith({List<UserRow>? items, String? q, bool? loading}) => UsersState(items: items ?? this.items, q: q ?? this.q, loading: loading ?? this.loading);
}

class UsersNotifier extends StateNotifier<UsersState> {
  UsersNotifier(this._ref, this._repo) : super(UsersState());
  final Ref _ref;
  final AdminRepository _repo;

  bool get canRead {
    final s = _ref.read(authp.authProvider).session;
    return s?.isAdmin == true || (s?.permissions ?? const []).contains('users:read');
  }

  bool get canUpdate {
    final s = _ref.read(authp.authProvider).session;
    return s?.isAdmin == true || (s?.permissions ?? const []).contains('users:update');
  }

  Future<void> load() async {
    if (!canRead) {
      state = state.copyWith(items: const [], loading: false);
      return;
    }
    state = state.copyWith(loading: true);
    final res = await _repo.fetchUsers(page: 1, per: 50, q: state.q.isNotEmpty ? state.q : null);
    state = state.copyWith(items: res.items, loading: false);
  }

  void setQuery(String q) => state = state.copyWith(q: q);

  Future<bool> updateRole(String userId, String role) async {
    if (!canUpdate) return false;
    try {
      await _repo.updateUserRole(userId, role);
      await load();
      return true;
    } catch (_) {
      return false;
    }
  }
}

final adminUsersCrudProvider = StateNotifierProvider<UsersNotifier, UsersState>((ref) => UsersNotifier(ref, ref.read(adminRepoProvider)));

// -------- Dashboard state --------
class DashboardState {
  final String? from; // YYYY-MM-DD
  final String? to;   // YYYY-MM-DD
  final String g;     // d|w|m
  final bool loading;
  final Map<String, dynamic>? summary;
  final List<Map<String, dynamic>> timeseries;
  final List<Map<String, dynamic>> usersSeries;
  final List<Map<String, dynamic>> topProducts;
  final List<Map<String, dynamic>> categories;
  final List<Map<String, dynamic>> ordersStatus; // breakdown
  final Map<String, dynamic>? ordersStatusTotals;
  final List<Map<String, dynamic>> recentOrders;

  DashboardState({
    this.from,
    this.to,
    this.g = 'd',
    this.loading = false,
    this.summary,
    this.timeseries = const [],
    this.usersSeries = const [],
    this.topProducts = const [],
    this.categories = const [],
    this.ordersStatus = const [],
    this.ordersStatusTotals,
    this.recentOrders = const [],
  });

  DashboardState copyWith({
    String? from,
    String? to,
    String? g,
    bool? loading,
    Map<String, dynamic>? summary,
    List<Map<String, dynamic>>? timeseries,
    List<Map<String, dynamic>>? usersSeries,
    List<Map<String, dynamic>>? topProducts,
    List<Map<String, dynamic>>? categories,
    List<Map<String, dynamic>>? ordersStatus,
    Map<String, dynamic>? ordersStatusTotals,
    List<Map<String, dynamic>>? recentOrders,
  }) => DashboardState(
        from: from ?? this.from,
        to: to ?? this.to,
        g: g ?? this.g,
        loading: loading ?? this.loading,
        summary: summary ?? this.summary,
        timeseries: timeseries ?? this.timeseries,
        usersSeries: usersSeries ?? this.usersSeries,
        topProducts: topProducts ?? this.topProducts,
        categories: categories ?? this.categories,
        ordersStatus: ordersStatus ?? this.ordersStatus,
        ordersStatusTotals: ordersStatusTotals ?? this.ordersStatusTotals,
        recentOrders: recentOrders ?? this.recentOrders,
      );
}

class DashboardNotifier extends StateNotifier<DashboardState> {
  DashboardNotifier(this._repo) : super(DashboardState());
  final AdminRepository _repo;

  void setRange({String? from, String? to, String? g}) {
    state = state.copyWith(from: from ?? state.from, to: to ?? state.to, g: g ?? state.g);
  }

  Future<void> fetchAll() async {
    state = state.copyWith(loading: true);
    var from = state.from;
    var to = state.to;
    // Default: últimos 30 días si no hay rango definido
    if (from == null || to == null) {
      final now = DateTime.now();
      final start = now.subtract(const Duration(days: 30));
      from = _fmt(start);
      to = _fmt(now);
      state = state.copyWith(from: from, to: to);
    }
    final g = state.g;
    try {
      final d = await _repo.metricsDashboard(from: from, to: to, g: g);
      state = state.copyWith(
        loading: false,
        summary: d['summary'] as Map<String, dynamic>?,
        timeseries: (d['timeseries'] as List<Map<String, dynamic>>?) ?? const [],
        usersSeries: (d['users'] as List<Map<String, dynamic>>?) ?? const [],
        topProducts: (d['topProducts'] as List<Map<String, dynamic>>?) ?? const [],
        categories: (d['categories'] as List<Map<String, dynamic>>?) ?? const [],
        ordersStatus: (d['ordersStatusBreakdown'] as List<Map<String, dynamic>>?) ?? const [],
        ordersStatusTotals: d['ordersStatusTotals'] as Map<String, dynamic>?,
        recentOrders: (d['recentOrders'] as List<Map<String, dynamic>>?) ?? const [],
      );
      return;
    } catch (_) {
      // Fallback calls
    }
    Map<String, dynamic>? s;
    List<Map<String, dynamic>> ts = const [], us = const [], tp = const [], cat = const [], os = const [];
    Map<String, dynamic>? osTotals;
    List<Map<String, dynamic>> recent = const [];
    try { s = await _repo.metricsSummary(from: from, to: to, g: g); } catch (_) {}
    try { ts = await _repo.metricsTimeseries(from: from, to: to, g: g); } catch (_) {}
    try { us = await _repo.metricsUsersSeries(from: from, to: to, g: g); } catch (_) {}
    try { tp = await _repo.metricsTopProducts(from: from, to: to, g: g, limit: 10); } catch (_) {}
    try { cat = await _repo.metricsCategories(from: from, to: to, g: g); } catch (_) {}
    try { os = await _repo.metricsOrdersStatus(from: from, to: to, g: g); } catch (_) {}
    try { osTotals = await _repo.metricsOrdersStatusTotals(from: from, to: to, g: g); } catch (_) {}
    try { recent = await _repo.metricsRecentOrders(from: from, to: to, g: g, limit: 8); } catch (_) {}
    state = state.copyWith(
      loading: false,
      summary: s,
      timeseries: ts,
      usersSeries: us,
      topProducts: tp,
      categories: cat,
      ordersStatus: os,
      ordersStatusTotals: osTotals,
      recentOrders: recent,
    );
  }
}

final adminDashboardProvider = StateNotifierProvider<DashboardNotifier, DashboardState>((ref) {
  return DashboardNotifier(ref.read(adminRepoProvider));
});

String _fmt(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

// -------- Orders state --------
class OrdersListState {
  final List<OrderRow> items;
  final int page;
  final int totalPages;
  final String q;
  final String status; // PENDING|PAID|SHIPPED|COMPLETED|CANCELED|ALL
  final bool loading;
  OrdersListState({
    this.items = const [],
    this.page = 1,
    this.totalPages = 1,
    this.q = '',
    this.status = 'PENDING',
    this.loading = false,
  });
  OrdersListState copyWith({List<OrderRow>? items, int? page, int? totalPages, String? q, String? status, bool? loading}) =>
      OrdersListState(items: items ?? this.items, page: page ?? this.page, totalPages: totalPages ?? this.totalPages, q: q ?? this.q, status: status ?? this.status, loading: loading ?? this.loading);
}

class OrdersListNotifier extends StateNotifier<OrdersListState> {
  OrdersListNotifier(this._repo) : super(OrdersListState());
  final AdminRepository _repo;

  void setQuery(String q) => state = state.copyWith(q: q);
  void setStatus(String s) => state = state.copyWith(status: s);

  Future<void> load({int page = 1}) async {
    state = state.copyWith(loading: true);
    final res = await _repo.fetchOrders(page: page, per: 20, q: state.q.isNotEmpty ? state.q : null, status: state.status);
    state = state.copyWith(items: res.items, page: res.page, totalPages: res.totalPages, loading: false);
  }
}

final adminOrdersProvider = StateNotifierProvider<OrdersListNotifier, OrdersListState>((ref) => OrdersListNotifier(ref.read(adminRepoProvider)));

class OrderDetailsState {
  final OrderDetails? order;
  final bool loading;
  final String? error;
  OrderDetailsState({this.order, this.loading = false, this.error});
  OrderDetailsState copyWith({OrderDetails? order, bool? loading, String? error}) => OrderDetailsState(order: order ?? this.order, loading: loading ?? this.loading, error: error);
}

class OrderDetailsNotifier extends StateNotifier<OrderDetailsState> {
  OrderDetailsNotifier(this._repo) : super(OrderDetailsState());
  final AdminRepository _repo;

  Future<void> fetch(String id) async {
    state = state.copyWith(loading: true, error: null);
    try {
      final o = await _repo.fetchOrder(id);
      state = state.copyWith(order: o, loading: false);
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
    }
  }

  Future<bool> updateStatus(String id, String status) async {
    state = state.copyWith(loading: true);
    try {
      final o = await _repo.updateOrderStatus(id, status);
      state = state.copyWith(order: o, loading: false);
      return true;
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
      return false;
    }
  }
}

final adminOrderDetailsProvider = StateNotifierProvider<OrderDetailsNotifier, OrderDetailsState>((ref) => OrderDetailsNotifier(ref.read(adminRepoProvider)));

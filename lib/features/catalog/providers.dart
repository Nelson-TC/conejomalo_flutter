import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'repository.dart';
import 'models.dart';

// Repos
final catalogRepositoryProvider = Provider((ref) => CatalogRepository());

// List paginada server-side (sin query/categoría)
class ProductListState {
  final List<Product> items;
  final int page;
  final int totalPages;
  final bool loading;
  final String? error;

  ProductListState({
    required this.items,
    required this.page,
    required this.totalPages,
    required this.loading,
    this.error,
  });

  factory ProductListState.initial() => ProductListState(
        items: const [],
        page: 0,
        totalPages: 0,
        loading: false,
      );

  bool get endReached => page >= totalPages && totalPages > 0;

  ProductListState copyWith({
    List<Product>? items,
    int? page,
    int? totalPages,
    bool? loading,
    String? error,
  }) =>
      ProductListState(
        items: items ?? this.items,
        page: page ?? this.page,
        totalPages: totalPages ?? this.totalPages,
        loading: loading ?? this.loading,
        error: error,
      );
}

class ProductListNotifier extends StateNotifier<ProductListState> {
  ProductListNotifier(this._repo) : super(ProductListState.initial());
  final CatalogRepository _repo;
  static const _per = 24;

  Future<void> loadInitial() async {
    if (state.loading || state.items.isNotEmpty) return;
    state = state.copyWith(loading: true, error: null);
    try {
      final res = await _repo.list(page: 1, per: _per);
      state = state.copyWith(
        items: res.items,
        page: res.page,
        totalPages: res.totalPages,
        loading: false,
      );
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
    }
  }

  Future<void> loadMore() async {
    if (state.loading || state.endReached) return;
    state = state.copyWith(loading: true, error: null);
    try {
      final nextPage = state.page + 1;
      final res = await _repo.list(page: nextPage, per: _per);
      // merge preserving order and deduplicate by id
      final merged = <Product>[];
      final seen = <String>{};
      for (final p in state.items) {
        if (seen.add(p.id)) merged.add(p);
      }
      for (final p in res.items) {
        if (seen.add(p.id)) merged.add(p);
      }
      state = state.copyWith(
        items: merged,
        page: res.page,
        totalPages: res.totalPages,
        loading: false,
      );
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
    }
  }
}

final productListProvider = StateNotifierProvider<ProductListNotifier, ProductListState>((ref) {
  return ProductListNotifier(ref.read(catalogRepositoryProvider));
});

// Búsqueda paginada server-side con debounce
class SearchState {
  final String query;
  final String? category;
  final String? sort; // 'new' | 'price_asc' | 'price_desc' | 'name'
  final List<Product> items;
  final int page;
  final int totalPages;
  final bool loading;
  final String? error;
  final bool hasMore;

  SearchState({
    required this.query,
    required this.category,
    required this.sort,
    required this.items,
    required this.page,
    required this.totalPages,
    required this.loading,
    required this.hasMore,
    this.error,
  });

  factory SearchState.initial() => SearchState(
    query: '',
    category: null,
        sort: null,
        items: const [],
        page: 0,
        totalPages: 0,
        loading: false,
        hasMore: false,
      );

  SearchState copyWith({
    String? query,
    String? category,
    String? sort,
    List<Product>? items,
    int? page,
    int? totalPages,
    bool? loading,
    bool? hasMore,
    String? error,
  }) =>
      SearchState(
        query: query ?? this.query,
        category: category ?? this.category,
        sort: sort ?? this.sort,
        items: items ?? this.items,
        page: page ?? this.page,
        totalPages: totalPages ?? this.totalPages,
        loading: loading ?? this.loading,
        hasMore: hasMore ?? this.hasMore,
        error: error,
      );
}

class SearchNotifier extends StateNotifier<SearchState> {
  SearchNotifier(this._repo) : super(SearchState.initial());
  final CatalogRepository _repo;
  Timer? _debounce;
  static const _per = 24;

  /// Limpia únicamente la query y los resultados, preservando filtros como categoría y sort.
  void clearQueryPreserveFilters() {
    _debounce?.cancel();
    state = state.copyWith(
      query: '',
      items: const [],
      page: 0,
      totalPages: 0,
      hasMore: false,
      loading: false,
      error: null,
    );
  }

  void updateQuery(String q) {
    _debounce?.cancel();
    state = state.copyWith(query: q);
    if (q.trim().length < 2) {
      // Si la query es corta, limpiar resultados pero mantener filtros activos
      state = state.copyWith(
        items: const [],
        page: 0,
        totalPages: 0,
        hasMore: false,
        loading: false,
        error: null,
      );
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 350), () {
      fetch(page: 1, reset: true);
    });
  }

  void setCategory(String? cat) {
    state = state.copyWith(category: cat);
    final hasQuery = state.query.trim().length >= 2;
    final hasCategory = cat != null && cat.isNotEmpty;
    if (hasQuery || hasCategory) {
      fetch(page: 1, reset: true);
    } else {
      // limpiar resultados si no hay filtros activos
      state = SearchState.initial();
    }
  }

  void setSort(String? sort) {
    state = state.copyWith(sort: sort);
    final hasQuery = state.query.trim().length >= 2;
    final hasCategory = (state.category?.isNotEmpty ?? false);
    if (hasQuery || hasCategory) {
      fetch(page: 1, reset: true);
    }
  }

  Future<void> fetch({int page = 1, bool reset = false}) async {
    if (state.loading) return;
    state = state.copyWith(loading: true, error: null);
    try {
  final res = await _repo.search(query: state.query, page: page, per: _per, category: state.category, sort: state.sort);
      List<Product> newItems;
      if (reset) {
        newItems = res.items;
      } else {
        // merge preserving order and deduplicate by id
        final merged = <Product>[];
        final seen = <String>{};
        for (final p in state.items) {
          if (seen.add(p.id)) merged.add(p);
        }
        for (final p in res.items) {
          if (seen.add(p.id)) merged.add(p);
        }
        newItems = merged;
      }
      state = state.copyWith(
        items: newItems,
        page: res.page,
        totalPages: res.totalPages,
        loading: false,
        hasMore: res.page < res.totalPages,
      );
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
    }
  }

  Future<void> loadMore() async {
    if (!state.hasMore || state.loading) return;
    await fetch(page: state.page + 1);
  }
}

final searchProvider = StateNotifierProvider<SearchNotifier, SearchState>((ref) {
  return SearchNotifier(ref.read(catalogRepositoryProvider));
});

// Quick search (autosuggest) state
class QuickSearchState {
  final String query;
  final List<Product> items;
  final bool loading;
  final String? error;
  final bool hasMore;

  QuickSearchState({
    required this.query,
    required this.items,
    required this.loading,
    required this.hasMore,
    this.error,
  });

  factory QuickSearchState.initial() => QuickSearchState(
        query: '',
        items: const [],
        loading: false,
        hasMore: false,
      );

  QuickSearchState copyWith({
    String? query,
    List<Product>? items,
    bool? loading,
    bool? hasMore,
    String? error,
  }) =>
      QuickSearchState(
        query: query ?? this.query,
        items: items ?? this.items,
        loading: loading ?? this.loading,
        hasMore: hasMore ?? this.hasMore,
        error: error,
      );
}

class QuickSearchNotifier extends StateNotifier<QuickSearchState> {
  QuickSearchNotifier(this._repo) : super(QuickSearchState.initial());
  final CatalogRepository _repo;
  Timer? _debounce;
  static const _per = 6;

  void updateQuery(String q) {
    _debounce?.cancel();
    state = state.copyWith(query: q);
    if (q.trim().length < 2) {
      state = QuickSearchState.initial().copyWith(query: q);
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 250), () async {
      state = state.copyWith(loading: true, error: null);
      try {
        final res = await _repo.search(query: q, page: 1, per: _per, category: null, sort: 'name');
        state = state.copyWith(
          items: res.items,
          loading: false,
          hasMore: res.totalPages > 1,
        );
      } catch (e) {
        state = state.copyWith(loading: false, error: e.toString());
      }
    });
  }
}

final quickSearchProvider = StateNotifierProvider<QuickSearchNotifier, QuickSearchState>((ref) {
  return QuickSearchNotifier(ref.read(catalogRepositoryProvider));
});

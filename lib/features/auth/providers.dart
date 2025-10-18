import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'repository.dart';
import 'models.dart';

final authRepositoryProvider = Provider((ref) => AuthRepository());

class AuthState {
  final Session? session;
  final bool loading;
  final String? error;
  const AuthState({this.session, this.loading = false, this.error});
  AuthState copyWith({Session? session, bool? loading, String? error}) =>
      AuthState(session: session ?? this.session, loading: loading ?? this.loading, error: error);
  factory AuthState.initial() => const AuthState();
  bool get isAuthenticated => session != null;
}

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier(this._repo) : super(AuthState.initial());
  final AuthRepository _repo;

  Future<void> checkSession() async {
    try {
      final s = await _repo.me();
      state = state.copyWith(session: s, loading: false, error: null);
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<bool> login(String email, String password) async {
    state = state.copyWith(loading: true, error: null);
    try {
      await _repo.login(email: email, password: password);
      final s = await _repo.me();
      state = state.copyWith(session: s, loading: false);
      return state.session != null;
    } catch (e) {
      // Mostrar un mensaje amigable en caso de credenciales inválidas o fallo de login
      state = state.copyWith(
        loading: false,
        error: 'Credenciales incorrectas, revisa los datos y vuelve a intentarlo',
      );
      return false;
    }
  }

  Future<bool> register(String name, String email, String password) async {
    state = state.copyWith(loading: true, error: null);
    try {
      await _repo.register(name: name, email: email, password: password);
      final s = await _repo.me();
      state = state.copyWith(session: s, loading: false);
      return state.session != null;
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
      return false;
    }
  }

  Future<void> logout() async {
    state = state.copyWith(loading: true, error: null);
    try {
      await _repo.logout();
    } catch (_) {}
    state = const AuthState();
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref.read(authRepositoryProvider));
});

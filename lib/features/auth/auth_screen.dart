import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../widgets/app_scaffold.dart';
import 'providers.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});
  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _isLogin = true;
  bool _obscure = true;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = ref.read(authProvider.notifier);
    final ok = _isLogin
        ? await auth.login(_email.text.trim(), _password.text)
        : await auth.register(_name.text.trim(), _email.text.trim(), _password.text);
    if (!mounted) return;
    if (ok) {
      context.go('/account');
    } else {
      final err = ref.read(authProvider).error ?? 'Error desconocido';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(authProvider);
    // Leer modo desde query param para permitir botones de AppBar: /auth?mode=login|register
    final mode = GoRouterState.of(context).uri.queryParameters['mode'];
    if (mode == 'login' && !_isLogin) _isLogin = true;
    if (mode == 'register' && _isLogin) _isLogin = false;

    final titleText = _isLogin ? 'Iniciar sesión' : 'Crear cuenta';
    final subtitleText = _isLogin ? 'Accede a tu cuenta para continuar.' : 'Regístrate para empezar a comprar.';

    return AppScaffold(
      title: titleText,
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 6),
              Text(titleText, style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(subtitleText, textAlign: TextAlign.center, style: const TextStyle(color: Colors.black54)),
              const SizedBox(height: 14),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Card(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (!_isLogin) ...[
                              const Text('Nombre', style: TextStyle(fontWeight: FontWeight.w700)),
                              const SizedBox(height: 6),
                              TextFormField(
                                controller: _name,
                                decoration: const InputDecoration(
                                  hintText: 'Tu nombre',
                                  hintStyle: TextStyle(color: Colors.black38),
                                ),
                                validator: (v) => (v == null || v.isEmpty) ? 'Requerido' : null,
                              ),
                              const SizedBox(height: 12),
                            ],
                            const Text('Email', style: TextStyle(fontWeight: FontWeight.w700)),
                            const SizedBox(height: 6),
                            TextFormField(
                              controller: _email,
                              decoration: const InputDecoration(
                                hintText: 'tu@correo.com',
                                hintStyle: TextStyle(color: Colors.black38),
                              ),
                              validator: (v) => (v == null || !v.contains('@')) ? 'Email inválido' : null,
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: const [
                                Expanded(child: Text('Contraseña', style: TextStyle(fontWeight: FontWeight.w700))),
                                Text('Mínimo 8 caracteres', style: TextStyle(color: Colors.black54, fontSize: 12)),
                              ],
                            ),
                            const SizedBox(height: 6),
                            TextFormField(
                              controller: _password,
                              decoration: InputDecoration(
                                hintText: '••••••••',
                                hintStyle: const TextStyle(color: Colors.black38),
                                suffixIcon: IconButton(
                                  icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                                  onPressed: () => setState(() => _obscure = !_obscure),
                                ),
                              ),
                              obscureText: _obscure,
                              validator: (v) => (v == null || v.length < 6) ? 'Mínimo 6 caracteres' : null,
                            ),
                            const SizedBox(height: 18),
                            SizedBox(
                              height: 46,
                              child: ElevatedButton(
                                onPressed: state.loading ? null : _submit,
                                child: state.loading
                                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                                    : Text(_isLogin ? 'Ingresar' : 'Crear cuenta'),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Center(
                              child: Wrap(
                                alignment: WrapAlignment.center,
                                children: [
                                  Text(_isLogin ? '¿No tienes cuenta? ' : '¿Ya tienes cuenta? '),
                                  InkWell(
                                    onTap: () {
                                      if (_isLogin) {
                                        context.go('/auth?mode=register');
                                      } else {
                                        context.go('/auth?mode=login');
                                      }
                                    },
                                    child: Text(
                                      _isLogin ? 'Crear una' : 'Iniciar sesión',
                                      style: const TextStyle(color: Colors.orangeAccent),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _isLogin
                                  ? 'Protegemos tus credenciales con cifrado. Nunca compartas tu contraseña.'
                                  : 'Al crear la cuenta aceptas nuestras políticas. Protegemos tu privacidad.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Colors.black54, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(authProvider);
    final s = state.session;
    return AppScaffold(
      title: 'Mi cuenta',
      body: s == null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('No has iniciado sesión'),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () => context.go('/auth?mode=login'),
                    child: const Text('Iniciar sesión'),
                  ),
                ],
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 20),
              children: [
                // Título y subtítulo
                Text('Mi cuenta', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                RichText(
                  text: TextSpan(
                    style: Theme.of(context).textTheme.bodyMedium,
                    children: [
                      const TextSpan(text: 'Sesión iniciada como '),
                      TextSpan(text: s.email, style: const TextStyle(fontWeight: FontWeight.w700)),
                      TextSpan(text: ' (rol ${s.role}).', style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(.6))),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Enlace a listado de pedidos
                _SectionHeader(title: 'Mis pedidos'),
                Card(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: const EdgeInsets.all(14.0),
                    child: Row(
                      children: [
                        const Icon(Icons.receipt_long, size: 28),
                        const SizedBox(width: 12),
                        const Expanded(child: Text('Revisa el historial y estado de tus pedidos.')),
                        const SizedBox(width: 12),
                        ElevatedButton.icon(
                          onPressed: () => context.go('/account/orders'),
                          icon: const Icon(Icons.list_alt),
                          label: const Text('Ver mis pedidos'),
                        )
                      ],
                    ),
                  ),
                ),

                // (Se removieron las métricas de pedidos a solicitud del usuario)

                const SizedBox(height: 12),
                // Acceso rápido a Admin (solo para usuarios con permiso)
                if (s.isAdmin)
                  Card(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: Padding(
                      padding: const EdgeInsets.all(14.0),
                      child: Row(
                        children: [
                          const Icon(Icons.admin_panel_settings, size: 28),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Panel de administración', style: TextStyle(fontWeight: FontWeight.w700)),
                                const SizedBox(height: 4),
                                Text(
                                  'Gestiona productos, pedidos, usuarios y más.',
                                  style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(.6)),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          ElevatedButton.icon(
                            onPressed: () => context.go('/admin'),
                            icon: const Icon(Icons.open_in_new),
                            label: const Text('Abrir'),
                          ),
                        ],
                      ),
                    ),
                  ),

                const SizedBox(height: 8),
                // Perfil + cerrar sesión
                Card(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: const EdgeInsets.all(14.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(child: Text(s.email.isNotEmpty ? s.email[0].toUpperCase() : 'U')),
                            const SizedBox(width: 10),
                            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(s.email, style: const TextStyle(fontWeight: FontWeight.w700)),
                              Text(s.role, style: const TextStyle(color: Colors.black54, fontSize: 12)),
                            ])
                          ],
                        ),
                        const SizedBox(height: 10),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, foregroundColor: Colors.white),
                          onPressed: () => ref.read(authProvider.notifier).logout(),
                          child: const Text('Cerrar sesión'),
                        ),
                        const Divider(height: 24),
                        const Text('Privacidad:', style: TextStyle(fontWeight: FontWeight.w700)),
                        const Text('Nunca compartimos tu correo.', style: TextStyle(color: Colors.black54)),
                        const SizedBox(height: 6),
                        const Text('Soporte:', style: TextStyle(fontWeight: FontWeight.w700)),
                        TextButton(onPressed: () {}, child: const Text('Contacto')),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 12),
                // Ayuda
                Card(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: const EdgeInsets.all(14.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('¿Necesitas ayuda?', style: TextStyle(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 6),
                        const Text(
                          'Visita la sección de contacto para soporte o preguntas sobre tus pedidos recientes.',
                          style: TextStyle(color: Colors.black54),
                        ),
                        const SizedBox(height: 8),
                        ElevatedButton(
                          onPressed: () {},
                          style: ElevatedButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.secondary, foregroundColor: Colors.black),
                          child: const Text('Contacto'),
                        )
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});
  final String title;
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        const Spacer(),
        Container(
          width: 20,
          height: 20,
          decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.black12),
          child: const Icon(Icons.help_outline, size: 14, color: Colors.black54),
        ),
      ],
    );
  }
}

// (Se removió _OrderRow; ahora se usa una pantalla dedicada para el historial de pedidos.)

// (Se eliminaron _StatsRow y _StatCard al ya no mostrarse métricas en la cuenta)

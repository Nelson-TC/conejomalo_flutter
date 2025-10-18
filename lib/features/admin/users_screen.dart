import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'admin_scaffold.dart';
import 'package:intl/intl.dart';
import 'providers.dart';

class AdminUsersScreen extends ConsumerStatefulWidget {
  const AdminUsersScreen({super.key});
  @override
  ConsumerState<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends ConsumerState<AdminUsersScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(adminUsersCrudProvider.notifier).load());
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(adminUsersCrudProvider);
    final notifier = ref.read(adminUsersCrudProvider.notifier);
    final df = DateFormat('dd/M/yyyy');

    return AdminScaffold(
      title: 'Usuarios',
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Text('Administración básica de cuentas.', style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, c) {
              final narrow = c.maxWidth < 600;
              if (narrow) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ElevatedButton(
                      onPressed: notifier.canUpdate
                          ? () async {
                              final ok = await showDialog<bool>(context: context, builder: (_) => const _UserDialog());
                              if (ok == true) notifier.load();
                            }
                          : null,
                      child: const Text('Nuevo'),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Buscar usuario…'),
                            onChanged: (v) => notifier.setQuery(v),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton.icon(
                          onPressed: notifier.canRead ? () => notifier.load() : null,
                          icon: const Icon(Icons.search),
                          label: const Text('Aplicar'),
                        ),
                      ],
                    ),
                  ],
                );
              }
              return Row(
                children: [
                  ElevatedButton(
                    onPressed: notifier.canUpdate
                        ? () async {
                            final ok = await showDialog<bool>(context: context, builder: (_) => const _UserDialog());
                            if (ok == true) notifier.load();
                          }
                        : null,
                    child: const Text('Nuevo'),
                  ),
                  const Spacer(),
                  SizedBox(
                    width: 320,
                    child: TextField(
                      decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Buscar usuario…'),
                      onChanged: (v) => notifier.setQuery(v),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: notifier.canRead ? () => notifier.load() : null,
                    icon: const Icon(Icons.search),
                    label: const Text('Aplicar'),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          if (state.loading) const LinearProgressIndicator(minHeight: 2),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 720),
              child: DataTable(
              columns: const [
                DataColumn(label: Text('Email')),
                DataColumn(label: Text('Nombre')),
                DataColumn(label: Text('Roles')),
                DataColumn(label: Text('Creado')),
                DataColumn(label: Text('Acciones')),
              ],
              rows: state.items
                  .map((u) => DataRow(cells: [
                        DataCell(Text(u.email)),
                        DataCell(Text(u.name.isNotEmpty ? u.name : '—')),
                        DataCell(Wrap(spacing: 6, children: (u.roles.isNotEmpty ? u.roles : [u.role]).map((r) => _RoleChip(role: r)).toList())),
                        DataCell(Text(u.createdAt == null || u.createdAt!.isEmpty ? '—' : df.format(DateTime.tryParse(u.createdAt!) ?? DateTime(1970)))),
                        DataCell(Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit),
                              onPressed: notifier.canUpdate
                                  ? () async {
                                      final ok = await showDialog<bool>(
                                        context: context,
                                        builder: (_) => _UserDialog(userId: u.id, initialEmail: u.email, initialName: u.name, initialRoles: u.roles.isNotEmpty ? u.roles : [u.role]),
                                      );
                                      if (ok == true) notifier.load();
                                    }
                                  : null,
                            ),
                          ],
                        )),
                      ]))
                  .toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoleChip extends StatelessWidget {
  const _RoleChip({required this.role});
  final String role;
  @override
  Widget build(BuildContext context) {
    final r = role.isEmpty ? 'user' : role.toLowerCase();
    final color = r == 'admin' ? Colors.purple : Colors.blueGrey;
    return Chip(label: Text(r.toUpperCase(), style: const TextStyle(color: Colors.white)), backgroundColor: color);
  }
}

class _UserDialog extends ConsumerStatefulWidget {
  const _UserDialog({this.userId, this.initialEmail, this.initialName, this.initialRoles});
  final String? userId;
  final String? initialEmail;
  final String? initialName;
  final List<String>? initialRoles;
  @override
  ConsumerState<_UserDialog> createState() => _UserDialogState();
}

class _UserDialogState extends ConsumerState<_UserDialog> {
  final _form = GlobalKey<FormState>();
  late TextEditingController _email;
  late TextEditingController _name;
  late TextEditingController _password;
  final Set<String> _selected = {};

  @override
  void initState() {
    super.initState();
    _email = TextEditingController(text: widget.initialEmail ?? '');
    _name = TextEditingController(text: widget.initialName ?? '');
    _password = TextEditingController();
    if (widget.initialRoles != null) _selected.addAll(widget.initialRoles!);
  }

  @override
  void dispose() {
    _email.dispose();
    _name.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.userId != null;
    final rolesAsync = ref.watch(adminRolesProvider);
    return AlertDialog(
      title: Text(isEdit ? 'Editar usuario' : 'Nuevo usuario'),
      content: Form(
        key: _form,
        child: SizedBox(
          width: 420,
          child: rolesAsync.when(
            data: (roles) {
              final roleNames = roles.map((r) => r.name.toString()).where((s) => s.isNotEmpty).toSet().toList()..sort();
              // validar que selección exista
              _selected.removeWhere((s) => !roleNames.contains(s));
              return SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextFormField(
                      controller: _email,
                      decoration: const InputDecoration(labelText: 'Email *'),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Requerido' : null,
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _name,
                      decoration: const InputDecoration(labelText: 'Nombre'),
                    ),
                    const SizedBox(height: 8),
                    const Text('Roles'),
                    Container(
                      decoration: BoxDecoration(border: Border.all(color: Colors.black12), borderRadius: BorderRadius.circular(6)),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Column(
                        children: [
                          for (final r in roleNames)
                            CheckboxListTile(
                              dense: true,
                              title: Text(r),
                              value: _selected.contains(r),
                              onChanged: (v) {
                                setState(() {
                                  if (v == true) {
                                    _selected.add(r);
                                  } else {
                                    _selected.remove(r);
                                  }
                                });
                              },
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text('Selecciona uno o más roles para este usuario.', style: TextStyle(color: Colors.black54)),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _password,
                      decoration: InputDecoration(labelText: isEdit ? 'Contraseña (dejar vacío para no cambiar)' : 'Contraseña *'),
                      obscureText: true,
                      validator: (v) {
                        if (!isEdit && (v == null || v.isEmpty)) return 'Requerido';
                        return null;
                      },
                    ),
                  ],
                ),
              );
            },
            loading: () => const SizedBox(width: 420, height: 120, child: Center(child: CircularProgressIndicator(strokeWidth: 2))),
            error: (e, __) => Text('Error: $e'),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
        FilledButton(
          onPressed: () async {
            if (!_form.currentState!.validate()) return;
            final repo = ref.read(adminRepoProvider);
            final roles = _selected.toList();
            bool ok = false;
            if (isEdit) {
              ok = await (() async {
                try {
                  await repo.updateUser(
                    widget.userId!,
                    email: _email.text.trim(),
                    name: _name.text.trim(),
                    roles: roles,
                    password: _password.text.trim().isEmpty ? null : _password.text.trim(),
                  );
                  return true;
                } catch (_) {
                  return false;
                }
              })();
            } else {
              ok = await (() async {
                try {
                  await repo.createUser(
                    email: _email.text.trim(),
                    name: _name.text.trim().isEmpty ? null : _name.text.trim(),
                    roles: roles,
                    password: _password.text.trim(),
                  );
                  return true;
                } catch (_) {
                  return false;
                }
              })();
            }
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ok ? (isEdit ? 'Usuario actualizado' : 'Usuario creado') : 'No se pudo guardar el usuario')));
            if (ok) Navigator.pop(context, true);
          },
          child: Text(widget.userId != null ? 'Guardar cambios' : 'Crear usuario'),
        ),
      ],
    );
  }
}

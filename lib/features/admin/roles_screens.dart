import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'providers.dart';
import 'admin_scaffold.dart';

class AdminRolesScreen extends ConsumerStatefulWidget {
  const AdminRolesScreen({super.key});
  @override
  ConsumerState<AdminRolesScreen> createState() => _AdminRolesScreenState();
}

class _AdminRolesScreenState extends ConsumerState<AdminRolesScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(adminRolesCrudProvider.notifier).load());
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(adminRolesCrudProvider);
    final notifier = ref.read(adminRolesCrudProvider.notifier);

    return AdminScaffold(
      title: 'Roles',
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Text('Gestiona roles y sus permisos.', style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 8),
          LayoutBuilder(builder: (context, c) {
            final narrow = c.maxWidth < 600;
            final newBtn = ElevatedButton.icon(
              onPressed: notifier.canCreate
                  ? () async {
                      final ok = await showDialog<bool>(context: context, builder: (_) => const _RoleDialog());
                      if (ok == true) notifier.load();
                    }
                  : null,
              icon: const Icon(Icons.add),
              label: const Text('Nuevo rol'),
            );
            final search = SizedBox(
              width: narrow ? double.infinity : 320,
              child: TextField(
                decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Buscar rol…'),
                onChanged: (v) => notifier.setQuery(v),
              ),
            );
            final apply = ElevatedButton.icon(onPressed: notifier.canRead ? () => notifier.load() : null, icon: const Icon(Icons.search), label: const Text('Aplicar'));
            return narrow
                ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [newBtn, const SizedBox(height: 8), Row(children: [Expanded(child: search), const SizedBox(width: 8), apply])])
                : Row(children: [newBtn, const Spacer(), search, const SizedBox(width: 8), apply]);
          }),
          const SizedBox(height: 12),
          if (state.loading) const LinearProgressIndicator(minHeight: 2),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 640),
              child: DataTable(
                columns: const [
                  DataColumn(label: Text('Nombre')),
                  DataColumn(label: Text('Label')),
                  DataColumn(label: Text('Usuarios')),
                  DataColumn(label: Text('Acciones')),
                ],
                rows: state.items
                    .map((r) => DataRow(cells: [
                          DataCell(Text(r.name)),
                          DataCell(Text((r.label ?? r.name).toUpperCase())),
                          DataCell(Text('${r.usersCount}')),
                          DataCell(Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit),
                                onPressed: notifier.canUpdate
                                    ? () async {
                                        final ok = await showDialog<bool>(context: context, builder: (_) => _RoleDialog(initialName: r.name, initialLabel: r.label ?? r.name, initialDescription: r.description ?? '', initialPermissions: r.permissions));
                                        if (ok == true) notifier.load();
                                      }
                                    : null,
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline),
                                onPressed: notifier.canDelete
                                    ? () async {
                                        final confirm = await showDialog<bool>(
                                          context: context,
                                          builder: (_) => AlertDialog(
                                            title: const Text('Eliminar rol'),
                                            content: Text('¿Quieres eliminar el rol "${r.name}"? Esta acción no se puede deshacer.'),
                                            actions: [
                                              TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
                                              FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Eliminar')),
                                            ],
                                          ),
                                        );
                                        if (confirm == true) {
                                          final ok = await notifier.remove(r.name);
                                          if (!mounted) return;
                                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ok ? 'Rol eliminado' : 'No se pudo eliminar')));
                                        }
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

class _RoleDialog extends ConsumerStatefulWidget {
  const _RoleDialog({this.initialName, this.initialLabel, this.initialDescription, this.initialPermissions = const []});
  final String? initialName;
  final String? initialLabel;
  final String? initialDescription;
  final List<String> initialPermissions;
  @override
  ConsumerState<_RoleDialog> createState() => _RoleDialogState();
}

class _RoleDialogState extends ConsumerState<_RoleDialog> {
  final _form = GlobalKey<FormState>();
  late TextEditingController _name;
  late TextEditingController _label;
  late TextEditingController _desc;
  late TextEditingController _assign; // email or ID
  final Set<String> _perms = {};

  final _groups = const {
    'ADMIN': ['admin:access'],
    'AUDIT': ['audit:read'],
    'CATEGORY': ['category:create', 'category:delete', 'category:read', 'category:update'],
    'DASHBOARD': ['dashboard:access'],
    'ORDER': ['order:manageStatus', 'order:read'],
    'PRODUCT': ['product:create', 'product:delete', 'product:read', 'product:update'],
    'ROLE': ['role:read', 'role:update'],
    'USER': ['user:create', 'user:delete', 'user:read', 'user:update'],
  };

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.initialName ?? '');
    _label = TextEditingController(text: widget.initialLabel ?? '');
    _desc = TextEditingController(text: widget.initialDescription ?? '');
    _assign = TextEditingController();
    _perms.addAll(widget.initialPermissions);
    // Load assigned users when editing
    if ((widget.initialName ?? '').isNotEmpty) {
      Future.microtask(() => ref.read(adminRolesCrudProvider.notifier).loadAssignedUsers(widget.initialName!));
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _label.dispose();
    _desc.dispose();
    _assign.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = (widget.initialName != null && widget.initialName!.isNotEmpty);
    return AlertDialog(
      title: Text(isEdit ? 'Editar rol' : 'Nuevo Rol'),
      content: Form(
        key: _form,
        child: SizedBox(
          width: 480,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _name,
                  readOnly: isEdit,
                  decoration: InputDecoration(labelText: isEdit ? 'Nombre (solo lectura)' : 'Nombre (machine) *'),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Requerido' : null,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _label,
                  decoration: const InputDecoration(labelText: 'Label'),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Requerido' : null,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _desc,
                  decoration: const InputDecoration(labelText: 'Descripción'),
                  minLines: 1,
                  maxLines: 3,
                ),
                const SizedBox(height: 12),
                const Text('Permisos'),
                const SizedBox(height: 4),
                for (final entry in _groups.entries) ...[
                  Padding(
                    padding: const EdgeInsets.only(top: 6, bottom: 4),
                    child: Text(entry.key, style: const TextStyle(fontWeight: FontWeight.w600)),
                  ),
                  ...entry.value.map((p) => CheckboxListTile(
                        dense: true,
                        title: Text(p),
                        value: _perms.contains(p),
                        onChanged: (v) {
                          setState(() {
                            if (v == true) {
                              _perms.add(p);
                            } else {
                              _perms.remove(p);
                            }
                          });
                        },
                      )),
                ],
                if (isEdit) ...[
                  const SizedBox(height: 12),
                  const Divider(),
                  const SizedBox(height: 8),
                  const Text('Usuarios asignados'),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _assign,
                          decoration: const InputDecoration(hintText: 'Buscar email, nombre o pegar ID'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Consumer(builder: (context, ref, _) {
                        final assigning = ref.watch(adminRolesCrudProvider).assigning;
                        return FilledButton(
                          onPressed: assigning
                              ? null
                              : () async {
                                  final text = _assign.text.trim();
                                  if (text.isEmpty) return;
                                  final notifier = ref.read(adminRolesCrudProvider.notifier);
                                  // naive: decide email vs id by presence of '@'
                                  final ok = await notifier.assignUser(widget.initialName!, email: text.contains('@') ? text : null, userId: text.contains('@') ? null : text);
                                  if (!mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ok ? 'Asignado' : 'No se pudo asignar')));
                                  if (ok) _assign.clear();
                                },
                          child: assigning ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Asignar'),
                        );
                      }),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Consumer(builder: (context, ref, _) {
                    final users = ref.watch(adminRolesCrudProvider).selectedRoleUsers;
                    if (users.isEmpty) {
                      return const Text('No hay usuarios asignados.');
                    }
                    return Column(
                      children: [
                        for (final u in users)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                Expanded(child: Text(u.email.isNotEmpty ? u.email : u.id)),
                                TextButton(
                                  onPressed: () async {
                                    final ok = await ref.read(adminRolesCrudProvider.notifier).unassignUser(widget.initialName!, u.id);
                                    if (!mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ok ? 'Quitado' : 'No se pudo quitar')));
                                  },
                                  child: const Text('Quitar'),
                                )
                              ],
                            ),
                          ),
                      ],
                    );
                  }),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
        FilledButton(
          onPressed: () async {
            if (!_form.currentState!.validate()) return;
            final ok = await (() async {
              try {
                final repo = ref.read(adminRepoProvider);
                if (isEdit) {
                  await repo.updateRole(_name.text.trim(), label: _label.text.trim(), description: _desc.text.trim(), permissions: _perms.toList());
                } else {
                  await repo.createRole(name: _name.text.trim(), label: _label.text.trim(), description: _desc.text.trim().isEmpty ? null : _desc.text.trim(), permissions: _perms.toList());
                }
                return true;
              } catch (_) {
                return false;
              }
            })();
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ok ? (isEdit ? 'Rol actualizado' : 'Rol creado') : 'No se pudo guardar')));
            if (ok) Navigator.pop(context, true);
          },
          child: Text(widget.initialName != null ? 'Guardar cambios' : 'Crear rol'),
        ),
      ],
    );
  }
}

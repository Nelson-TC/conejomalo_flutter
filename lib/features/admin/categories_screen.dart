import 'package:flutter/material.dart';
import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'providers.dart';
import 'admin_scaffold.dart';

class AdminCategoriesScreen extends ConsumerStatefulWidget {
  const AdminCategoriesScreen({super.key});
  @override
  ConsumerState<AdminCategoriesScreen> createState() => _AdminCategoriesScreenState();
}

class _AdminCategoriesScreenState extends ConsumerState<AdminCategoriesScreen> {
  Timer? _debounce;
  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(adminCategoriesCrudProvider.notifier).load());
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(adminCategoriesCrudProvider);
    final notifier = ref.read(adminCategoriesCrudProvider.notifier);
    return AdminScaffold(
      title: 'Categorías',
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Buscar categoría…'),
                  onChanged: (v) {
                    _debounce?.cancel();
                    _debounce = Timer(const Duration(milliseconds: 200), () => notifier.setQuery(v));
                  },
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                onPressed: notifier.canCreate
                    ? () async {
                        final created = await showDialog<bool>(context: context, builder: (_) => const _CategoryDialog());
                        if (created == true) notifier.load();
                      }
                    : null,
                icon: const Icon(Icons.add),
                label: const Text('Nueva'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (state.loading) const LinearProgressIndicator(minHeight: 2),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              columns: const [
                DataColumn(label: Text('Nombre')),
                DataColumn(label: Text('Slug')),
                DataColumn(label: Text('Activa')),
                DataColumn(label: Text('Acciones')),
              ],
              rows: [
                for (final c in state.items)
                  DataRow(cells: [
                    DataCell(Text(c.name)),
                    DataCell(Text(c.slug ?? '—')),
                    DataCell(Icon(c.active ? Icons.check : Icons.close, color: c.active ? Colors.green : Colors.red)),
                    DataCell(Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit),
                          onPressed: notifier.canUpdate
                              ? () async {
                                  final updated = await showDialog<bool>(
                                    context: context,
                                    builder: (_) => _CategoryDialog(
                                      categoryId: c.id,
                                      initialName: c.name,
                                      initialSlug: c.slug,
                                      initialActive: c.active,
                                      initialImageUrl: c.imageUrl,
                                    ),
                                  );
                                  if (updated == true) notifier.load();
                                }
                              : null,
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: notifier.canDelete
                              ? () async {
                                  final ok = await showDialog<bool>(
                                    context: context,
                                    builder: (_) => AlertDialog(
                                      title: const Text('Eliminar categoría'),
                                      content: Text('¿Seguro que deseas eliminar "${c.name}"?'),
                                      actions: [
                                        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
                                        FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Eliminar')),
                                      ],
                                    ),
                                  );
                                  if (ok == true) {
                                    await notifier.remove(c.id);
                                  }
                                }
                              : null,
                        ),
                      ],
                    )),
                  ])
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryDialog extends ConsumerStatefulWidget {
  const _CategoryDialog({this.categoryId, this.initialName, this.initialSlug, this.initialActive, this.initialImageUrl});
  final String? categoryId;
  final String? initialName;
  final String? initialSlug;
  final bool? initialActive;
  final String? initialImageUrl;
  @override
  ConsumerState<_CategoryDialog> createState() => _CategoryDialogState();
}

class _CategoryDialogState extends ConsumerState<_CategoryDialog> {
  final _form = GlobalKey<FormState>();
  late TextEditingController _name;
  late TextEditingController _slug;
  String? _imageUrl;
  bool _active = true;
  bool _uploadingImage = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.initialName ?? '');
    _slug = TextEditingController(text: widget.initialSlug ?? '');
    _imageUrl = widget.initialImageUrl;
    _active = widget.initialActive ?? true;
  }

  @override
  void dispose() {
    _name.dispose();
    _slug.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final notifier = ref.read(adminCategoriesCrudProvider.notifier);
    final isEdit = widget.categoryId != null;
    return AlertDialog(
      title: Text(isEdit ? 'Editar categoría' : 'Nueva categoría'),
      content: Form(
        key: _form,
        child: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Nombre'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Requerido' : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _slug,
                decoration: const InputDecoration(labelText: 'Slug (opcional)'),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: _uploadingImage
                        ? null
                        : () async {
                            final picked = await FilePicker.platform.pickFiles(type: FileType.image, withData: true);
                            final file = picked?.files.first;
                            if (file == null) return;
                            final bytes = file.bytes;
                            if (bytes == null) return;
                            setState(() => _uploadingImage = true);
                            try {
                              final repo = ref.read(adminRepoProvider);
                              final url = await repo.uploadImage(bytes: bytes, filename: file.name, kind: 'category');
                              setState(() => _imageUrl = url);
                            } catch (_) {
                              // noop
                            } finally {
                              if (mounted) setState(() => _uploadingImage = false);
                            }
                          },
                    icon: _uploadingImage
                        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.upload),
                    label: Text(_imageUrl == null || _imageUrl!.isEmpty ? 'Subir imagen' : 'Cambiar imagen'),
                  ),
                  const SizedBox(width: 8),
                  if ((_imageUrl ?? '').isNotEmpty)
                    TextButton.icon(
                      onPressed: () => setState(() => _imageUrl = null),
                      icon: const Icon(Icons.clear),
                      label: const Text('Quitar'),
                    ),
                ],
              ),
              if ((_imageUrl ?? '').isNotEmpty) ...[
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Image.network(
                      _imageUrl!,
                      height: 64,
                      width: 64,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        height: 64,
                        width: 64,
                        color: Colors.grey.shade200,
                        alignment: Alignment.center,
                        child: const Icon(Icons.broken_image),
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Activa'),
                value: _active,
                onChanged: (v) => setState(() => _active = v),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
        FilledButton(
          onPressed: () async {
            if (!_form.currentState!.validate()) return;
            final ok = widget.categoryId == null
         ? await notifier.create(name: _name.text.trim(), active: _active, slug: _slug.text.trim().isEmpty ? null : _slug.text.trim(), imageUrl: (_imageUrl ?? '').trim().isEmpty ? null : _imageUrl!.trim())
                : await notifier.update(
                    widget.categoryId!,
                    name: _name.text.trim(),
                    active: _active,
                    slug: _slug.text.trim(),
                    imageUrl: ((_imageUrl ?? '').trim().isEmpty ? null : _imageUrl!.trim()),
                  );
            if (ok) {
              if (!mounted) return;
              Navigator.pop(context, true);
            }
          },
          child: Text(widget.categoryId == null ? 'Crear' : 'Guardar'),
        ),
      ],
    );
  }
}

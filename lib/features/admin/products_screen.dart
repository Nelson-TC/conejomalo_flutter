import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'admin_scaffold.dart';
import 'providers.dart';
import '../catalog/models.dart' as catalog;

class AdminProductsScreen extends ConsumerWidget {
  const AdminProductsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(adminProductsProvider);
    final perms = ref.watch(adminProductPermissionsProvider);
    return AdminScaffold(
      title: 'Productos',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: LayoutBuilder(builder: (context, c) {
                final narrow = c.maxWidth < 640;
                final notifier = ref.read(adminProductsProvider.notifier);
                final newButton = ElevatedButton.icon(
                  onPressed: perms.canCreate
                      ? () async {
                          final ok = await showDialog<bool>(context: context, builder: (_) => const _ProductDialog());
                          if (ok == true) notifier.refresh();
                        }
                      : null,
                  icon: const Icon(Icons.add),
                  label: const Text('Nuevo'),
                );
                if (narrow) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Align(alignment: Alignment.centerLeft, child: newButton),
                      const SizedBox(height: 8),
                      TextField(
                        decoration: const InputDecoration(hintText: 'Buscar productos...'),
                        onChanged: (v) => notifier.setQuery(v),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          SizedBox(
                            width: 140,
                            child: DropdownButtonFormField<String>(
                              value: state.active,
                              items: const [
                                DropdownMenuItem(value: 'all', child: Text('Todos')),
                                DropdownMenuItem(value: 'true', child: Text('Activos')),
                                DropdownMenuItem(value: 'false', child: Text('Inactivos')),
                              ],
                              onChanged: (v) {
                                if (v != null) notifier.setActive(v);
                              },
                              decoration: const InputDecoration(isDense: true),
                            ),
                          ),
                          const SizedBox(width: 10),
                          ElevatedButton.icon(
                            onPressed: () => notifier.load(page: 1),
                            icon: const Icon(Icons.search),
                            label: const Text('Aplicar'),
                          ),
                        ],
                      ),
                    ],
                  );
                }
                // Wide layout (desktop/tablet)
                return Row(
                  children: [
                    Expanded(
                      child: TextField(
                        decoration: const InputDecoration(hintText: 'Buscar productos...'),
                        onChanged: (v) => notifier.setQuery(v),
                      ),
                    ),
                    const SizedBox(width: 10),
                    DropdownButton<String>(
                      value: state.active,
                      items: const [
                        DropdownMenuItem(value: 'all', child: Text('Todos')),
                        DropdownMenuItem(value: 'true', child: Text('Activos')),
                        DropdownMenuItem(value: 'false', child: Text('Inactivos')),
                      ],
                      onChanged: (v) {
                        if (v != null) notifier.setActive(v);
                      },
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton.icon(
                      onPressed: () => notifier.load(page: 1),
                      icon: const Icon(Icons.search),
                      label: const Text('Aplicar'),
                    ),
                    const SizedBox(width: 10),
                    newButton,
                  ],
                );
              }),
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: Card(
              child: Column(
                children: [
                  Expanded(
                    child: state.loading
                        ? const Center(child: CircularProgressIndicator())
                        : ListView.separated(
                            itemCount: state.items.length,
                            separatorBuilder: (_, __) => const Divider(height: 1),
                            itemBuilder: (context, i) {
                              final p = state.items[i];
                              return ListTile(
                                title: Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                                subtitle: Text('Q ${p.price.toStringAsFixed(2)} · ${p.category?.name ?? 'Sin categoría'}'),
                                trailing: Wrap(spacing: 6, children: [
                                  IconButton(
                                    icon: const Icon(Icons.edit),
                                    onPressed: perms.canUpdate
                                        ? () async {
                                            final ok = await showDialog<bool>(
                                              context: context,
                                              builder: (_) => _ProductDialog(product: p),
                                            );
                                            if (ok == true) ref.read(adminProductsProvider.notifier).refresh();
                                          }
                                        : null,
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline),
                                    onPressed: perms.canDelete
                                        ? () async {
                                            final confirm = await showDialog<bool>(
                                              context: context,
                                              builder: (_) => AlertDialog(
                                                title: const Text('Eliminar producto'),
                                                content: Text('¿Seguro que deseas eliminar "${p.name}"?'),
                                                actions: [
                                                  TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
                                                  FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Eliminar')),
                                                ],
                                              ),
                                            );
                                            if (confirm == true) {
                                              await ref.read(adminRepoProvider).deleteProduct(p.id);
                                              ref.read(adminProductsProvider.notifier).refresh();
                                            }
                                          }
                                        : null,
                                  ),
                                ]),
                                onTap: null,
                              );
                            },
                          ),
                  ),
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Numeric paginator with ellipsis
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _PgBtn(
                              label: '«',
                              enabled: state.page > 1 && !state.loading,
                              onTap: () => ref.read(adminProductsProvider.notifier).load(page: state.page - 1),
                            ),
                            const SizedBox(width: 6),
                            ..._buildPageButtons(context, ref, state.page, state.totalPages),
                            const SizedBox(width: 6),
                            _PgBtn(
                              label: '»',
                              enabled: state.page < state.totalPages && !state.loading,
                              onTap: () => ref.read(adminProductsProvider.notifier).load(page: state.page + 1),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        // Rows per page selector
                        Wrap(
                          spacing: 10,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            const Text('Filas por página:'),
                            for (final p in const [10, 20, 50, 100])
                              _PgBtn(
                                label: '$p',
                                selected: state.per == p,
                                onTap: () => ref.read(adminProductsProvider.notifier).setPer(p),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProductDialog extends ConsumerStatefulWidget {
  const _ProductDialog({this.product});
  final catalog.Product? product;
  @override
  ConsumerState<_ProductDialog> createState() => _ProductDialogState();
}

class _ProductDialogState extends ConsumerState<_ProductDialog> {
  final _form = GlobalKey<FormState>();
  late TextEditingController _name;
  late TextEditingController _slug;
  late TextEditingController _price;
  String? _imageUrl;
  late TextEditingController _description;
  String? _categoryId;
  bool _active = true;
  bool _uploadingImage = false;

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    _name = TextEditingController(text: p?.name ?? '');
    _slug = TextEditingController(text: p?.slug ?? '');
    _price = TextEditingController(text: ((p?.price) ?? 0).toStringAsFixed(2));
    _imageUrl = p?.imageUrl;
    _description = TextEditingController(text: p?.description ?? '');
    _categoryId = p?.category?.id;
    _active = true; // si hay campo en el modelo en el futuro, mapearlo aquí
  }

  @override
  void dispose() {
    _name.dispose();
    _slug.dispose();
    _price.dispose();
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.product == null ? 'Nuevo producto' : 'Editar producto'),
      content: Form(
        key: _form,
        child: SizedBox(
          width: 520,
          child: SingleChildScrollView(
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
                  decoration: const InputDecoration(labelText: 'Slug'),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Requerido' : null,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _price,
                  decoration: const InputDecoration(labelText: 'Precio'),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  validator: (v) {
                    final d = double.tryParse((v ?? '').replaceAll(',', '.'));
                    if (d == null || d < 0) return 'Precio inválido';
                    return null;
                  },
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
                                final url = await repo.uploadImage(bytes: bytes, filename: file.name, kind: 'product');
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
                      label: Text((_imageUrl ?? '').isEmpty ? 'Subir imagen' : 'Cambiar imagen'),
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
                TextFormField(
                  controller: _description,
                  decoration: const InputDecoration(labelText: 'Descripción (opcional)'),
                  maxLines: 3,
                ),
                const SizedBox(height: 8),
                _CategoryDropdown(initial: _categoryId, onChanged: (v) => setState(() => _categoryId = v)),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Activo'),
                  value: _active,
                  onChanged: (v) => setState(() => _active = v),
                ),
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
            final repo = ref.read(adminRepoProvider);
            final price = double.parse(_price.text.replaceAll(',', '.'));
            if (widget.product == null) {
              await repo.createProduct(
                name: _name.text.trim(),
                slug: _slug.text.trim(),
                price: price,
                description: _description.text.trim().isEmpty ? null : _description.text.trim(),
                imageUrl: (_imageUrl ?? '').trim().isEmpty ? null : _imageUrl!.trim(),
                categoryId: _categoryId,
                active: _active,
              );
            } else {
              await repo.updateProduct(
                widget.product!.id,
                name: _name.text.trim(),
                slug: _slug.text.trim(),
                price: price,
                description: _description.text.trim(),
                imageUrl: ((_imageUrl ?? '').trim().isEmpty ? null : _imageUrl!.trim()),
                categoryId: _categoryId,
                active: _active,
              );
            }
            if (!mounted) return;
            Navigator.pop(context, true);
          },
          child: Text(widget.product == null ? 'Crear' : 'Guardar'),
        ),
      ],
    );
  }
}

class _CategoryDropdown extends ConsumerWidget {
  const _CategoryDropdown({required this.initial, required this.onChanged});
  final String? initial;
  final ValueChanged<String?> onChanged;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(adminCategoriesProvider);
    return async.when(
      data: (page) {
        final items = page.items;
        return DropdownButtonFormField<String>(
          value: initial != null && items.any((e) => e.id == initial) ? initial : null,
          items: [
            const DropdownMenuItem<String>(value: null, child: Text('Sin categoría')),
            for (final c in items) DropdownMenuItem(value: c.id, child: Text(c.name)),
          ],
          onChanged: onChanged,
          decoration: const InputDecoration(labelText: 'Categoría (opcional)'),
        );
      },
      loading: () => const SizedBox(height: 48, child: Center(child: CircularProgressIndicator(strokeWidth: 2))),
      error: (e, __) => Text('Error cargando categorías: $e'),
    );
  }
}

// ---------- Pagination helpers (UI) ----------
List<Widget> _buildPageButtons(BuildContext context, WidgetRef ref, int current, int total) {
  // Builds: 1, 2, …, N with ellipsis near current page
  const int maxButtons = 7; // total visible buttons excluding « »
  if (total <= maxButtons) {
    return [
      for (int i = 1; i <= total; i++) _PgBtn(label: '$i', selected: i == current, onTap: () => ref.read(adminProductsProvider.notifier).load(page: i)),
    ];
  }
  final List<int> pages = [];
  pages.add(1);
  final start = (current - 1).clamp(2, total - 1);
  final window = [for (int i = start - 1; i <= start + 1; i++) i].where((i) => i > 1 && i < total).toSet().toList()..sort();
  pages.addAll(window);
  pages.add(total);

  final widgets = <Widget>[];
  int? prev;
  for (final p in pages) {
    if (prev != null && p - prev > 1) {
      widgets.add(const _PgEllipsis());
    }
    widgets.add(_PgBtn(label: '$p', selected: p == current, onTap: () => ref.read(adminProductsProvider.notifier).load(page: p)));
    widgets.add(const SizedBox(width: 6));
    prev = p;
  }
  if (widgets.isNotEmpty) widgets.removeLast(); // remove last extra spacing
  return widgets;
}

class _PgBtn extends StatelessWidget {
  const _PgBtn({required this.label, this.onTap, this.selected = false, this.enabled = true});
  final String label;
  final VoidCallback? onTap;
  final bool selected;
  final bool enabled;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bg = selected ? scheme.primary : Colors.white;
    final fg = selected ? Colors.white : scheme.onSurface;
    return InkWell(
      onTap: (enabled && !selected && onTap != null) ? onTap : null,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: enabled ? bg : Colors.grey.shade200,
          border: Border.all(color: scheme.outlineVariant),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(label, style: TextStyle(color: enabled ? fg : Colors.black38, fontWeight: FontWeight.w600, fontSize: 12)),
      ),
    );
  }
}

class _PgEllipsis extends StatelessWidget {
  const _PgEllipsis();
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(border: Border.all(color: scheme.outlineVariant), borderRadius: BorderRadius.circular(6), color: Colors.white),
      child: const Text('…', style: TextStyle(fontWeight: FontWeight.w600)),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'admin_scaffold.dart';
import 'providers.dart';
import 'repository.dart';

class AdminAuditScreen extends ConsumerStatefulWidget {
  const AdminAuditScreen({super.key});
  @override
  ConsumerState<AdminAuditScreen> createState() => _AdminAuditScreenState();
}

class _AdminAuditScreenState extends ConsumerState<AdminAuditScreen> {
  final _qCtrl = TextEditingController();
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      final st = ref.read(adminAuditProvider);
      _qCtrl.text = st.q;
      ref.read(adminAuditProvider.notifier).refresh();
    });
    _qCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _qCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final audit = ref.watch(adminAuditProvider);
    return AdminScaffold(
      title: 'Auditoría',
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Text('Últimas acciones registradas.', style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 12),
          // Search controls
          LayoutBuilder(builder: (context, c) {
            final narrow = c.maxWidth < 700;
            final input = TextField(
              controller: _qCtrl,
              onSubmitted: (_) => _applySearch(),
              decoration: InputDecoration(
                hintText: 'Buscar por acción, usuario, entidad o ID...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: (_qCtrl.text.isEmpty)
                    ? null
                    : IconButton(
                        tooltip: 'Limpiar',
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _qCtrl.clear();
                          _applySearch();
                        },
                      ),
                border: const OutlineInputBorder(),
                isDense: true,
              ),
            );
            final applyBtn = SizedBox(
              height: 40,
              child: ElevatedButton(
                onPressed: audit.loading ? null : _applySearch,
                child: const Text('Aplicar'),
              ),
            );
            if (narrow) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  input,
                  const SizedBox(height: 8),
                  Row(children: [Expanded(child: Container()), applyBtn]),
                  const SizedBox(height: 12),
                ],
              );
            }
            return Row(
              children: [
                Expanded(child: input),
                const SizedBox(width: 8),
                applyBtn,
              ],
            );
          }),
          const SizedBox(height: 8),
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(10.0),
              child: Column(
                children: [
                  if (audit.loading && audit.items.isEmpty)
                    const SizedBox(height: 120, child: Center(child: CircularProgressIndicator(strokeWidth: 2)))
                  else ...[
                    LayoutBuilder(builder: (context, c) {
                      final narrow = c.maxWidth < 600;
                      if (narrow) {
                        // Mobile-friendly: list of ExpansionTiles
                        return ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: audit.items.length,
                          itemBuilder: (context, i) {
                            final r = audit.items[i];
                            return Card(
                              margin: const EdgeInsets.symmetric(vertical: 4),
                              child: ExpansionTile(
                                title: Text(r.action, style: const TextStyle(fontWeight: FontWeight.w700)),
                                subtitle: Text('${r.createdAt}  ·  ${r.userEmail.isEmpty ? '—' : r.userEmail}'),
                                childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                                children: [
                                  Row(children: [const Text('Entidad: ', style: TextStyle(fontWeight: FontWeight.w600)), Text(r.entity)]),
                                  const SizedBox(height: 4),
                                  Row(children: [const Text('ID: ', style: TextStyle(fontWeight: FontWeight.w600)), Flexible(child: Text(r.entityId.isEmpty ? '—' : r.entityId))]),
                                  const SizedBox(height: 8),
                                  _MetadataPrettyBlock(raw: r.metadata ?? '{}'),
                                  Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                                    TextButton.icon(
                                      onPressed: () {
                                        final pretty = prettyJson(r.metadata ?? '{}');
                                        Clipboard.setData(ClipboardData(text: pretty));
                                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Copiado')));
                                      },
                                      icon: const Icon(Icons.copy, size: 16),
                                      label: const Text('Copiar'),
                                    ),
                                  ])
                                ],
                              ),
                            );
                          },
                        );
                      }
                      // Wide: table + dialog for metadata
                      return SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minWidth: 900),
                          child: DataTable(
                            columns: const [
                              DataColumn(label: Text('FECHA')),
                              DataColumn(label: Text('USUARIO')),
                              DataColumn(label: Text('ACCIÓN')),
                              DataColumn(label: Text('ENTIDAD')),
                              DataColumn(label: Text('ID ENTIDAD')),
                              DataColumn(label: Text('METADATA')),
                            ],
                            rows: [
                              for (final r in audit.items)
                                DataRow(cells: [
                                  DataCell(Text(r.createdAt)),
                                  DataCell(Text(r.userEmail.isEmpty ? '—' : r.userEmail)),
                                  DataCell(Text(r.action, style: const TextStyle(fontWeight: FontWeight.w700))),
                                  DataCell(Text(r.entity)),
                                  DataCell(SizedBox(
                                    width: 240,
                                    child: SingleChildScrollView(
                                      scrollDirection: Axis.horizontal,
                                      child: Text(r.entityId.isEmpty ? '—' : r.entityId),
                                    ),
                                  )),
                                  DataCell(_MetadataPreviewCell(r: r)),
                                ]),
                            ],
                          ),
                        ),
                      );
                    }),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: Text('Mostrando ${audit.items.length} registro(s)', style: const TextStyle(color: Colors.black54)),
                        ),
                        if (audit.nextCursor != null)
                          ElevatedButton(
                            onPressed: audit.loading ? null : () => ref.read(adminAuditProvider.notifier).loadMore(),
                            child: audit.loading
                                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                                : const Text('Cargar más'),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _applySearch() {
    final notifier = ref.read(adminAuditProvider.notifier);
    notifier.setQuery(_qCtrl.text.trim());
    notifier.refresh();
  }
}

class _MetadataPreviewCell extends StatelessWidget {
  const _MetadataPreviewCell({required this.r});
  final AuditRow r;
  @override
  Widget build(BuildContext context) {
    final raw = r.metadata ?? '{}';
    final compact = _compactJson(raw);
    return Row(
      children: [
        Expanded(
          child: Tooltip(
            message: compact,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceVariant,
                borderRadius: BorderRadius.circular(6),
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Text(
                  compact,
                  maxLines: 1,
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        TextButton(
          onPressed: () {
            final pretty = prettyJson(raw);
            showDialog(
              context: context,
              builder: (_) => AlertDialog(
                title: const Text('Metadata'),
                content: SizedBox(
                  width: 600,
                  child: SelectableText(pretty, style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
                ),
                actions: [
                  TextButton.icon(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: pretty));
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Copiado')));
                    },
                    icon: const Icon(Icons.copy, size: 16),
                    label: const Text('Copiar'),
                  ),
                  TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cerrar')),
                ],
              ),
            );
          },
          child: const Text('Ver'),
        ),
      ],
    );
  }
}

class _MetadataPrettyBlock extends StatelessWidget {
  const _MetadataPrettyBlock({required this.raw});
  final String raw;
  @override
  Widget build(BuildContext context) {
    final pretty = prettyJson(raw);
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(border: Border.all(color: Theme.of(context).colorScheme.outlineVariant), borderRadius: BorderRadius.circular(6)),
      padding: const EdgeInsets.all(8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SelectableText(pretty, style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
      ),
    );
  }
}

String prettyJson(String raw) {
  try {
    return const JsonEncoder.withIndent('  ').convert(jsonDecode(raw));
  } catch (_) {
    return raw;
  }
}

String _compactJson(String raw) {
  try {
    final text = jsonEncode(jsonDecode(raw));
    if (text.length <= 80) return text;
    return text.substring(0, 80) + '…';
  } catch (_) {
    if (raw.length <= 80) return raw;
    return raw.substring(0, 80) + '…';
  }
}

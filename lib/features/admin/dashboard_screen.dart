import 'package:flutter/material.dart';
import 'admin_scaffold.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'providers.dart';
import '../auth/providers.dart' as auth;
import 'package:go_router/go_router.dart';

class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({super.key});
  @override
  ConsumerState<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen> {
  @override
  void initState() {
    super.initState();
    // Carga inicial del dashboard
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final s = ref.read(adminDashboardProvider);
      if (!s.loading) {
        ref.read(adminDashboardProvider.notifier).fetchAll();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final dash = ref.watch(adminDashboardProvider);
    return AdminScaffold(
      title: 'Dashboard',
      body: ListView(
        children: [
          _FilterRow(
            from: dash.from,
            to: dash.to,
            g: dash.g,
            loading: dash.loading,
            onRangeChanged: (from, to, g) {
              final n = ref.read(adminDashboardProvider.notifier);
              n.setRange(from: from, to: to, g: g);
              n.fetchAll();
            },
            onRefresh: () => ref.read(adminDashboardProvider.notifier).fetchAll(),
          ),
          const SizedBox(height: 10),
          _KpiGrid(summary: dash.summary),
          const SizedBox(height: 10),
          _ChartsSection(
            timeseries: dash.timeseries,
            topProducts: dash.topProducts,
            categories: dash.categories,
            ordersStatus: dash.ordersStatus,
            ordersStatusTotals: dash.ordersStatusTotals,
            usersSeries: dash.usersSeries,
          ),
          const SizedBox(height: 10),
          // Totales por estado + recientes
          LayoutBuilder(builder: (context, c) {
            final wide = c.maxWidth > 900;
            Widget ordersTotals() {
              final t = dash.ordersStatusTotals ?? const {};
              final entries = t.entries.toList();
              if (entries.isEmpty) return const Text('Sin datos');
              return ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: entries.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (context, i) {
                  final e = entries[i];
                  return ListTile(dense: true, title: Text(e.key.toString()), trailing: Text(e.value.toString()));
                },
              );
            }
            Widget recentOrders() {
              final items = dash.recentOrders;
              if (items.isEmpty) return const Text('Sin datos');
              final money = NumberFormat.currency(symbol: 'Q ', decimalDigits: 2);
              Color statusColor(String s) {
                switch (s.toUpperCase()) {
                  case 'COMPLETED':
                  case 'PAID':
                    return Colors.green.shade600;
                  case 'SHIPPED':
                    return Colors.blueGrey;
                  case 'CANCELED':
                    return Colors.red.shade600;
                  default:
                    return Colors.amber.shade800;
                }
              }
              String shortId(String id) => id.length <= 8 ? id : id.substring(0, 8);
              return ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: items.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (context, i) {
                  final o = items[i];
                  final id = (o['id'] ?? o['_id'] ?? '').toString();
                  final total = money.format(_toDouble(o['total']));
                  final status = (o['status'] ?? '').toString();
                  final date = (o['date'] ?? o['createdAt'] ?? '').toString();
                  return ListTile(
                    dense: true,
                    title: Row(children: [
                      Text('#${id.isEmpty ? '—' : shortId(id)} · '),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(color: statusColor(status).withOpacity(.15), borderRadius: BorderRadius.circular(4), border: Border.all(color: statusColor(status), width: .8)),
                        child: Text(status, style: TextStyle(color: statusColor(status), fontSize: 11, fontWeight: FontWeight.w600)),
                      ),
                    ]),
                    subtitle: Text(date),
                    trailing: Text(total, style: const TextStyle(fontWeight: FontWeight.w700)),
                  );
                },
              );
            }
            Widget block(String title, Widget child, {Widget? action}) => Card(
                  child: SizedBox(
                    height: 260,
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(child: Text(title, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700))),
                              if (action != null) action,
                            ],
                          ),
                          const SizedBox(height: 4),
                          Expanded(child: child),
                        ],
                      ),
                    ),
                  ),
                );
            if (wide) {
              return Row(
                children: [
                  Expanded(child: block('Totales por estado', ordersTotals())),
                  const SizedBox(width: 10),
                  Expanded(
                    child: block(
                      'Pedidos recientes',
                      recentOrders(),
                      action: TextButton(
                        onPressed: () => context.go('/admin/orders'),
                        child: const Text('Ver más'),
                      ),
                    ),
                  ),
                ],
              );
            }
            return Column(
              children: [
                block('Totales por estado', ordersTotals()),
                const SizedBox(height: 10),
                block(
                  'Pedidos recientes',
                  recentOrders(),
                  action: TextButton(onPressed: () => context.go('/admin/orders'), child: const Text('Ver más')),
                ),
              ],
            );
          }),
        ],
      ),
    );
  }
}

class _FilterRow extends ConsumerWidget {
  const _FilterRow({this.from, this.to, required this.g, required this.loading, required this.onRangeChanged, required this.onRefresh});
  final String? from;
  final String? to;
  final String g;
  final bool loading;
  final void Function(String? from, String? to, String g) onRangeChanged;
  final Future<void> Function() onRefresh;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context);
  final session = ref.watch(auth.authProvider).session;
  final canExport = ((session?.permissions ?? const <String>[]).contains('dashboard:export')) || session?.isAdmin == true;
    String? _from = from;
    String? _to = to;
    String _g = g;
    Future<void> pickDate({required bool isFrom}) async {
      final now = DateTime.now();
      final initial = () {
        try {
          final s = (isFrom ? _from : _to);
          if (s != null && s.contains('-')) {
            final p = s.split('-').map((e) => int.tryParse(e) ?? 1).toList();
            return DateTime(p[0], p[1], p[2]);
          }
        } catch (_) {}
        return now;
      }();
      final first = DateTime(now.year - 2, 1, 1);
      final last = DateTime(now.year + 1, 12, 31);
      final picked = await showDatePicker(
        context: context,
        initialDate: initial,
        firstDate: first,
        lastDate: last,
        helpText: isFrom ? 'Desde' : 'Hasta',
      );
      if (picked != null) {
        final v = '${picked.year.toString().padLeft(4, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
        if (isFrom) {
          _from = v;
        } else {
          _to = v;
        }
        onRangeChanged(_from, _to, _g);
      }
    }

    DateTime today() {
      final n = DateTime.now();
      return DateTime(n.year, n.month, n.day);
    }
    String fmt(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Wrap(
          spacing: 10,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('Panel de control', style: t.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(width: 12),
            OutlinedButton.icon(
              onPressed: loading ? null : () => pickDate(isFrom: true),
              icon: const Icon(Icons.calendar_today_outlined, size: 16),
              label: Text(_from ?? 'Desde'),
            ),
            OutlinedButton.icon(
              onPressed: loading ? null : () => pickDate(isFrom: false),
              icon: const Icon(Icons.calendar_today_outlined, size: 16),
              label: Text(_to ?? 'Hasta'),
            ),
            DropdownButton<String>(
              value: _g,
              items: const [
                DropdownMenuItem(value: 'd', child: Text('Día')),
                DropdownMenuItem(value: 'w', child: Text('Semana')),
                DropdownMenuItem(value: 'm', child: Text('Mes')),
              ],
              onChanged: (v) {
                if (v != null) {
                  _g = v;
                  onRangeChanged(_from, _to, _g);
                }
              },
            ),
            // Presets
            Wrap(
              spacing: 6,
              children: [
                ActionChip(label: const Text('Hoy'), onPressed: loading ? null : () {
                  final d = today();
                  _from = fmt(d);
                  _to = fmt(d);
                  onRangeChanged(_from, _to, _g);
                }),
                ActionChip(label: const Text('Últimos 7 días'), onPressed: loading ? null : () {
                  final end = today();
                  final start = end.subtract(const Duration(days: 6));
                  _from = fmt(start);
                  _to = fmt(end);
                  onRangeChanged(_from, _to, _g);
                }),
                ActionChip(label: const Text('Últimos 30 días'), onPressed: loading ? null : () {
                  final end = today();
                  final start = end.subtract(const Duration(days: 29));
                  _from = fmt(start);
                  _to = fmt(end);
                  onRangeChanged(_from, _to, _g);
                }),
                ActionChip(label: const Text('Este mes'), onPressed: loading ? null : () {
                  final n = DateTime.now();
                  final start = DateTime(n.year, n.month, 1);
                  final end = DateTime(n.year, n.month + 1, 0);
                  _from = fmt(start);
                  _to = fmt(end);
                  onRangeChanged(_from, _to, _g);
                }),
              ],
            ),
            OutlinedButton.icon(
              onPressed: loading ? null : () => onRefresh(),
              icon: const Icon(Icons.refresh),
              label: const Text('Actualizar'),
            ),
            if (canExport)
              OutlinedButton.icon(
                onPressed: () {
                  final repo = ref.read(adminRepoProvider);
                  final url = repo.buildMetricsExportUrl('summary', from: from, to: to, g: g, format: 'csv');
                  // Intención: abrir URL (Flutter web abre en pestaña), en móvil podemos manejar con url_launcher si se necesita.
                  // Por ahora mostramos la URL para depuración rápida.
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Export: $url')));
                },
                icon: const Icon(Icons.file_download),
                label: const Text('Exportar CSV'),
              ),
          ],
        ),
      ),
    );
  }
}

class _KpiGrid extends StatelessWidget {
  const _KpiGrid({this.summary});
  final Map<String, dynamic>? summary;
  @override
  Widget build(BuildContext context) {
    final s = summary ?? const {};
    final totals = s['totals'] is Map ? (s['totals'] as Map).cast<String, dynamic>() : s;
    final users = s['users'] is Map ? (s['users'] as Map).cast<String, dynamic>() : const <String, dynamic>{};
    final orders = s['orders'] is Map ? (s['orders'] as Map).cast<String, dynamic>() : const <String, dynamic>{};
    // Formatters
    final money = NumberFormat.currency(symbol: 'Q ', decimalDigits: 2);
    String fmtNum(dynamic v, {int decimals = 0}) {
      final n = (v is num) ? v.toDouble() : _toDouble(v);
      if (decimals == 0) return NumberFormat.decimalPattern().format(n);
      final pattern = '#,##0.${List.filled(decimals, '0').join()}';
      return NumberFormat(pattern).format(n);
    }
    final items = [
      _KpiCard(title: 'VENTAS', value: totals['revenue'] == null ? '—' : money.format(_toDouble(totals['revenue']))),
      _KpiCard(title: 'PEDIDOS', value: totals['orders'] == null ? '—' : fmtNum(totals['orders'], decimals: 0)),
      _KpiCard(title: 'TICKET PROM.', value: totals['aov'] == null ? '—' : money.format(_toDouble(totals['aov']))),
      _KpiCard(title: 'UNIDADES', value: totals['units'] == null ? '—' : fmtNum(totals['units'], decimals: 0)),
    ];
    final extra = [
      if (users.isNotEmpty) _KpiCard(title: 'NUEVOS USUARIOS', value: fmtNum(users['newUsers'] ?? 0, decimals: 0)),
      if (orders['canceled'] != null) _KpiCard(title: 'CANCELADOS', value: fmtNum(orders['canceled'], decimals: 0)),
      if (orders['canceledPct'] != null) _KpiCard(title: 'CANCELADOS %', value: '${_toDouble(orders['canceledPct']).toStringAsFixed(2)}%'),
    ];
    return LayoutBuilder(builder: (context, c) {
      final cols = c.maxWidth >= 1100 ? 4 : c.maxWidth >= 820 ? 3 : 2;
      return GridView.count(
        crossAxisCount: cols,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: c.maxWidth < 360 ? 2.0 : c.maxWidth < 420 ? 2.2 : 2.6,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        children: [...items, ...extra],
      );
    });
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({required this.title, required this.value});
  final String title;
  final String value;
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      color: cs.surfaceVariant.withOpacity(.45),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 22),
              child: Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: cs.onSurface)),
            ),
            const SizedBox(height: 6),
            Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: cs.onSurface.withOpacity(.7))),
          ],
        ),
      ),
    );
  }
}

class _ChartsSection extends StatelessWidget {
  const _ChartsSection({required this.timeseries, required this.topProducts, required this.categories, required this.ordersStatus, this.ordersStatusTotals, this.usersSeries});
  final List<Map<String, dynamic>> timeseries;
  final List<Map<String, dynamic>> topProducts;
  final List<Map<String, dynamic>> categories;
  final List<Map<String, dynamic>> ordersStatus;
  final Map<String, dynamic>? ordersStatusTotals;
  final List<Map<String, dynamic>>? usersSeries;
  @override
  Widget build(BuildContext context) {
    Widget block(String title, {Widget? child, Widget? trailing}) => Card(
          child: SizedBox(
            height: 260,
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(title, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700))),
                      if (trailing != null) trailing,
                    ],
                  ),
                  const SizedBox(height: 4),
                  Expanded(
                    child: child ?? Center(child: Text(title, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.black54))),
                  ),
                ],
              ),
            ),
          ),
        );
    // Construye datos para el donut: preferir totales, caer a breakdown
    final donutData = () {
      final t = (ordersStatusTotals ?? const <String, dynamic>{});
      if (t.isNotEmpty) {
        return t.entries
            .map((e) => <String, dynamic>{'label': e.key.toString(), 'value': _toDouble(e.value)})
            .where((e) => (e['value'] as double) > 0)
            .toList(growable: false);
      }
      return ordersStatus
          .map((e) => {
                'label': (e['label'] ?? e['status'] ?? '').toString(),
                'value': _toDouble(e['value'] ?? e['count']),
              })
          .where((e) => (e['value'] as double) > 0)
          .toList(growable: false);
    }();

    return LayoutBuilder(builder: (context, c) {
      final wide = c.maxWidth >= 900;
      if (wide) {
        return Column(
          children: [
            Row(children: [
              Expanded(
                child: block(
                  'Serie temporal (ventas y pedidos)',
                  child: _TimeseriesChart(data: timeseries),
                  trailing: _TimeseriesLegend(),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(child: block('Estado de pedidos', child: _OrdersStatusPie(data: donutData))),
            ]),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: block('Top productos', child: _TopProductsBarChart(items: topProducts))),
              const SizedBox(width: 10),
              Expanded(child: block('Distribución por categorías', child: _CategoriesPieChart(data: categories))),
            ]),
            const SizedBox(height: 10),
            if ((usersSeries ?? const []).isNotEmpty) block('Nuevos usuarios', child: _UsersSeriesBars(series: usersSeries!)),
          ],
        );
      }
      // Apilado en pantallas estrechas
      return Column(
        children: [
          block('Serie temporal (ventas y pedidos)', child: _TimeseriesChart(data: timeseries), trailing: _TimeseriesLegend()),
          const SizedBox(height: 10),
          block('Estado de pedidos', child: _OrdersStatusPie(data: donutData)),
          const SizedBox(height: 10),
          block('Top productos', child: _TopProductsBarChart(items: topProducts)),
          const SizedBox(height: 10),
          block('Distribución por categorías', child: _CategoriesPieChart(data: categories)),
          const SizedBox(height: 10),
          if ((usersSeries ?? const []).isNotEmpty) block('Nuevos usuarios', child: _UsersSeriesBars(series: usersSeries!)),
        ],
      );
    });
  }
}

class _UsersSeriesBars extends StatelessWidget {
  const _UsersSeriesBars({required this.series});
  final List<Map<String, dynamic>> series;
  @override
  Widget build(BuildContext context) {
    if (series.isEmpty) return const Text('Sin datos');
    final bars = <BarChartGroupData>[];
    final labels = <int, String>{};
    for (var i = 0; i < series.length; i++) {
      final e = series[i];
      final v = _toDouble(e['newUsers'] ?? e['count'] ?? e['value']);
      bars.add(BarChartGroupData(x: i, barRods: [BarChartRodData(toY: v, width: 12, color: Theme.of(context).colorScheme.tertiary, borderRadius: BorderRadius.circular(3))]));
      final d = (e['date'] ?? e['label'] ?? '').toString();
      if (i % ((series.length / 6).ceil().clamp(1, 6)) == 0) labels[i] = d;
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8.0),
      child: BarChart(
        BarChartData(
          barGroups: bars,
          minY: 0,
          titlesData: FlTitlesData(
            bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, getTitlesWidget: (v, m) => Text(labels[v.toInt()] ?? '', style: const TextStyle(fontSize: 10)))) ,
            leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 36)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          gridData: FlGridData(show: true, drawVerticalLine: false),
          borderData: FlBorderData(show: false),
        ),
      ),
    );
  }
}

class _TopProductsBarChart extends StatelessWidget {
  const _TopProductsBarChart({required this.items});
  final List<Map<String, dynamic>> items;
  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const Text('Sin datos');
    // Tomamos top N y graficamos ingresos
    final data = items.take(8).map((e) => {
          'label': (e['name'] ?? e['label'] ?? '').toString(),
          'value': _toDouble(e['revenue'] ?? e['value']),
        }).toList();
    final maxV = data.map((e) => e['value'] as double).fold(0.0, (a, b) => a > b ? a : b);
    final cs = Theme.of(context).colorScheme;
    final money = NumberFormat.compactCurrency(symbol: 'Q ', decimalDigits: 2);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8.0),
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceBetween,
          barGroups: [
            for (var i = 0; i < data.length; i++)
              BarChartGroupData(x: i, barRods: [BarChartRodData(toY: (data[i]['value'] as double), color: cs.primary, width: 16, borderRadius: BorderRadius.circular(4))]),
          ],
          minY: 0,
          maxY: (maxV == 0 ? 1 : maxV) * 1.2,
          titlesData: FlTitlesData(
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(showTitles: true, getTitlesWidget: (v, meta) {
                final idx = v.toInt();
                final l = idx >= 0 && idx < data.length ? data[idx]['label'] as String : '';
                return Padding(padding: const EdgeInsets.only(top: 6), child: Text(l, style: const TextStyle(fontSize: 10)));
              }),
            ),
            leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 52, getTitlesWidget: (v, m) => Text(money.format(v), style: const TextStyle(fontSize: 10)))),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          gridData: FlGridData(show: true, drawVerticalLine: false),
          borderData: FlBorderData(show: false),
        ),
      ),
    );
  }
}

class _TimeseriesChart extends StatelessWidget {
  const _TimeseriesChart({required this.data});
  final List<Map<String, dynamic>> data;

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) return const Text('Sin datos');
    // Esperamos elementos con campos date y revenue (o value)
    final revenue = <FlSpot>[];
    final orders = <FlSpot>[];
    final labels = <int, String>{};
    final money = NumberFormat.compactCurrency(symbol: 'Q ', decimalDigits: 2);
    for (var i = 0; i < data.length; i++) {
      final e = data[i];
      // API puede exponer revenue, totalRevenue o value
      final v = _toDouble(e['revenue'] ?? e['totalRevenue'] ?? e['value']);
      final o = _toDouble(e['orders'] ?? e['count'] ?? 0);
      revenue.add(FlSpot(i.toDouble(), v));
      orders.add(FlSpot(i.toDouble(), o));
      final d = (e['date'] ?? e['label'] ?? '').toString();
      if (i % ((data.length / 6).ceil().clamp(1, 6)) == 0) {
        labels[i] = d;
      }
    }
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8.0),
      child: LineChart(
        LineChartData(
          minY: 0,
          lineBarsData: [
            LineChartBarData(spots: revenue, isCurved: true, color: cs.primary, barWidth: 3, dotData: const FlDotData(show: false)),
            LineChartBarData(spots: orders, isCurved: true, color: cs.tertiary, barWidth: 3, dotData: const FlDotData(show: false)),
          ],
          titlesData: FlTitlesData(
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  final l = labels[value.toInt()];
                  return SideTitleWidget(meta: meta, child: Text(l ?? '', style: const TextStyle(fontSize: 10)));
                },
              ),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(showTitles: true, reservedSize: 48, getTitlesWidget: (v, meta) {
                final txt = v >= 1000 ? money.format(v) : v.toStringAsFixed(0);
                return Text(txt, style: const TextStyle(fontSize: 10));
              }),
            ),
            rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 32, getTitlesWidget: (v, meta) => Text(v.toStringAsFixed(0), style: const TextStyle(fontSize: 10)))),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          gridData: FlGridData(show: true, drawVerticalLine: false),
          borderData: FlBorderData(show: false),
        ),
      ),
    );
  }
}

class _TimeseriesLegend extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    Widget dot(Color c, String label) => Row(children: [
          Container(width: 10, height: 10, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
          const SizedBox(width: 4),
          Text(label, style: const TextStyle(fontSize: 11)),
        ]);
    return Wrap(spacing: 10, children: [
      dot(cs.primary, 'Ventas'),
      dot(cs.tertiary, 'Pedidos'),
    ]);
  }
}

class _CategoriesPieChart extends StatelessWidget {
  const _CategoriesPieChart({required this.data});
  final List<Map<String, dynamic>> data;
  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) return const Text('Sin datos');
    final items = data
        .map((e) => {
              'label': (e['label'] ?? e['name'] ?? '').toString(),
              'value': _toDouble(e['value'] ?? e['revenue'] ?? e['count']),
            })
        .where((e) => (e['value'] as double) > 0)
        .toList(growable: false);
    if (items.isEmpty) return const Text('Sin datos');
    final cs = Theme.of(context).colorScheme;
    final colors = [cs.primary, cs.secondary, cs.tertiary, cs.error, cs.surfaceTint];
    final total = items.fold<double>(0, (a, b) => a + (b['value'] as double));
    final sections = <PieChartSectionData>[];
    for (var i = 0; i < items.length; i++) {
      final it = items[i];
      final v = (it['value'] as double);
      final pct = total == 0 ? 0 : (v / total * 100);
      sections.add(PieChartSectionData(
        color: colors[i % colors.length],
        value: v,
        radius: 70,
        title: '${pct >= 10 ? pct.toStringAsFixed(0) : pct.toStringAsFixed(1)}%',
        titleStyle: const TextStyle(fontSize: 12, color: Colors.white, fontWeight: FontWeight.w600),
      ));
    }
    final legend = Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        for (var i = 0; i < items.length; i++)
          Row(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 10, height: 10, decoration: BoxDecoration(color: colors[i % colors.length], shape: BoxShape.circle)),
            const SizedBox(width: 4),
            Text(items[i]['label'] as String, style: const TextStyle(fontSize: 10)),
          ]),
      ],
    );
    return Column(
      children: [
        Expanded(child: PieChart(PieChartData(sections: sections, sectionsSpace: 2, centerSpaceRadius: 36))),
        const SizedBox(height: 6),
        legend,
        const SizedBox(height: 6),
      ],
    );
  }
}

class _OrdersStatusPie extends StatelessWidget {
  const _OrdersStatusPie({required this.data});
  final List<Map<String, dynamic>> data;
  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) return const Text('Sin datos');
    final cs = Theme.of(context).colorScheme;
    final items = data
        .map((e) => {
              'label': (e['label'] ?? e['status'] ?? '').toString(),
              'value': _toDouble(e['value'] ?? e['count']),
            })
        .where((e) => (e['value'] as double) > 0)
        .toList();
    final total = items.fold<double>(0, (a, b) => a + (b['value'] as double));
    final sections = <PieChartSectionData>[];
  final colors = [cs.primary, cs.secondary, cs.tertiary, cs.error, cs.surfaceTint];
    for (var i = 0; i < items.length; i++) {
      final it = items[i];
      final v = (it['value'] as double);
      final pct = total == 0 ? 0 : (v / total * 100);
      sections.add(PieChartSectionData(
        color: colors[i % colors.length],
        value: v,
        radius: 70,
        title: '${pct >= 10 ? pct.toStringAsFixed(0) : pct.toStringAsFixed(1)}%',
        titleStyle: const TextStyle(fontSize: 12, color: Colors.white, fontWeight: FontWeight.w600),
      ));
    }
    final legend = Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        for (var i = 0; i < items.length; i++)
          Row(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 10, height: 10, decoration: BoxDecoration(color: colors[i % colors.length], shape: BoxShape.circle)),
            const SizedBox(width: 4),
            Text(items[i]['label'] as String, style: const TextStyle(fontSize: 10)),
          ]),
      ],
    );
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Expanded(child: PieChart(PieChartData(sections: sections, sectionsSpace: 2, centerSpaceRadius: 36)) ),
        const SizedBox(height: 6),
        legend,
        const SizedBox(height: 6),
      ],
    );
  }
}

double _toDouble(dynamic v) {
  if (v is num) return v.toDouble();
  if (v is String) {
    final p = double.tryParse(v.replaceAll(',', '.'));
    if (p != null) return p;
  }
  return 0;
}

/// Data tab: spending metrics with fl_chart (monthly bar chart, per-store pie
/// chart, totals) so the user can make data-driven shopping decisions.
library;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:pantry_app/l10n/app_localizations.dart';
import 'package:pantry_app/providers/price_provider.dart';

/// "Data" tab: spending metrics — monthly bar chart, per-store pie chart
/// and totals — so the user can make data-driven shopping decisions.
class MetricsScreen extends ConsumerWidget {
  /// Creates the metrics screen.
  const MetricsScreen({super.key});

  static const List<Color> _palette = [
    Colors.blue,
    Colors.red,
    Colors.green,
    Colors.orange,
    Colors.purple,
    Colors.teal,
    Colors.brown,
    Colors.pink,
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final monthly = ref.watch(monthlySpendingProvider).value ?? [];
    final perStore = ref.watch(spendingPerStoreProvider).value ?? [];
    final currency = NumberFormat.simpleCurrency(locale: 'pt_BR');
    final total = monthly.fold<double>(
      0,
      (sum, row) => sum + ((row['total'] as num?)?.toDouble() ?? 0),
    );
    return Scaffold(
      appBar: AppBar(title: Text(l10n.metricsTitle)),
      body: monthly.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      l10n.noPriceData,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(l10n.noPriceDataHint, textAlign: TextAlign.center),
                  ],
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                ListTile(
                  leading: const Icon(Icons.payments),
                  title: Text(l10n.totalSpent),
                  trailing: Text(
                    currency.format(total),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.monthlySpending,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                RepaintBoundary(
                  child: _MonthlyBarChart(rows: monthly, currency: currency),
                ),
                const SizedBox(height: 24),
                Text(
                  l10n.spendingPerStore,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                RepaintBoundary(
                  child: _StorePieChart(rows: perStore, currency: currency),
                ),
              ],
            ),
    );
  }
}

class _MonthlyBarChart extends StatelessWidget {
  const _MonthlyBarChart({required this.rows, required this.currency});

  final List<Map<String, Object?>> rows;
  final NumberFormat currency;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 220,
    child: BarChart(
      BarChartData(
        barGroups: [
          for (var i = 0; i < rows.length; i++)
            BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: (rows[i]['total'] as num?)?.toDouble() ?? 0,
                  color: Colors.blue,
                  width: 18,
                  borderRadius: BorderRadius.circular(4),
                ),
              ],
            ),
        ],
        titlesData: FlTitlesData(
          leftTitles: const AxisTitles(
            sideTitles: SideTitles(reservedSize: 44),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              getTitlesWidget: (value, meta) => Text(
                '${rows[value.toInt()]['ym']}',
                style: const TextStyle(fontSize: 10),
              ),
            ),
          ),
          rightTitles: const AxisTitles(),
          topTitles: const AxisTitles(),
        ),
      ),
    ),
  );
}

class _StorePieChart extends StatelessWidget {
  const _StorePieChart({required this.rows, required this.currency});

  final List<Map<String, Object?>> rows;
  final NumberFormat currency;

  @override
  Widget build(BuildContext context) {
    final sections = [
      for (var i = 0; i < rows.length; i++)
        PieChartSectionData(
          value: (rows[i]['total'] as num?)?.toDouble() ?? 0,
          color: MetricsScreen._palette[i % MetricsScreen._palette.length],
          title: '${rows[i]['store_name']}',
          radius: 60,
          titleStyle: const TextStyle(fontSize: 11, color: Colors.white),
        ),
    ];
    return Column(
      children: [
        SizedBox(
          height: 180,
          child: PieChart(
            PieChartData(sections: sections, centerSpaceRadius: 32),
          ),
        ),
        ...rows.map(
          (row) => ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: Text('${row['store_name']}'),
            trailing: Text(currency.format((row['total'] as num?) ?? 0)),
          ),
        ),
      ],
    );
  }
}

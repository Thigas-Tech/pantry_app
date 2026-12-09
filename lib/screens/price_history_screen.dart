/// Price history for one product: multi-series line chart (one line per store),
/// the entry list and the cheapest-store card; entry point to the add-price
/// sheet.
library;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:pantry_app/l10n/app_localizations.dart';
import 'package:pantry_app/models/price_entry.dart';
import 'package:pantry_app/providers/price_provider.dart';
import 'package:pantry_app/widgets/add_price_sheet.dart';

/// Price history for one product: a multi-series line chart (one line per
/// store) plus the full entry list and the cheapest-store card.
class PriceHistoryScreen extends ConsumerWidget {
  /// Creates the screen for [barcode].
  const PriceHistoryScreen({required this.barcode, super.key});

  /// The product barcode.
  final String barcode;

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
    final history = ref.watch(priceHistoryProvider(barcode)).value ?? [];
    final cheapest = ref.watch(cheapestStoreProvider(barcode)).value;
    final currency = NumberFormat.simpleCurrency(locale: 'pt_BR');
    return Scaffold(
      appBar: AppBar(title: Text(l10n.priceHistory)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => AddPriceSheet.show(context, barcode),
        label: Text(l10n.addPrice),
        icon: const Icon(Icons.add),
      ),
      body: history.isEmpty
          ? Center(child: Text(l10n.noHistoryForProduct))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (cheapest != null)
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.price_change),
                      title: Text(l10n.cheapestStore),
                      subtitle: Text(
                        '${cheapest.storeName} — '
                        '${currency.format(cheapest.price)}',
                      ),
                      trailing: cheapest.pricePerUnit != null
                          ? Text(
                              '${currency.format(cheapest.pricePerUnit)}'
                              '/${cheapest.unit ?? ''}',
                            )
                          : null,
                    ),
                  ),
                const SizedBox(height: 8),
                Text(
                  l10n.priceChartTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                RepaintBoundary(child: _buildChart(context, history)),
                const SizedBox(height: 16),
                ...history.map((e) => _EntryTile(entry: e, currency: currency)),
              ],
            ),
    );
  }

  Widget _buildChart(BuildContext context, List<PriceEntry> history) {
    // Group entries by store, sorted by date; one line per store.
    final byStore = <String, List<PriceEntry>>{};
    for (final e in history) {
      byStore.putIfAbsent(e.storeName, () => []).add(e);
    }
    final stores = byStore.keys.toList()..sort();
    final oldest = history
        .map((e) => e.purchasedAt)
        .reduce((a, b) => a < b ? a : b);
    final spots = <LineChartBarData>[];
    for (var i = 0; i < stores.length; i++) {
      final entries = byStore[stores[i]]!
        ..sort((a, b) => a.purchasedAt.compareTo(b.purchasedAt));
      spots.add(
        LineChartBarData(
          spots: entries
              .map((e) => FlSpot((e.purchasedAt - oldest) / 86400000, e.price))
              .toList(),
          isCurved: true,
          color: _palette[i % _palette.length],
          barWidth: 3,
        ),
      );
    }
    return SizedBox(
      height: 220,
      child: LineChart(
        LineChartData(
          lineBarsData: spots,
          titlesData: FlTitlesData(
            leftTitles: const AxisTitles(
              sideTitles: SideTitles(reservedSize: 44),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                getTitlesWidget: (value, meta) {
                  final date = DateTime.fromMillisecondsSinceEpoch(
                    oldest + (value * 86400000).round(),
                  );
                  return Text(
                    DateFormat('dd/MM').format(date),
                    style: const TextStyle(fontSize: 10),
                  );
                },
              ),
            ),
            rightTitles: const AxisTitles(),
            topTitles: const AxisTitles(),
          ),
        ),
      ),
    );
  }
}

class _EntryTile extends StatelessWidget {
  const _EntryTile({required this.entry, required this.currency});

  final PriceEntry entry;
  final NumberFormat currency;

  @override
  Widget build(BuildContext context) {
    final date = DateTime.fromMillisecondsSinceEpoch(entry.purchasedAt);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.storefront),
      title: Text(entry.storeName),
      subtitle: Text(DateFormat('dd/MM/yyyy').format(date)),
      trailing: Text(currency.format(entry.price)),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/providers.dart';
import '../widgets/loading_view.dart';

class DashboardTab extends ConsumerWidget {
  const DashboardTab({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(itemsProvider);
    final locations = ref.watch(locationsProvider);
    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(itemsProvider);
        ref.invalidate(locationsProvider);
      },
      child: ListView(padding: const EdgeInsets.all(16), children: [
        items.when(
          loading: () => const LoadingView(text: 'Dashboard wird geladen ...'),
          error: (e, _) => Card(child: ListTile(leading: const Icon(Icons.error), title: const Text('Artikel konnten nicht geladen werden'), subtitle: Text('$e'))),
          data: (data) => Wrap(spacing: 12, runSpacing: 12, children: [
            _MetricCard(title: 'Artikel', value: '${data.count}', icon: Icons.inventory_2),
            _MetricCard(title: 'Favoriten', value: '${data.results.where((e) => e.favorite).length}', icon: Icons.star),
            _MetricCard(title: 'Niedriger Bestand', value: '${data.results.where((e) => e.quantity <= 1).length}', icon: Icons.warning),
          ]),
        ),
        const SizedBox(height: 12),
        locations.when(
          loading: () => const SizedBox.shrink(),
          error: (e, _) => Text('Lagerorte: $e'),
          data: (data) => _MetricCard(title: 'Lagerorte', value: '${data.length}', icon: Icons.place),
        ),
      ]),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.title, required this.value, required this.icon});
  final String title;
  final String value;
  final IconData icon;
  @override
  Widget build(BuildContext context) => SizedBox(
        width: 170,
        child: Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(icon), const SizedBox(height: 12), Text(value, style: Theme.of(context).textTheme.headlineMedium), Text(title)]))),
      );
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/providers.dart';
import '../models/models.dart';
import '../widgets/empty_state.dart';
import '../widgets/loading_view.dart';
import 'item_detail_screen.dart';
import 'item_form_screen.dart';

class ItemsTab extends ConsumerWidget {
  const ItemsTab({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(itemsProvider);
    return Scaffold(
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            decoration: const InputDecoration(prefixIcon: Icon(Icons.search), labelText: 'Artikel suchen'),
            onChanged: (value) => ref.read(itemsSearchProvider.notifier).state = value,
          ),
        ),
        Expanded(
          child: items.when(
            loading: () => const LoadingView(),
            error: (e, _) => EmptyState(icon: Icons.cloud_off, title: 'Fehler beim Laden', message: '$e', action: FilledButton(onPressed: () => ref.invalidate(itemsProvider), child: const Text('Erneut versuchen'))),
            data: (data) => data.results.isEmpty
                ? const EmptyState(icon: Icons.inventory_2_outlined, title: 'Keine Artikel gefunden')
                : RefreshIndicator(
                    onRefresh: () async => ref.invalidate(itemsProvider),
                    child: ListView.builder(
                      itemCount: data.results.length,
                      itemBuilder: (context, index) => _ItemTile(item: data.results[index]),
                    ),
                  ),
          ),
        ),
      ]),
      floatingActionButton: FloatingActionButton.extended(onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ItemFormScreen())), icon: const Icon(Icons.add), label: const Text('Neu')),
    );
  }
}

class _ItemTile extends StatelessWidget {
  const _ItemTile({required this.item});
  final InventoryItem item;
  @override
  Widget build(BuildContext context) => ListTile(
        leading: CircleAvatar(child: Text(item.quantity.toString())),
        title: Text(item.name),
            subtitle: Text([item.categoryName, item.storageLocationPath, item.barcode].whereType<String>().where((e) => e.isNotEmpty).join(' · ')),
        trailing: Icon(item.favorite ? Icons.star : Icons.chevron_right, color: item.favorite ? Colors.amber : null),
        onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ItemDetailScreen(itemId: item.id))),
      );
}

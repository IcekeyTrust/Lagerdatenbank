import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/providers.dart';
import '../models/models.dart';
import '../widgets/loading_view.dart';
import 'item_form_screen.dart';

class ItemDetailScreen extends ConsumerWidget {
  const ItemDetailScreen({super.key, required this.itemId});
  final int itemId;

  Future<void> _adjust(BuildContext context, WidgetRef ref, int delta) async {
    await ref.read(apiServiceProvider).adjustQuantity(itemId, delta);
    ref.invalidate(itemDetailProvider(itemId));
    ref.invalidate(itemsProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final item = ref.watch(itemDetailProvider(itemId));
    return Scaffold(
      appBar: AppBar(
        title: const Text('Artikel'),
        actions: [IconButton(onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ItemFormScreen(itemId: itemId))), icon: const Icon(Icons.edit))],
      ),
      body: item.when(
        loading: () => const LoadingView(),
        error: (e, _) => Center(child: Text('Fehler: $e')),
        data: (data) => ListView(padding: const EdgeInsets.all(16), children: [
          _Header(item: data),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: OutlinedButton.icon(onPressed: () => _adjust(context, ref, -1), icon: const Icon(Icons.remove), label: const Text('-1'))),
            const SizedBox(width: 12),
            Expanded(child: FilledButton.icon(onPressed: () => _adjust(context, ref, 1), icon: const Icon(Icons.add), label: const Text('+1'))),
          ]),
          const Divider(height: 32),
          _Info(label: 'Beschreibung', value: data.description),
          _Info(label: 'Kategorie', value: data.categoryName),
          _Info(label: 'Lagerort', value: data.storageLocationPath),
          _Info(label: 'Übersicht', value: data.overview?.name),
          _Info(label: 'Barcode', value: data.barcode),
          _Info(label: 'Tags', value: data.tags.map((e) => e.name).join(', ')),
        ]),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.item});
  final InventoryItem item;
  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            CircleAvatar(radius: 30, child: Text(item.quantity.toString())),
            const SizedBox(width: 16),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(item.name, style: Theme.of(context).textTheme.headlineSmall), Text('Bestand: ${item.quantity}')]))
          ]),
        ),
      );
}

class _Info extends StatelessWidget {
  const _Info({required this.label, this.value});
  final String label;
  final String? value;
  @override
  Widget build(BuildContext context) => ListTile(title: Text(label), subtitle: Text((value == null || value!.isEmpty) ? '—' : value!));
}

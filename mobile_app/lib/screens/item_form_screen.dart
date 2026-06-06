import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/providers.dart';
import '../models/models.dart';

class ItemFormScreen extends ConsumerStatefulWidget {
  const ItemFormScreen({super.key, this.itemId});
  final int? itemId;
  @override
  ConsumerState<ItemFormScreen> createState() => _ItemFormScreenState();
}

class _ItemFormScreenState extends ConsumerState<ItemFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _description = TextEditingController();
  final _quantity = TextEditingController(text: '0');
  final _barcode = TextEditingController();
  bool _loaded = false;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _quantity.dispose();
    _barcode.dispose();
    super.dispose();
  }

  void _fill(InventoryItem item) {
    if (_loaded) return;
    _loaded = true;
    _name.text = item.name;
    _description.text = item.description ?? '';
    _quantity.text = item.quantity.toString();
    _barcode.text = item.barcode ?? '';
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await ref.read(apiServiceProvider).saveItem({
        'name': _name.text.trim(),
        'description': _description.text.trim(),
        'quantity': int.tryParse(_quantity.text.trim()) ?? 0,
        'barcode': _barcode.text.trim(),
      }, id: widget.itemId);
      ref.invalidate(itemsProvider);
      if (widget.itemId != null) ref.invalidate(itemDetailProvider(widget.itemId!));
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Speichern fehlgeschlagen: $e')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final detail = widget.itemId == null ? null : ref.watch(itemDetailProvider(widget.itemId!));
    return Scaffold(
      appBar: AppBar(title: Text(widget.itemId == null ? 'Artikel anlegen' : 'Artikel bearbeiten')),
      body: detail?.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('Fehler: $e')),
            data: (item) {
              _fill(item);
              return _form();
            },
          ) ??
          _form(),
      floatingActionButton: FloatingActionButton.extended(onPressed: _saving ? null : _save, icon: _saving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.save), label: const Text('Speichern')),
    );
  }

  Widget _form() => Form(
        key: _formKey,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          TextFormField(controller: _name, decoration: const InputDecoration(labelText: 'Name'), validator: (value) => value == null || value.trim().isEmpty ? 'Name eingeben' : null),
          const SizedBox(height: 12),
          TextFormField(controller: _quantity, decoration: const InputDecoration(labelText: 'Menge'), keyboardType: TextInputType.number, validator: (value) => int.tryParse(value ?? '') == null ? 'Gültige Zahl eingeben' : null),
          const SizedBox(height: 12),
          TextFormField(controller: _barcode, decoration: const InputDecoration(labelText: 'Barcode / QR-Code')),
          const SizedBox(height: 12),
          TextFormField(controller: _description, decoration: const InputDecoration(labelText: 'Beschreibung'), minLines: 3, maxLines: 6),
          const SizedBox(height: 96),
        ]),
      );
}

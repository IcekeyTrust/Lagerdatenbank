import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../config/providers.dart';
import '../widgets/empty_state.dart';
import 'item_detail_screen.dart';

class ScanTab extends ConsumerStatefulWidget {
  const ScanTab({super.key});
  @override
  ConsumerState<ScanTab> createState() => _ScanTabState();
}

class _ScanTabState extends ConsumerState<ScanTab> {
  String? _lastCode;
  bool _searching = false;

  Future<void> _handleCode(String code) async {
    if (_searching || code == _lastCode) return;
    setState(() {
      _lastCode = code;
      _searching = true;
    });
    try {
      final result = await ref.read(apiServiceProvider).items(search: code);
      if (!mounted) return;
      if (result.results.isNotEmpty) {
        Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ItemDetailScreen(itemId: result.results.first.id)));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Kein Artikel für Code $code gefunden.')));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Scan-Suche fehlgeschlagen: $e')));
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: MobileScanner(
              onDetect: (capture) {
                final code = capture.barcodes.isEmpty ? null : capture.barcodes.first.rawValue;
                if (code != null && code.isNotEmpty) _handleCode(code);
              },
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: _lastCode == null
              ? const EmptyState(icon: Icons.qr_code_scanner, title: 'Barcode oder QR-Code scannen', message: 'Die Suche startet automatisch nach dem Erkennen.')
              : ListTile(leading: const Icon(Icons.qr_code), title: Text(_lastCode!), subtitle: Text(_searching ? 'Suche läuft ...' : 'Zuletzt erkannt')),
        ),
      ]);
}

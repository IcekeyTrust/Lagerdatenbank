import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/providers.dart';
import '../services/health_service.dart';
import '../services/storage_service.dart';
import 'login_screen.dart';

class ServerProfile {
  const ServerProfile(this.name, this.url, this.priority);
  final String name;
  final String url;
  final int priority;
}

class ServerSelectionScreen extends ConsumerStatefulWidget {
  const ServerSelectionScreen({super.key});
  @override
  ConsumerState<ServerSelectionScreen> createState() => _ServerSelectionScreenState();
}

class _ServerSelectionScreenState extends ConsumerState<ServerSelectionScreen> {
  final _customController = TextEditingController();
  final Map<String, ServerHealthResult?> _results = {};
  bool _checking = false;
  String? _selectedUrl;

  List<ServerProfile> get _profiles => [
        const ServerProfile('Lokal', localServerUrl, 0),
        const ServerProfile('Tailscale', tailscaleServerUrl, 1),
        ServerProfile('Benutzerdefiniert', _customController.text.trim(), 2),
      ];

  @override
  void initState() {
    super.initState();
    final stored = ref.read(selectedServerProvider);
    _selectedUrl = stored?.baseUrl;
    if (stored?.name == 'Benutzerdefiniert') _customController.text = stored!.baseUrl;
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkAll());
  }

  @override
  void dispose() {
    _customController.dispose();
    super.dispose();
  }

  Future<void> _checkAll() async {
    setState(() {
      _checking = true;
      _results.clear();
      for (final p in _profiles.where((p) => p.url.isNotEmpty)) {
        _results[p.url] = null;
      }
    });
    final results = await ref.read(healthServiceProvider).checkMany(_profiles.map((e) => e.url));
    if (!mounted) return;
    final reachable = _profiles.where((p) => results[p.url]?.ok == true).toList()..sort((a, b) => a.priority.compareTo(b.priority));
    setState(() {
      _results
        ..clear()
        ..addAll(results);
      _selectedUrl ??= reachable.isNotEmpty ? reachable.first.url : localServerUrl;
      _checking = false;
    });
  }

  Future<void> _continue() async {
    final profile = _profiles.firstWhere((p) => p.url == _selectedUrl, orElse: () => ServerProfile('Benutzerdefiniert', _selectedUrl ?? localServerUrl, 2));
    await ref.read(selectedServerProvider.notifier).select(StoredServer(name: profile.name, baseUrl: profile.url));
    if (!mounted) return;
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const LoginScreen()));
  }

  String _status(String url) {
    if (_checking && !_results.containsKey(url)) return '⏳';
    final result = _results[url];
    if (result == null) return '⏳';
    return result.ok ? '🟢' : '🔴';
  }

  @override
  Widget build(BuildContext context) {
    final profiles = _profiles;
    return Scaffold(
      appBar: AppBar(title: const Text('Server auswählen')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Wähle den API-Server. Smart Connect prüft alle Profile parallel und bevorzugt Lokal vor Tailscale vor Benutzerdefiniert.', style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: 16),
          for (final profile in profiles) ...[
            if (profile.name == 'Benutzerdefiniert')
              TextField(
                controller: _customController,
                decoration: const InputDecoration(labelText: 'Benutzerdefinierte Server-URL', hintText: 'http://server:18000'),
                keyboardType: TextInputType.url,
                onChanged: (_) => setState(() {}),
              ),
            Card(
              child: RadioListTile<String>(
                value: profile.url,
                groupValue: _selectedUrl,
                onChanged: profile.url.isEmpty ? null : (value) => setState(() => _selectedUrl = value),
                title: Text('${_status(profile.url)} ${profile.name}'),
                subtitle: Text(profile.url.isEmpty ? 'URL eingeben' : '${profile.url}\n${_results[profile.url]?.message ?? 'Noch nicht geprüft'}'),
                isThreeLine: true,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: OutlinedButton.icon(onPressed: _checking ? null : _checkAll, icon: const Icon(Icons.refresh), label: const Text('Neu laden'))),
            const SizedBox(width: 12),
            Expanded(child: FilledButton.icon(onPressed: (_selectedUrl == null || _selectedUrl!.isEmpty) ? null : _continue, icon: const Icon(Icons.arrow_forward), label: const Text('Weiter'))),
          ]),
        ],
      ),
    );
  }
}

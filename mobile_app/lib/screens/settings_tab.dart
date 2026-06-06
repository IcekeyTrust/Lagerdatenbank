import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/providers.dart';
import 'server_selection_screen.dart';

class SettingsTab extends ConsumerWidget {
  const SettingsTab({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final server = ref.watch(selectedServerProvider);
    final theme = ref.watch(themeModeProvider);
    return ListView(padding: const EdgeInsets.all(16), children: [
      Card(child: ListTile(leading: const Icon(Icons.dns), title: Text(server?.name ?? 'Kein Server'), subtitle: Text(server?.baseUrl ?? ''), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ServerSelectionScreen())))),
      const SizedBox(height: 8),
      DropdownButtonFormField<ThemeMode>(
        value: theme,
        decoration: const InputDecoration(labelText: 'Darstellung', prefixIcon: Icon(Icons.dark_mode)),
        items: const [
          DropdownMenuItem(value: ThemeMode.system, child: Text('System folgen')),
          DropdownMenuItem(value: ThemeMode.light, child: Text('Hell')),
          DropdownMenuItem(value: ThemeMode.dark, child: Text('Dunkel')),
        ],
        onChanged: (value) => ref.read(themeModeProvider.notifier).setMode(value ?? ThemeMode.system),
      ),
      const SizedBox(height: 16),
      FilledButton.icon(
        onPressed: () async {
          await ref.read(authControllerProvider.notifier).logout();
          if (context.mounted) Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute<void>(builder: (_) => const ServerSelectionScreen()), (_) => false);
        },
        icon: const Icon(Icons.logout),
        label: const Text('Abmelden'),
      ),
    ]);
  }
}

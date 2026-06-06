import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/providers.dart';
import '../models/models.dart';
import '../widgets/empty_state.dart';
import '../widgets/loading_view.dart';

class LocationsTab extends ConsumerStatefulWidget {
  const LocationsTab({super.key});
  @override
  ConsumerState<LocationsTab> createState() => _LocationsTabState();
}

class _LocationsTabState extends ConsumerState<LocationsTab> {
  final List<_Breadcrumb> _breadcrumbs = [];

  @override
  Widget build(BuildContext context) {
    final locations = ref.watch(locationsProvider);
    return Column(
      children: [
        if (_breadcrumbs.isNotEmpty)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: _breadcrumbs.map((b) => Row(children: [
                InkWell(
                  onTap: () => _navigateTo(b.parent, b.locationId),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(b.label, style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w500)),
                  ),
                ),
                if (b != _breadcrumbs.last) const Icon(Icons.chevron_right, size: 18),
              ])).toList(),
            ),
          ),
        Expanded(
          child: locations.when(
            loading: () => const LoadingView(text: 'Lagerorte werden geladen ...'),
            error: (e, _) => EmptyState(icon: Icons.place_outlined, title: 'Lagerorte konnten nicht geladen werden', message: '$e'),
            data: (data) {
              if (data.isEmpty) {
                return const EmptyState(icon: Icons.place_outlined, title: 'Keine Lagerorte vorhanden');
              }
              return RefreshIndicator(
                onRefresh: () async => ref.invalidate(locationsProvider),
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: data.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final loc = data[index];
                    return ListTile(
                      leading: Icon(loc.children?.isNotEmpty == true ? Icons.folder : Icons.location_on_outlined),
                      title: Text(loc.name),
                      subtitle: Text(loc.fullPath ?? ''),
                      trailing: loc.children?.isNotEmpty == true ? const Icon(Icons.chevron_right) : null,
                      onTap: () {
                        // Bei Locations ohne Kinder: Items dieser Location anzeigen
                        // (für Future-Erweiterung)
                      },
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  void _navigateTo(_Breadcrumb? parent, int? locationId) {
    // Vereinfacht: Bisher ohne Unterort-Navigation implementiert
    setState(() {});
  }
}

class _Breadcrumb {
  const _Breadcrumb(this.label, this.locationId, this.parent);
  final String label;
  final int? locationId;
  final _Breadcrumb? parent;
}

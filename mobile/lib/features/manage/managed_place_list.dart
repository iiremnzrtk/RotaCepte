import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../l10n/app_localizations.dart';
import '../discover/data/place.dart';
import '../discover/discover_providers.dart';
import '../discover/widgets/place_labels.dart';

/// Aranabilir mekân listesi. [header] listeyle birlikte kayar.
class ManagedPlaceList extends ConsumerStatefulWidget {
  const ManagedPlaceList({required this.header, required this.onTap, super.key});

  final Widget header;
  final ValueChanged<Place> onTap;

  @override
  ConsumerState<ManagedPlaceList> createState() => _ManagedPlaceListState();
}

class _ManagedPlaceListState extends ConsumerState<ManagedPlaceList> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final places = ref.watch(placesProvider);
    final matches = filterPlaces(places.value ?? const [], query: _query);
    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(placesProvider);
        // Hata aşağıda, listenin yerinde gösterilir.
        await ref.read(placesProvider.future).then<void>((_) {}, onError: (_) {});
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        children: [
          widget.header,
          const SizedBox(height: 16),
          TextField(
            onChanged: (query) => setState(() => _query = query),
            decoration: InputDecoration(
              labelText: l10n.searchHint,
              prefixIcon: const Icon(Icons.search),
            ),
          ),
          const SizedBox(height: 8),
          if (places.hasValue)
            if (matches.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Text(l10n.emptyTitle),
              )
            else
              for (final place in matches)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(place.category.style.icon, color: AppColors.petrol),
                  title: Text(place.name.of(language)),
                  subtitle: Text(place.subtitle(l10n)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => widget.onTap(place),
                )
          else if (places.hasError) ...[
            Text(l10n.loadError),
            TextButton(onPressed: () => ref.invalidate(placesProvider), child: Text(l10n.retry)),
          ] else
            const Center(child: CircularProgressIndicator()),
        ],
      ),
    );
  }
}

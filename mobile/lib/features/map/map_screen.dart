import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../l10n/app_localizations.dart';
import '../discover/data/place.dart';
import '../discover/discover_providers.dart';
import '../discover/widgets/audio_guide_control.dart';
import '../discover/widgets/place_labels.dart';
import '../discover/widgets/transit_stop_tile.dart';
import '../guide/nearby_guide_controller.dart';
import '../location/location_controller.dart';
import '../location/location_service.dart';
import 'city_map.dart';
import 'map_providers.dart';
import 'transit_connections.dart';
import 'transit_guide_sheet.dart';

/// Harita ekran okuyucuya kapalıdır; aynı bilgiler alttaki panelde metindir.
class MapScreen extends ConsumerWidget {
  const MapScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final location = ref.watch(locationProvider);
    final places = ref.watch(mapPlacesProvider).value ?? const <Place>[];
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.tabMap),
        actions: [
          IconButton(
            tooltip: 'Nereye Nasıl Gidilir?',
            icon: const Icon(Icons.alt_route),
            onPressed: () => showTransitGuideSheet(context),
          ),
          IconButton(
            tooltip: location.active ? l10n.hideLocation : l10n.showLocation,
            icon: Icon(location.active ? Icons.my_location : Icons.location_searching),
            onPressed: () => _toggleLocation(context, ref),
          ),
          IconButton(
            tooltip: l10n.offlinePacks,
            icon: const Icon(Icons.download_for_offline_outlined),
            onPressed: () => context.push(Routes.offline),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            flex: 11,
            child: Semantics(
              label: l10n.mapLabel(places.length),
              excludeSemantics: true,
              child: ref.watch(cityMapBuilderProvider)(
                places: places,
                selected: ref.watch(selectedPlaceProvider).value,
                user: location.fix?.point,
                onPlaceTap: ref.read(mapViewProvider.notifier).select,
              ),
            ),
          ),
          Container(
            width: double.infinity,
            color: AppColors.surface,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Text(
              mapAttribution,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.muted),
            ),
          ),
          const Divider(),
          const Expanded(flex: 9, child: _Panel()),
        ],
      ),
    );
  }

  Future<void> _toggleLocation(BuildContext context, WidgetRef ref) async {
    final controller = ref.read(locationProvider.notifier);
    if (ref.read(locationProvider).active) return controller.stop();
    if (!await controller.start() && context.mounted) _explainLocation(context, ref);
  }
}

void _explainLocation(BuildContext context, WidgetRef ref) {
  final l10n = AppLocalizations.of(context);
  final access = ref.read(locationProvider).access;
  final service = ref.read(locationServiceProvider);
  final (message, canOpenSettings) = switch (access) {
    LocationAccess.deniedForever => (l10n.locationDeniedForever, true),
    LocationAccess.serviceOff => (l10n.locationServiceOff, true),
    _ => (l10n.locationDenied, false),
  };
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        action: canOpenSettings
            ? SnackBarAction(
                label: l10n.openSettings,
                onPressed: () => unawaited(service.openSettings()),
              )
            : null,
      ),
    );
}

class _Panel extends ConsumerWidget {
  const _Panel();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final view = ref.watch(mapViewProvider);
    final places = ref.watch(mapPlacesProvider);
    final nearby = ref.watch(nearbyGuideProvider).place;
    final language = Localizations.localeOf(context).languageCode;
    // Anahtar, seçim değişince listeyi başa sarar.
    return ListView(
      key: ValueKey((view.pack?.route.id, view.selectedId)),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        if (nearby != null && nearby.id != view.selectedId) _NearbyBanner(nearby),
        if (view.selectedId != null)
          const _SelectedPlace()
        else ...[
          if (view.pack case final pack?)
            _TitleRow(
              title: pack.route.name.of(language),
              closeTooltip: l10n.closeRoute,
              onClose: () => ref.read(mapViewProvider.notifier).openPack(null),
            ),
          const _NearbySwitch(),
          const Divider(),
          ...switch (places) {
            AsyncValue(value: final items?) => [for (final place in items) _PlaceTile(place)],
            AsyncValue(hasError: true) => [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(l10n.loadError),
              ),
              OutlinedButton(
                onPressed: () => ref.invalidate(placesProvider),
                child: Text(l10n.retry),
              ),
            ],
            _ => const [_Loading()],
          },
        ],
      ],
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.all(24),
    child: Center(child: CircularProgressIndicator()),
  );
}

class _TitleRow extends StatelessWidget {
  const _TitleRow({required this.title, required this.closeTooltip, required this.onClose});

  final String title;
  final String closeTooltip;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(title, style: Theme.of(context).textTheme.titleLarge),
          ),
        ),
        IconButton(tooltip: closeTooltip, icon: const Icon(Icons.close), onPressed: onClose),
      ],
    );
  }
}

class _NearbySwitch extends ConsumerWidget {
  const _NearbySwitch();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(l10n.nearbyGuide),
      subtitle: Text(l10n.nearbyGuideBody),
      value: ref.watch(nearbyGuideProvider.select((state) => state.enabled)),
      onChanged: (enabled) async {
        final controller = ref.read(nearbyGuideProvider.notifier);
        if (!enabled) return controller.disable();
        if (!await controller.enable() && context.mounted) _explainLocation(context, ref);
      },
    );
  }
}

class _NearbyBanner extends ConsumerWidget {
  const _NearbyBanner(this.place);

  final Place place;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final name = place.name.of(Localizations.localeOf(context).languageCode);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Semantics(
        liveRegion: true,
        child: Material(
          color: AppColors.petrolTint,
          borderRadius: BorderRadius.circular(12),
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            leading: const Icon(Icons.headphones, color: AppColors.petrol),
            title: Text(l10n.nearbyTitle(name)),
            subtitle: Text(l10n.nearbyBody),
            onTap: () => ref.read(mapViewProvider.notifier).showPlace(place.id),
          ),
        ),
      ),
    );
  }
}

class _PlaceTile extends ConsumerWidget {
  const _PlaceTile(this.place);

  final Place place;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final style = place.category.style;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(style.icon, color: style.color),
      title: Text(place.name.of(Localizations.localeOf(context).languageCode)),
      subtitle: Text(place.subtitle(AppLocalizations.of(context))),
      onTap: () => ref.read(mapViewProvider.notifier).select(place.id),
    );
  }
}

class _SelectedPlace extends ConsumerWidget {
  const _SelectedPlace();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final selected = ref.watch(selectedPlaceProvider);
    final place = selected.value;
    void close() => ref.read(mapViewProvider.notifier).select(null);
    if (place == null) {
      if (selected.isLoading && !selected.hasError) return const _Loading();
      return _TitleRow(
        title: selected.hasError ? l10n.loadError : l10n.placeNotFound,
        closeTooltip: l10n.closeSelection,
        onClose: close,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _TitleRow(
          title: place.name.of(Localizations.localeOf(context).languageCode),
          closeTooltip: l10n.closeSelection,
          onClose: close,
        ),
        Text(place.subtitle(l10n), style: text.bodyMedium?.copyWith(color: AppColors.muted)),
        const SizedBox(height: 8),
        if (place.transit.isEmpty)
          Text(l10n.noTransit)
        else ...[
          for (final connection in connectionsFor(place))
            TransitStopTile(connection.stop, transferTo: connection.transferTo),
          Text(l10n.connectionNote, style: text.bodySmall?.copyWith(color: AppColors.muted)),
        ],
        if (place.hasAudioGuide) ...[
          const SizedBox(height: 16),
          AudioGuideControl(key: ValueKey(place.id), place: place),
        ],
        const SizedBox(height: 16),
        OutlinedButton(
          onPressed: () => context.go(Routes.place(place.id)),
          child: Text(l10n.placeDetails),
        ),
      ],
    );
  }
}

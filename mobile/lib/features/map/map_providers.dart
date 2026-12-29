import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../discover/data/place.dart';
import '../discover/discover_providers.dart';
import '../offline/data/offline_pack.dart';

/// Haritada açık olan çevrimdışı rota; `null` ise bütün mekânlar görünür.
class MapView {
  const MapView({this.pack, this.selectedId});

  final OfflinePack? pack;
  final String? selectedId;
}

final mapViewProvider = NotifierProvider<MapViewController, MapView>(MapViewController.new);

class MapViewController extends Notifier<MapView> {
  @override
  MapView build() => const MapView();

  void select(String? placeId) => state = MapView(pack: state.pack, selectedId: placeId);

  void openPack(OfflinePack? pack) => state = MapView(pack: pack);

  /// Mekânı, açık rotada yoksa rotadan çıkarak gösterir.
  void showPlace(String placeId) {
    final inPack = state.pack?.places.any((place) => place.id == placeId) ?? false;
    state = MapView(pack: inPack ? state.pack : null, selectedId: placeId);
  }
}

final mapPlacesProvider = Provider<AsyncValue<List<Place>>>((ref) {
  final pack = ref.watch(mapViewProvider).pack;
  return pack != null ? AsyncData(pack.places) : ref.watch(placesProvider);
});

/// Seçili mekân, duraklarıyla birlikte.
final selectedPlaceProvider = Provider<AsyncValue<Place?>>((ref) {
  final view = ref.watch(mapViewProvider);
  final id = view.selectedId;
  if (id == null) return const AsyncData(null);
  final packed = view.pack?.places.where((place) => place.id == id).firstOrNull;
  return packed != null ? AsyncData(packed) : ref.watch(placeDetailProvider(id));
});

import '../../discover/data/place.dart';
import '../../profile/saved_routes.dart';

/// Cihaza indirilmiş rota: mekânlar, sesli rehber dosyaları ve harita bölgesi.
class OfflinePack {
  const OfflinePack({
    required this.route,
    required this.places,
    required this.audioFiles,
    required this.mapRegionId,
    required this.bytes,
  });

  factory OfflinePack.fromJson(Map<String, dynamic> json) => OfflinePack(
    route: SavedRoute.fromJson(json['route'] as Map<String, dynamic>),
    places: [
      for (final item in json['places'] as List<dynamic>)
        Place.fromJson(item as Map<String, dynamic>),
    ],
    audioFiles: (json['audioFiles'] as Map<String, dynamic>).cast<String, String>(),
    mapRegionId: json['mapRegionId'] as int,
    bytes: json['bytes'] as int,
  );

  final SavedRoute route;
  final List<Place> places;

  /// Mekân kimliği -> dosya adı. Tam yol saklanmaz; iOS güncellemede
  /// uygulama klasörünün yolunu değiştirir.
  final Map<String, String> audioFiles;
  final int mapRegionId;
  final int bytes;

  Map<String, dynamic> toJson() => {
    'route': route.toJson(),
    'places': [for (final place in places) place.toJson()],
    'audioFiles': audioFiles,
    'mapRegionId': mapRegionId,
    'bytes': bytes,
  };
}

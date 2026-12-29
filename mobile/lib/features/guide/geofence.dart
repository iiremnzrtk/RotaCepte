import '../discover/data/place.dart';
import '../location/location_service.dart';

/// Bir mekâna girişi bir kez bildirir. Çıkış yarıçapı daha geniştir; sınırda
/// oynayan GPS aynı mekânı tekrar tekrar tetiklemez.
class GeofenceTracker {
  static const enterRadius = 100.0;
  static const exitRadius = 160.0;

  /// Daha belirsiz ölçümler yok sayılır.
  static const maxAccuracy = 100.0;

  final _inside = <String>{};

  /// Bu ölçümle içine girilen mekânlar, yakından uzağa.
  List<Place> update(LocationFix fix, Iterable<Place> places) {
    if (fix.accuracyMeters > maxAccuracy) return const [];
    final entered = <(double, Place)>[];
    for (final place in places) {
      final distance = fix.point.distanceTo(place.location);
      if (distance > exitRadius) {
        _inside.remove(place.id);
      } else if (distance <= enterRadius && _inside.add(place.id)) {
        entered.add((distance, place));
      }
    }
    entered.sort((a, b) => a.$1.compareTo(b.$1));
    return [for (final (_, place) in entered) place];
  }

  void reset() => _inside.clear();
}

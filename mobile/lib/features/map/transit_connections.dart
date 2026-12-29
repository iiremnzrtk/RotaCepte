import '../../core/geo/geo_point.dart';
import '../discover/data/place.dart';

/// Haritada iki nokta arasındaki bağlantı. API hat güzergâhı vermediğinden
/// düz çizgidir.
class TransitConnection {
  const TransitConnection({required this.stop, required this.to, this.transferTo});

  final TransitStop stop;
  final GeoPoint to;

  /// Aktarma yapılan durak; `null` ise bağlantı mekâna yürüyüştür.
  final TransitStop? transferTo;
}

/// Her durağı mekâna, aktarma notunda mekâna daha yakın duran bir hat
/// geçiyorsa önce o hattın durağına bağlar.
List<TransitConnection> connectionsFor(Place place) => [
  for (final stop in place.transit)
    if (_transferTarget(stop, place) case final target?)
      TransitConnection(stop: stop, to: target.location, transferTo: target)
    else
      TransitConnection(stop: stop, to: place.location),
];

TransitStop? _transferTarget(TransitStop stop, Place place) {
  final note = stop.transferNote?.tr;
  if (note == null) return null;
  final distance = stop.location.distanceTo(place.location);
  TransitStop? best;
  for (final other in place.transit) {
    if (other.line == stop.line || !_mentions(note, other.line)) continue;
    final otherDistance = other.location.distanceTo(place.location);
    if (otherDistance >= distance) continue;
    if (best == null || otherDistance < best.location.distanceTo(place.location)) best = other;
  }
  return best;
}

/// "B1", "B12" içinde eşleşmez.
bool _mentions(String note, String line) =>
    RegExp('(?<![\\p{L}\\d])${RegExp.escape(line)}(?![\\p{L}\\d])', unicode: true).hasMatch(note);

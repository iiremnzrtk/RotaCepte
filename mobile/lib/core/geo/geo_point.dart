import 'dart:math' as math;

class GeoPoint {
  const GeoPoint(this.latitude, this.longitude);

  final double latitude;
  final double longitude;

  factory GeoPoint.fromJson(List<dynamic> json) =>
      GeoPoint((json[0] as num).toDouble(), (json[1] as num).toDouble());

  List<double> toJson() => [latitude, longitude];

  /// Kuş uçuşu mesafe (metre).
  double distanceTo(GeoPoint other) {
    const earthRadius = 6371000.0;
    double rad(double degrees) => degrees * math.pi / 180;
    final dLat = rad(other.latitude - latitude);
    final dLng = rad(other.longitude - longitude);
    final a =
        math.pow(math.sin(dLat / 2), 2) +
        math.cos(rad(latitude)) * math.cos(rad(other.latitude)) * math.pow(math.sin(dLng / 2), 2);
    return 2 * earthRadius * math.asin(math.min(1, math.sqrt(a)));
  }

  @override
  bool operator ==(Object other) =>
      other is GeoPoint && other.latitude == latitude && other.longitude == longitude;

  @override
  int get hashCode => Object.hash(latitude, longitude);
}

class GeoBounds {
  const GeoBounds({required this.southWest, required this.northEast});

  /// [points] boş olamaz. [paddingMeters] kutuyu her yöne genişletir.
  factory GeoBounds.around(Iterable<GeoPoint> points, {double paddingMeters = 0}) {
    final lats = points.map((p) => p.latitude);
    final lngs = points.map((p) => p.longitude);
    final south = lats.reduce(math.min);
    final north = lats.reduce(math.max);
    final padLat = paddingMeters / 111320;
    final padLng = padLat / math.cos((south + north) / 2 * math.pi / 180);
    return GeoBounds(
      southWest: GeoPoint(south - padLat, lngs.reduce(math.min) - padLng),
      northEast: GeoPoint(north + padLat, lngs.reduce(math.max) + padLng),
    );
  }

  final GeoPoint southWest;
  final GeoPoint northEast;

  /// Kutunun [minZoom]-[maxZoom] arasında kapladığı harita karosu sayısı.
  int tileCount(int minZoom, int maxZoom) {
    var total = 0;
    for (var zoom = minZoom; zoom <= maxZoom; zoom++) {
      final n = 1 << zoom;
      int x(double lng) => ((lng + 180) / 360 * n).floor();
      int y(double lat) {
        final r = lat * math.pi / 180;
        return ((1 - math.log(math.tan(r) + 1 / math.cos(r)) / math.pi) / 2 * n).floor();
      }

      total +=
          (x(northEast.longitude) - x(southWest.longitude) + 1) *
          (y(southWest.latitude) - y(northEast.latitude) + 1);
    }
    return total;
  }
}

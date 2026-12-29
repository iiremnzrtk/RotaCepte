import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:rotacepte/core/geo/geo_point.dart';
import 'package:rotacepte/features/discover/data/mock_places.dart';
import 'package:rotacepte/features/discover/data/place.dart';
import 'package:rotacepte/features/guide/geofence.dart';
import 'package:rotacepte/features/location/location_service.dart';
import 'package:rotacepte/features/map/map_geojson.dart';
import 'package:rotacepte/features/map/transit_connections.dart';
import 'package:rotacepte/features/offline/data/map_region_downloader.dart';

Place place(String id) => mockPlaces.singleWhere((place) => place.id == id);

/// Hedefin [meters] kuzeyindeki ölçüm.
LocationFix north(GeoPoint target, double meters, {double accuracy = 10}) => LocationFix(
  GeoPoint(target.latitude + meters / 111195, target.longitude),
  accuracyMeters: accuracy,
);

void main() {
  test('mesafe hesabı', () {
    expect(const GeoPoint(41, 32).distanceTo(const GeoPoint(42, 32)), closeTo(111195, 5));
    expect(const GeoPoint(60, 0).distanceTo(const GeoPoint(60, 1)), closeTo(55597, 60));
  });

  group('geofence', () {
    final target = place('kale-terasi');
    final sights = [target, place('kent-muzesi')];

    test('girişte bir kez tetikler, sınırdaki oynamada yinelemez', () {
      final tracker = GeofenceTracker();
      expect(tracker.update(north(target.location, 200), sights), isEmpty);
      expect(tracker.update(north(target.location, 90), sights).single.id, target.id);
      expect(tracker.update(north(target.location, 130), sights), isEmpty);
      expect(tracker.update(north(target.location, 90), sights), isEmpty);
      expect(tracker.update(north(target.location, 170), sights), isEmpty);
      expect(tracker.update(north(target.location, 90), sights), hasLength(1));
    });

    test('belirsiz ölçümü yok sayar', () {
      final tracker = GeofenceTracker();
      expect(tracker.update(north(target.location, 5, accuracy: 300), sights), isEmpty);
      expect(tracker.update(north(target.location, 5), sights), hasLength(1));
    });
  });

  group('aktarma bağlantıları', () {
    test('uzak durak, notta geçen yakın hatta bağlanır', () {
      final connections = connectionsFor(place('kale-terasi'));
      expect(connections[0].stop.line, 'K2');
      expect(connections[0].transferTo, isNull);
      expect(connections[1].stop.line, 'M1');
      expect(connections[1].transferTo?.line, 'K2');
      expect(connections[1].to, connections[0].stop.location);
    });

    Place withNote(String note) => Place.fromJson({
      ...place('kale-terasi').toJson(),
      'transit': [
        for (final stop in place('kale-terasi').transit)
          {
            ...stop.toJson(),
            'transferNote': stop.line == 'M1' ? {'tr': note, 'en': note} : null,
          },
      ],
    });

    test('hat kodu başka bir kodun içinde eşleşmez', () {
      expect(connectionsFor(withNote('K21 hattına geçin'))[1].transferTo, isNull);
      expect(connectionsFor(withNote("K2'ye geçin"))[1].transferTo?.line, 'K2');
    });

    test('yakın durak uzaktakine bağlanmaz', () {
      final json = place('kale-terasi').toJson();
      final stops = (json['transit'] as List).cast<Map<String, dynamic>>();
      stops[0]['transferNote'] = {'tr': "M1 ile gelip K2'ye aktarma", 'en': ''};
      expect(connectionsFor(Place.fromJson(json))[0].transferTo, isNull);
    });
  });

  test('GeoJSON boylamı önce yazar ve kimliği taşır', () {
    final json = placesGeoJson([place('kale-terasi')], selectedId: 'kale-terasi', language: 'en');
    final feature = (json['features'] as List).single as Map<String, dynamic>;
    expect(feature['id'], 'kale-terasi');
    expect((feature['geometry'] as Map)['coordinates'], [32.3392, 41.6405]);
    expect((feature['properties'] as Map)['label'], 'Castle Viewpoint');
    expect(connectionsGeoJson(place('kale-terasi'), transfers: true)['features'], hasLength(1));
    expect(connectionsGeoJson(null, transfers: true)['features'], isEmpty);
  });

  test('mekân JSON gidiş dönüşünde değişmez', () {
    for (final item in mockPlaces) {
      final json = jsonEncode(item.toJson());
      expect(jsonEncode(Place.fromJson(jsonDecode(json) as Map<String, dynamic>).toJson()), json);
    }
  });

  group('çevrimdışı bölge', () {
    test('şehir bölgesi en ayrıntılı seviyede sınıra sığar', () {
      final bounds = GeoBounds.around(mockPlaces.map((p) => p.location), paddingMeters: 1000);
      expect(regionMaxZoom(bounds), 14);
      expect(bounds.tileCount(minRegionZoom, 14), lessThan(100));
    });

    test('geniş bölgede ayrıntı düşer, ülke boyu reddedilir', () {
      GeoBounds box(double size) =>
          GeoBounds(southWest: const GeoPoint(38, 30), northEast: GeoPoint(38 + size, 30 + size));
      final zoom = regionMaxZoom(box(2));
      expect(zoom, lessThan(14));
      expect(box(2).tileCount(minRegionZoom, zoom), lessThanOrEqualTo(maxRegionTiles));
      expect(() => regionMaxZoom(box(40)), throwsA(isA<MapRegionException>()));
    });
  });
}

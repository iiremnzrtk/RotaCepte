import 'package:maplibre_gl/maplibre_gl.dart' show MapLibreColorConversion;

import '../../core/geo/geo_point.dart';
import '../discover/data/place.dart';
import '../discover/widgets/place_labels.dart';
import 'transit_connections.dart';

typedef GeoJson = Map<String, dynamic>;

GeoJson placesGeoJson(
  List<Place> places, {
  required String? selectedId,
  required String language,
}) => _collection([
  for (final place in places)
    _point(place.location, id: place.id, {
      'label': place.name.of(language),
      'color': place.category.style.color.toHexStringRGB(),
      'radius': place.id == selectedId ? 12 : 8,
    }),
]);

GeoJson stopsGeoJson(Place? place) => _collection([
  for (final stop in place?.transit ?? const <TransitStop>[])
    _point(stop.location, {'label': '${stop.line} ${stop.stop}'}),
]);

GeoJson connectionsGeoJson(Place? place, {required bool transfers}) => _collection([
  if (place != null)
    for (final connection in connectionsFor(place))
      if ((connection.transferTo != null) == transfers)
        {
          'type': 'Feature',
          'properties': <String, dynamic>{},
          'geometry': {
            'type': 'LineString',
            'coordinates': [_lngLat(connection.stop.location), _lngLat(connection.to)],
          },
        },
]);

GeoJson userGeoJson(GeoPoint? user) => _collection([if (user != null) _point(user, const {})]);

GeoJson _collection(List<GeoJson> features) => {'type': 'FeatureCollection', 'features': features};

GeoJson _point(GeoPoint point, Map<String, dynamic> properties, {String? id}) => {
  'type': 'Feature',
  'id': ?id,
  'properties': {...properties, 'id': ?id},
  'geometry': {'type': 'Point', 'coordinates': _lngLat(point)},
};

// GeoJSON'da önce boylam gelir.
List<double> _lngLat(GeoPoint point) => [point.longitude, point.latitude];

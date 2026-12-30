import 'package:flutter_test/flutter_test.dart';
import 'package:rotacepte/core/geo/geo_point.dart';
import 'package:rotacepte/features/discover/data/mock_places.dart';
import 'package:rotacepte/features/discover/data/place.dart';
import 'package:rotacepte/features/discover/discover_providers.dart';

Place _sample(String id, String district, double lat, double lng) => Place(
  id: id,
  name: LocalizedText(tr: id, en: id),
  category: PlaceCategory.sights,
  district: district,
  description: const LocalizedText(tr: '', en: ''),
  rating: 4.5,
  reviewCount: 10,
  priceLevel: 1,
  location: GeoPoint(lat, lng),
  hours: const {},
);

void main() {
  test('şehir filtresi Ankara, Bartın, İzmir ve Kocaeli mekânlarını doğru ayırır', () {
    final ankara = _sample('ankara-1', 'Çankaya, Ankara', 39.92, 32.85);
    final izmir = _sample('izmir-1', 'Konak, İzmir', 38.42, 27.13);
    final kocaeli = _sample('kocaeli-1', 'İzmit, Kocaeli', 40.76, 29.94);
    final all = [ankara, ...mockPlaces.take(2), izmir, kocaeli];

    expect(filterPlaces(all, city: 'Ankara').single.id, 'ankara-1');
    expect(filterPlaces(all, city: 'Bartın'), hasLength(2));
    expect(filterPlaces(all, city: 'İzmir').single.id, 'izmir-1');
    expect(filterPlaces(all, city: 'Kocaeli').single.id, 'kocaeli-1');
  });

  test('şehir, adresin sonundaki ilden belirlenir', () {
    Place at(String district) =>
        Place.fromJson({...mockPlaces.first.toJson(), 'district': district});
    expect(cityOfPlace(at('Ankara Caddesi, Bornova, İzmir')), 'İzmir');
    expect(cityOfPlace(at('Kefken, Kandıra, Kocaeli')), 'Kocaeli');
    expect(cityOfPlace(at('Odunpazarı, Eskişehir')), 'Eskişehir');
  });

  test('semt filtresi gerçek Ankara ilçe adresleriyle çalışır', () {
    final cankaya = _sample('p1', 'Çankaya, Ankara', 39.92, 32.85);
    final altindag = _sample('p2', 'Altındağ, Ankara', 39.94, 32.86);
    expect(filterPlaces([cankaya, altindag], city: 'Ankara', district: 'Çankaya').single.id, 'p1');
    expect(filterPlaces([cankaya, altindag], city: 'Ankara', district: 'Altındağ').single.id, 'p2');
  });
}

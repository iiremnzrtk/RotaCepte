import 'package:flutter_test/flutter_test.dart';
import 'package:rotacepte/core/geo/geo_point.dart';
import 'package:rotacepte/features/discover/data/ankara_places.dart';
import 'package:rotacepte/features/discover/data/mock_places.dart';
import 'package:rotacepte/features/discover/data/place.dart';
import 'package:rotacepte/features/discover/discover_providers.dart';

void main() {
  test('Ankara kataloğu en az 1000 benzersiz mekân, fotoğraf ve saat içerir', () {
    expect(ankaraPlaces.length, greaterThanOrEqualTo(1000));

    final ids = ankaraPlaces.map((p) => p.id).toSet();
    expect(ids.length, ankaraPlaces.length);

    for (final place in ankaraPlaces) {
      expect(place.name.tr, isNotEmpty);
      expect(place.name.en, isNotEmpty);
      expect(place.district, isNotEmpty);
      expect(place.hours, isNotEmpty);
      expect(place.imageUrl, isNotNull);
      expect(place.imageUrl, isNotEmpty);
      expect(place.location.latitude, inInclusiveRange(39.5, 40.2));
      expect(place.location.longitude, inInclusiveRange(31.8, 33.2));
    }
  });

  test('Ankara mekanları tüm büyük semtleri, müzeleri, Aspava ve kuaförleri kapsar', () {
    final categories = ankaraPlaces.map((p) => p.category).toSet();
    expect(categories, containsAll(PlaceCategory.values));

    for (final semt in ['Kızılay', 'Tunalı', 'Bahçelievler', 'Altındağ', 'Keçiören']) {
      expect(
        ankaraPlaces.any((p) => p.district.contains(semt)),
        isTrue,
        reason: '$semt semti eksik',
      );
    }

    final museumCount = ankaraPlaces.where((p) => p.name.tr.contains('Müze')).length;
    expect(museumCount, greaterThanOrEqualTo(15));

    final aspavaCount = ankaraPlaces.where((p) => p.name.tr.contains('Aspava')).length;
    expect(aspavaCount, greaterThanOrEqualTo(30));

    final careCount = ankaraPlaces.where((p) => p.category == PlaceCategory.care).length;
    expect(careCount, greaterThanOrEqualTo(300));
  });

  test('şehir filtresi Ankara, Bartın ve İzmir mekânlarını doğru ayırır', () {
    final izmirSample = Place(
      id: 'izmir-test',
      name: const LocalizedText(tr: 'Saat Kulesi', en: 'Clock Tower'),
      category: PlaceCategory.sights,
      district: 'Konak',
      description: const LocalizedText(tr: '', en: ''),
      rating: 4.8,
      reviewCount: 10,
      priceLevel: 0,
      location: const GeoPoint(38.4189, 27.1287),
      hours: const {},
    );
    final all = [...ankaraPlaces.take(5), ...mockPlaces.take(2), izmirSample];
    expect(filterPlaces(all, city: 'Ankara'), hasLength(5));
    expect(filterPlaces(all, city: 'Bartın'), hasLength(2));
    expect(filterPlaces(all, city: 'İzmir').single.id, 'izmir-test');
  });

  test('şehir, adresin sonundaki ilden belirlenir', () {
    Place at(String district) =>
        Place.fromJson({...mockPlaces.first.toJson(), 'district': district});
    expect(cityOfPlace(at('Ankara Caddesi, Bornova, İzmir')), 'İzmir');
    expect(cityOfPlace(at('Kefken, Kandıra, Kocaeli')), 'Kocaeli');
    expect(cityOfPlace(at('Odunpazarı, Eskişehir')), 'Eskişehir');
  });
}

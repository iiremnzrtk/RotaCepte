import 'package:flutter_test/flutter_test.dart';
import 'package:rotacepte/core/geo/geo_point.dart';
import 'package:rotacepte/features/discover/data/mock_places.dart';
import 'package:rotacepte/features/discover/data/place.dart';
import 'package:rotacepte/features/discover/discover_providers.dart';

Place _place(Map<int, OpeningHours> hours) => Place(
  id: 'x',
  name: const LocalizedText(tr: 'X', en: 'X'),
  category: PlaceCategory.care,
  district: 'X',
  description: const LocalizedText(tr: '', en: ''),
  rating: 4,
  reviewCount: 1,
  priceLevel: 1,
  location: const GeoPoint(0, 0),
  hours: hours,
);

void main() {
  test('arama Türkçe karakter ve büyük harf ayırmaz', () {
    for (final query in ['cinar', 'ÇINAR', ' Çınar ']) {
      expect(filterPlaces(mockPlaces, query: query).single.id, 'cinar-kahvesi');
    }
  });

  test('kategori ve arama birlikte uygulanır', () {
    expect(
      filterPlaces(mockPlaces, category: PlaceCategory.care, query: 'liman').single.id,
      'nane-bakim',
    );
    expect(filterPlaces(mockPlaces, category: PlaceCategory.care), hasLength(2));
  });

  // 2026-12-28 pazartesi.
  test('açılış dahil, kapanış hariç', () {
    final place = _place({1: const OpeningHours(540, 1020)});
    expect(place.isOpenAt(DateTime(2026, 12, 28, 8, 59)), isFalse);
    expect(place.isOpenAt(DateTime(2026, 12, 28, 9)), isTrue);
    expect(place.isOpenAt(DateTime(2026, 12, 28, 17)), isFalse);
    expect(place.isOpenAt(DateTime(2026, 12, 29, 12)), isFalse);
  });

  test('gece yarısını aşan saatler ertesi güne sarkar', () {
    final place = _place({7: const OpeningHours(1080, 120)});
    expect(place.isOpenAt(DateTime(2026, 12, 27, 23)), isTrue);
    expect(place.isOpenAt(DateTime(2026, 12, 28, 1, 59)), isTrue);
    expect(place.isOpenAt(DateTime(2026, 12, 28, 2)), isFalse);
  });

  test('24:00 kapanışı gün sonuna kadar açık sayılır', () {
    final place = _place({1: const OpeningHours(480, 1440)});
    expect(place.isOpenAt(DateTime(2026, 12, 28, 23, 59)), isTrue);
    expect(place.isOpenAt(DateTime(2026, 12, 29, 0, 1)), isFalse);
    expect(place.hours[1]!.label, '08:00 – 00:00');
  });
}

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rotacepte/core/geo/geo_point.dart';
import 'package:rotacepte/features/discover/data/api_place_repository.dart';
import 'package:rotacepte/features/discover/data/place.dart';

Map<String, dynamic> summary(int id) => {
  'mekan_id': id,
  'kategori': {
    'kategori_id': 2,
    'kategori_adi': 'Gezi & Kültür',
    'modul_turu': 'gezi_kultur',
    'ikon_kodu': 'museum',
  },
  'mekan_adi': 'Kent Tarihi Müzesi',
  'aciklama': null,
  'adres': 'Müze Cad. No:4',
  'enlem': 41.6805,
  'boylam': 32.241,
  'fiyat_segmenti': '1',
  'kapak_foto_url': null,
  'ortalama_puan': 0,
  'yorum_sayisi': 0,
  'sesli_rehber_url': '/media/muze.mp3',
  'calisma_saatleri': [
    {'gun': 1, 'acilis': null, 'kapanis': null, 'kapali_mi': true},
    {'gun': 2, 'acilis': '09:00:00', 'kapanis': '18:30:00', 'kapali_mi': false},
  ],
  'mesafe_m': null,
};

http.Response json(Object body, [int status = 200]) => http.Response.bytes(
  utf8.encode(jsonEncode(body)),
  status,
  headers: {'content-type': 'application/json'},
);

ApiPlaceRepository repository(MockClientHandler handler) =>
    ApiPlaceRepository(Uri.parse('https://api.example/'), MockClient(handler));

void main() {
  test('detay: saat, spesiyal, durak ve aktarma okunur', () async {
    final place = await repository((request) async {
      expect(request.url.toString(), 'https://api.example/places/3');
      return json({
        ...summary(3)..remove('mesafe_m'),
        'spesiyaller': [
          {'spesiyal_id': 1, 'ad': 'Rehberli tur', 'aciklama': null, 'fiyat': 120.5},
          {'spesiyal_id': 2, 'ad': 'Sergi', 'aciklama': null, 'fiyat': null},
        ],
        'ulasim_hatlari': [
          {
            'hat_id': 1,
            'arac_turu': 'tren',
            'hat_kodu': 'T1',
            'durak_adi': 'Gar',
            'durak_enlem': 41.679,
            'durak_boylam': 32.244,
            'aktarma_bilgisi': 'Gardan B1 otobüsüne aktarma yapılır',
            'durak_mesafe_m': 300,
            'yurume_dakika': 4,
          },
        ],
      });
    }).fetchPlace('3');
    expect(place!.id, '3');
    expect(place.name.tr, 'Kent Tarihi Müzesi');
    expect(place.category, PlaceCategory.sights);
    expect(place.location, const GeoPoint(41.6805, 32.241));
    expect(place.hours.keys, [2]);
    expect(place.hours[2]!.label, '09:00 – 18:30');
    expect(place.audioGuideUrl.toString(), 'https://api.example/media/muze.mp3');
    expect(place.specials.first.priceTry, 120.5);
    expect(place.specials.last.priceTry, isNull);
    expect(place.transit.single.type, TransitType.train);
    expect(place.transit.single.transferNote!.tr, contains('B1'));
  });

  test('saat girilmemesi ile her gün kapalı olması ayrılır', () async {
    Future<Place?> fetch(List<Object> hours) =>
        repository((_) async => json({...summary(3), 'calisma_saatleri': hours})).fetchPlace('3');
    final unknown = (await fetch([]))!;
    expect(unknown.hoursKnown, isFalse);
    expect(Place.fromJson(unknown.toJson()).hoursKnown, isFalse);
    expect(unknown.copyWith(hours: {}).hoursKnown, isTrue);
    final closed = (await fetch([
      for (var day = 1; day <= 7; day++)
        {'gun': day, 'acilis': null, 'kapanis': null, 'kapali_mi': true},
    ]))!;
    expect(closed.hours, isEmpty);
    expect(closed.hoursKnown, isTrue);
  });

  test('kapak fotoğrafının sahibi adresten okunur, bozuk adres yok sayılır', () async {
    Future<Place?> fetch(String? url) =>
        repository((_) async => json({...summary(3), 'kapak_foto_url': url})).fetchPlace('3');
    final place = (await fetch('https://foto.example/a.jpg#Ay%C5%9Fe, CC BY-SA 4.0'))!;
    expect(place.coverCredit, 'Ayşe, CC BY-SA 4.0');
    final copy = Place.fromJson(place.toJson()).copyWith(priceLevel: 1);
    expect(copy.coverUrl, place.coverUrl);
    expect(copy.coverCredit, place.coverCredit);
    for (final url in [null, '', 'foto.jpg', 'http://foto.example/a.jpg']) {
      expect((await fetch(url))!.coverUrl, isNull, reason: '$url');
    }
  });

  test('liste bütün sayfaları toplar', () async {
    final pages = <String?>[];
    final places = await repository((request) async {
      final page = request.url.queryParameters['sayfa'];
      pages.add(page);
      return json({
        'toplam': 3,
        'sayfa': int.parse(page!),
        'sayfa_boyutu': 2,
        'sonuclar': page == '1' ? [summary(1), summary(2)] : [summary(3)],
      });
    }).fetchPlaces();
    expect(pages, ['1', '2']);
    expect(places.map((place) => place.id), ['1', '2', '3']);
    expect(places.first.distanceMeters, isNull);
  });

  test('404 null, sunucu hatası istisna', () async {
    expect(await repository((_) async => json({}, 404)).fetchPlace('9'), isNull);
    await expectLater(
      repository((_) async => json({}, 500)).fetchPlaces(),
      throwsA(isA<http.ClientException>()),
    );
  });
}

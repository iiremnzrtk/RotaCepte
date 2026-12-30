import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rotacepte/core/geo/geo_point.dart';
import 'package:rotacepte/core/network/api_client.dart';
import 'package:rotacepte/core/router/app_router.dart';
import 'package:rotacepte/features/auth/auth_controller.dart';
import 'package:rotacepte/features/auth/data/api_auth_repository.dart';
import 'package:rotacepte/features/auth/data/auth_repository.dart';
import 'package:rotacepte/features/discover/data/api_place_repository.dart';
import 'package:rotacepte/features/discover/data/place.dart';
import 'package:rotacepte/features/manage/admin_screen.dart';
import 'package:rotacepte/features/manage/data/admin_repository.dart';
import 'package:rotacepte/features/manage/data/business_repository.dart';
import 'package:rotacepte/features/reviews/data/review.dart';
import 'package:rotacepte/features/reviews/data/review_photo.dart';
import 'package:rotacepte/features/reviews/data/review_repository.dart';

import 'support.dart';

Map<String, Object?> reviewJson(int id, {String status = 'yayinda', String? photo}) => {
  'yorum_id': id,
  'mekan_id': 3,
  'kullanici_id': 12,
  'puan': 4,
  'yorum_metni': null,
  'foto_url': photo,
  'tarih': '2026-12-20T10:00:00Z',
  'durum': status,
  'isletme_yaniti': null,
  'yanit_tarihi': null,
};

Map<String, Object?> placeJson(int id, {int reviews = 0}) => {
  'mekan_id': id,
  'kategori': {'kategori_id': 5, 'kategori_adi': 'Müze', 'modul_turu': 'gezi'},
  'mekan_adi': 'Kent Müzesi',
  'aciklama': 'Eski konak',
  'adres': null,
  'enlem': 41.5,
  'boylam': 32.5,
  'fiyat_segmenti': '1',
  'kapak_foto_url': null,
  'ortalama_puan': 4.0,
  'yorum_sayisi': reviews,
  'sesli_rehber_url': null,
  'calisma_saatleri': <Object?>[],
  'spesiyaller': <Object?>[],
  'ulasim_hatlari': [
    {
      'hat_id': 9,
      'arac_turu': 'metro',
      'hat_kodu': 'M1',
      'durak_adi': 'Meydan',
      'durak_enlem': 41.6,
      'durak_boylam': 32.6,
      'aktarma_bilgisi': 'B1 otobüsü',
      'durak_mesafe_m': 100,
      'yurume_dakika': 2,
    },
  ],
};

/// Yanıtlar `docs/api/openapi.json` (Faz 9) biçimindedir.
void main() {
  late List<http.Request> requests;
  final base = Uri.parse('https://api.example/');

  http.Client client(Map<String, Object?> responses) {
    requests = [];
    return MockClient((request) async {
      requests.add(request);
      final path = request.url.path + (request.url.hasQuery ? '?${request.url.query}' : '');
      final body = responses['${request.method} $path'];
      return http.Response.bytes(body == null ? [] : utf8.encode(jsonEncode(body)), 200);
    });
  }

  ApiClient api(Map<String, Object?> responses) =>
      ApiClient(base, client(responses), MemoryTokenStorage()..token = 'jwt');

  ApiAdminRepository admin(Map<String, Object?> responses) {
    final http = client(responses);
    final api = ApiClient(base, http, MemoryTokenStorage()..token = 'jwt');
    return ApiAdminRepository(api, ApiPlaceRepository(base, http), ApiReviewRepository(api));
  }

  Object? body([int index = 0]) => jsonDecode(requests[index].body);

  group('yorum', () {
    test('liste, boş alanlar ve göreli fotoğraf adresi', () async {
      final page = await ApiReviewRepository(
        api({
          'GET /places/3/reviews?sayfa=2&sayfa_boyutu=20': {
            'toplam': 21,
            'sayfa': 2,
            'sayfa_boyutu': 20,
            'ogeler': [reviewJson(7, photo: '/media/a.jpg')],
          },
        }),
      ).fetch('3', page: 2);
      expect(page.total, 21);
      final review = page.items.single;
      expect((review.id, review.placeId, review.userId, review.rating), ('7', '3', '12', 4));
      expect((review.text, review.reply, review.visible), ('', '', true));
      expect('${review.photo}', 'https://api.example/media/a.jpg');
    });

    test('ekleme, düzenleme ve bildirme gövdeleri', () async {
      final repository = ApiReviewRepository(
        api({'POST /places/3/reviews': reviewJson(7), 'PATCH /reviews/7': reviewJson(7)}),
      );
      await repository.create('3', rating: 4, text: 'Güzel');
      await repository.update('7', rating: 5, text: '');
      await repository.report('7', 'Reklam');
      expect(body(), {'puan': 4, 'yorum_metni': 'Güzel'});
      expect(body(1), {'puan': 5, 'yorum_metni': ''});
      expect(requests[2].url.path, '/reviews/7/report');
      expect(body(2), {'sebep': 'Reklam'});
      expect(requests.first.headers['Authorization'], 'Bearer jwt');
    });

    test('fotoğraf içerik türüyle yüklenir', () async {
      await ApiReviewRepository(api({'POST /reviews/7/photo': reviewJson(7)}))
          .addPhoto('7', ReviewPhoto(tinyPng));
      final sent = latin1.decode(requests.single.bodyBytes);
      expect(sent, contains('name="photo"; filename="yorum.png"'));
      expect(sent.toLowerCase(), contains('content-type: image/png'));
    });

    test('fotoğraf türü ve boyutu yüklemeden önce denetlenir', () {
      Matcher problem(PhotoProblem problem) =>
          throwsA(isA<PhotoException>().having((e) => e.problem, 'problem', problem));
      final jpeg = Uint8List(ReviewPhoto.maxBytes)..setAll(0, [0xFF, 0xD8, 0xFF]);
      expect(ReviewPhoto(jpeg).subtype, 'jpeg');
      final large = Uint8List(ReviewPhoto.maxBytes + 1)..setAll(0, [0xFF, 0xD8, 0xFF]);
      expect(() => ReviewPhoto(large), problem(PhotoProblem.tooLarge));
      expect(() => ReviewPhoto(utf8.encode('GIF89a')), problem(PhotoProblem.unsupported));
      expect(() => ReviewPhoto(Uint8List(0)), problem(PhotoProblem.unsupported));
    });
  });

  test('işletme: yedi gün, spesiyaller ve yanıt', () async {
    final repository = ApiBusinessRepository(api({}));
    await repository.updateHours('3', {1: const OpeningHours(9 * 60 + 30, 24 * 60)});
    await repository.updateSpecials('3', const [
      Special(LocalizedText.same('Çay'), 12.5, description: 'Demlik'),
      Special(LocalizedText.same('Simit'), null),
    ]);
    await repository.reply('7', 'Teşekkürler');
    expect(requests.map((r) => '${r.method} ${r.url.path}'), [
      'PUT /business/places/3/hours',
      'PUT /business/places/3/specials',
      'POST /business/reviews/7/reply',
    ]);
    final hours = body()! as List<dynamic>;
    expect(hours, hasLength(7));
    expect(hours[0], {'gun': 1, 'acilis': '09:30:00', 'kapanis': '00:00:00', 'kapali_mi': false});
    expect(hours[6], {'gun': 7, 'acilis': null, 'kapanis': null, 'kapali_mi': true});
    expect(body(1), [
      {'ad': 'Çay', 'aciklama': 'Demlik', 'fiyat': 12.5},
      {'ad': 'Simit', 'aciklama': null, 'fiyat': null},
    ]);
    expect(body(2), {'yanit': 'Teşekkürler'});
  });

  group('yönetici', () {
    test('mekân güncellemesi yalnızca değişeni gönderir', () async {
      final repository = admin({'GET /places/3': placeJson(3)});
      final place = await repository.fetchPlace('3');
      await repository.updatePlace(place, place.data);
      expect(requests, hasLength(1), reason: 'değişiklik yoksa istek gitmez');
      await repository.updatePlace(
        place,
        const PlaceInput(
          name: 'Kent Müzesi',
          categoryId: 5,
          location: GeoPoint(41.5, 32.5),
          priceLevel: 2,
          ownerId: 12,
        ),
      );
      expect(requests.last.method, 'PATCH');
      expect(body(1), {'fiyat_segmenti': '2', 'aciklama': null, 'sahip_id': 12});

      final line = place.lines.single;
      expect((line.id, line.data.type, line.data.code), ('9', TransitType.metro, 'M1'));
      await repository.updateLine(
        line,
        const LineInput(
          type: TransitType.train,
          code: 'M1',
          stop: 'Meydan',
          location: GeoPoint(41.6, 32.6),
          transferNote: 'B1 otobüsü',
        ),
      );
      expect(requests.last.url.path, '/admin/transit/9');
      expect(body(2), {'arac_turu': 'tren'});
    });

    test('hat eklerken mekân kimliği sayı olarak gider', () async {
      await admin({}).createLine(
        '3',
        const LineInput(type: TransitType.bus, code: 'B1', stop: 'Gar', location: GeoPoint(41, 32)),
      );
      expect(body(), {
        'mekan_id': 3,
        'arac_turu': 'otobus',
        'hat_kodu': 'B1',
        'durak_adi': 'Gar',
        'durak_enlem': 41.0,
        'durak_boylam': 32.0,
        'aktarma_bilgisi': null,
      });
    });

    test('raporlanan yorum mekânlarda aranır, sonra gizlenir', () async {
      final repository = admin({
        'GET /places?sayfa=1&sayfa_boyutu=100': {
          'toplam': 2,
          'sonuclar': [placeJson(2), placeJson(3, reviews: 1)],
        },
        'GET /places/3/reviews?sayfa=1&sayfa_boyutu=20': {
          'toplam': 1,
          'ogeler': [reviewJson(7)],
        },
        'PATCH /admin/reviews/7': reviewJson(7, status: 'gizli'),
      });
      expect((await repository.findReview('7'))!.id, '7');
      expect(requests, hasLength(2), reason: 'yorumu olmayan mekân sorulmaz');
      expect(await repository.findReview('8'), isNull);
      final hidden = await repository.setReviewVisible('7', visible: false);
      expect(hidden.visible, isFalse);
      expect(jsonDecode(requests.last.body), {'durum': 'gizli'});
    });

    test('raporlar yoruma göre birleşir, bekleyen önce gelir', () {
      ReviewReport report(String id, String review, {bool pending = false}) => ReviewReport(
        id: id,
        reviewId: review,
        reason: 'x',
        pending: pending,
        date: DateTime(2026),
      );
      final groups = groupReports([
        report('1', 'a'),
        report('2', 'b'),
        report('3', 'b', pending: true),
      ]);
      expect(groups.map((group) => group.first.reviewId), ['b', 'a']);
      expect(groups.first, hasLength(2));
    });
  });

  test('rol hesaptan okunur, yönetim ekranları role göre açılır', () async {
    final user = await ApiAuthRepository(
      api({
        'GET /users/me': {
          'kullanici_id': 12,
          'ad_soyad': 'Deniz',
          'eposta': 'd@ornek.com',
          'rol': 'mod',
        },
      }),
    ).me('jwt');
    expect((user.id, user.role), ('12', UserRole.business));

    String? redirect(String location, UserRole role) => resolveRedirect(
      location: location,
      hasLocale: true,
      session: SignedIn(AppUser(id: '1', name: 'a', email: 'b', role: role)),
    );
    expect(redirect('/business/3', UserRole.business), isNull);
    expect(redirect('/admin', UserRole.business), Routes.home);
    expect(redirect('/admin/place/3', UserRole.tourist), Routes.home);
    expect(redirect('/admin/new', UserRole.admin), isNull);
    expect(redirect('/business/3', UserRole.admin), isNull);
    expect(redirect('/business', UserRole.admin), Routes.home);
    expect(redirect('/business/3', UserRole.tourist), Routes.home);
    expect(
      resolveRedirect(location: '/business', hasLocale: true, session: const GuestSession()),
      Routes.home,
    );
  });
}

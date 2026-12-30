import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rotacepte/core/geo/geo_point.dart';
import 'package:rotacepte/core/network/api_client.dart';
import 'package:rotacepte/core/storage/token_storage.dart';
import 'package:rotacepte/features/assistant/data/assistant_service.dart';
import 'package:rotacepte/features/assistant/data/voice.dart';
import 'package:rotacepte/features/auth/auth_controller.dart';
import 'package:rotacepte/features/auth/data/api_auth_repository.dart';
import 'package:rotacepte/features/auth/data/auth_repository.dart';
import 'package:rotacepte/features/guide/guide_narration.dart';
import 'package:rotacepte/features/planner/data/route_repository.dart';
import 'package:rotacepte/features/profile/saved_routes.dart';

import 'support.dart';

/// Yanıtlar `docs/api/openapi.json` (Faz 4 ve Faz 5) biçimindedir.
void main() {
  late List<http.Request> requests;
  final storage = MemoryTokenStorage()..token = 'jwt';

  ApiClient api(Map<String, (int, Object?)> responses) {
    requests = [];
    return ApiClient(
      Uri.parse('https://api.example/v1/'),
      MockClient((request) async {
        requests.add(request);
        final (status, body) = responses['${request.method} ${request.url.path}']!;
        return http.Response.bytes(body == null ? [] : utf8.encode(jsonEncode(body)), status);
      }),
      storage,
    );
  }

  Map<String, dynamic> body(http.Request request) =>
      jsonDecode(request.body) as Map<String, dynamic>;

  Matcher throwsStatus(int status) =>
      throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', status));

  test('sesli rehber: dil gider, ses adresi tamamlanır, hata iletilir', () async {
    const path = 'GET /v1/places/3/audio-guide';
    final uri = await ApiGuideNarration(
      api({
        path: (
          200,
          {
            'mekan_id': 3,
            'mekan_adi': 'Müze',
            'dil': 'en',
            'metin': 'Welcome.',
            'ses_url': '/places/3/audio-guide/file?lang=en',
            'onbellekten': false,
          },
        ),
      }),
    ).prepare('3', language: 'en');
    expect(requests.single.url.query, 'lang=en');
    expect(uri.toString(), 'https://api.example/places/3/audio-guide/file?lang=en');
    await expectLater(
      ApiGuideNarration(api({path: (503, null)})).prepare('3', language: 'tr'),
      throwsStatus(503),
    );
  });

  test('sohbet: sözleşme alanları, geçmiş sınırı ve kaynaklar', () async {
    final service = ApiAssistantService(
      api({
        'POST /v1/ai/chat': (
          200,
          {
            'yanit': 'Kale açık.',
            'dil': 'tr',
            'kaynaklar': [
              {'mekan_id': 7, 'mekan_adi': 'Kale'},
            ],
          },
        ),
      }),
    );
    final answer = await service.chat(
      message: 'Kale açık mı?',
      history: [for (var i = 0; i < 12; i++) (fromUser: i.isEven, text: 'ileti $i')],
      language: 'tr',
      location: const GeoPoint(38.4, 27.1),
    );
    expect(answer.text, 'Kale açık.');
    expect(answer.sources, [(id: '7', name: 'Kale')]);
    expect(requests.single.headers['Authorization'], 'Bearer jwt');
    final sent = body(requests.single);
    expect(sent['gecmis'], hasLength(10));
    expect((sent['gecmis'] as List).first, {'rol': 'kullanici', 'metin': 'ileti 2'});
    expect((sent['enlem'], sent['boylam'], sent['dil']), (38.4, 27.1, 'tr'));
  });

  test('konum bilinmiyorsa gönderilmez, 429 iletilir', () async {
    final service = ApiAssistantService(api({'POST /v1/ai/chat': (429, null)}));
    await expectLater(
      service.chat(message: 'a', history: const [], language: 'en'),
      throwsStatus(429),
    );
    expect(body(requests.single).keys, isNot(contains('enlem')));
  });

  test('çeviri yönü gönderilir', () async {
    final service = ApiAssistantService(
      api({
        'POST /v1/ai/translate': (200, {'ceviri': 'Hello', 'kaynak_dil': 'tr', 'hedef_dil': 'en'}),
      }),
    );
    expect(await service.translate('Merhaba', from: 'tr', to: 'en'), 'Hello');
    expect(body(requests.single), {'metin': 'Merhaba', 'kaynak_dil': 'tr', 'hedef_dil': 'en'});
  });

  test('STT kaydı WAV olarak yükler; sunucunun yedek metnini soru saymaz', () async {
    final wav = wavFromPcm16(Uint8List.fromList([1, 2, 3, 4]), sampleRate: 16000);
    final ok = ApiAssistantService(
      api({
        'POST /v1/ai/stt': (200, {'metin': ' Müze nerede? ', 'dil': 'tr', 'kaynak': 'gemini'}),
      }),
    );
    expect(await ok.transcribe(wav, language: 'tr'), 'Müze nerede?');
    final sent = latin1.decode(requests.single.bodyBytes);
    expect(sent, contains('name="audio"'));
    expect(sent.toLowerCase(), contains('content-type: audio/wav'));
    expect(sent, contains('RIFF'));

    final fallback = ApiAssistantService(
      api({
        'POST /v1/ai/stt': (200, {'metin': '[Yerel yedek]', 'dil': 'tr', 'kaynak': 'yerel_yedek'}),
      }),
    );
    await expectLater(fallback.transcribe(wav, language: 'tr'), throwsStatus(503));
  });

  test('WAV başlığı doğru', () {
    final wav = wavFromPcm16(Uint8List(3200), sampleRate: 16000);
    final data = ByteData.sublistView(wav);
    expect(ascii.decode(wav.sublist(0, 4)), 'RIFF');
    expect(ascii.decode(wav.sublist(8, 16)), 'WAVEfmt ');
    expect(data.getUint32(4, Endian.little), wav.length - 8);
    expect(data.getUint32(24, Endian.little), 16000);
    expect(data.getUint32(40, Endian.little), 3200);
    expect(wav, hasLength(3244));
  });

  final routeJson = {
    'rota_id': 12,
    'kullanici_id': 1,
    'rota_basligi': '1 Günlük Rota',
    'gun_sayisi': 1,
    'butce': '2',
    'ilgi_alanlari': ['Tarih'],
    'cevrimdisi_paket': false,
    'olusturma_tarihi': '2026-12-29T10:00:00Z',
    'ai_program_json': {
      'rota_basligi': '1 Günlük Rota',
      'ozet': 'Özet',
      'kaynak': 'gemini',
      'gunler': [
        {
          'gun': 1,
          'tema': 'Tarih',
          'duraklar': [
            for (final id in [3, null, 5, 3])
              {
                'saat': '09:00',
                'mekan_id': id,
                'mekan_adi': 'Durak $id',
                'aktivite': 'Gez',
                'sure_dakika': 90,
                'notlar': null,
              },
          ],
        },
      ],
    },
  };

  test('rota üretimi ve listesi; program pakete yazılıp geri okunur', () async {
    final repository = ApiRouteRepository(
      api({
        'POST /v1/ai/routes/generate': (201, routeJson),
        'GET /v1/routes': (200, [routeJson]),
      }),
    );
    final route = await repository.generate(
      PlanRequest(
        days: 1,
        budget: 2,
        interests: const ['Tarih'],
        languageCode: 'tr',
        city: 'Kocaeli',
        startDate: DateTime(2027, 1, 4),
      ),
    );
    expect(body(requests.single), {
      'gun_sayisi': 1,
      'butce': '2',
      'ilgi_alanlari': ['Tarih'],
      'dil': 'tr',
      'il': 'Kocaeli',
      'baslangic_tarihi': '2027-01-04',
    });
    expect(route.id, '12');
    expect(route.placeIds, ['3', '5']);
    expect(route.stops, 4);

    final stored = SavedRoute.fromJson(
      jsonDecode(jsonEncode(route.toJson())) as Map<String, dynamic>,
    );
    expect(stored.toJson(), route.toJson());
    expect((await repository.fetchRoutes()).single.toJson(), route.toJson());
  });

  group('giriş', () {
    const user = {'ad_soyad': 'Deniz Kaya', 'eposta': 'deniz@ornek.com'};

    test('giriş jetonu alır, profili o jetonla okur', () async {
      final result = await ApiAuthRepository(
        api({
          'POST /v1/auth/login': (200, {'access_token': 'yeni', 'token_type': 'bearer'}),
          'GET /v1/users/me': (200, user),
        }),
      ).login(email: 'deniz@ornek.com', password: 'parola123');
      expect((result.token, result.user.name), ('yeni', 'Deniz Kaya'));
      expect(requests.last.headers['Authorization'], 'Bearer yeni');
    });

    test('hata kodları', () async {
      final auth = ApiAuthRepository(
        api({'POST /v1/auth/login': (401, null), 'POST /v1/auth/register': (409, null)}),
      );
      Matcher throwsAuth(AuthError error) =>
          throwsA(isA<AuthException>().having((e) => e.error, 'error', error));
      await expectLater(
        auth.login(email: 'a@b.co', password: 'x'),
        throwsAuth(AuthError.invalidCredentials),
      );
      await expectLater(
        auth.register(
          name: 'Deniz',
          email: 'a@b.co',
          password: 'parola123',
          languageCode: 'tr',
          kvkkAcceptedAt: DateTime.utc(2026),
        ),
        throwsAuth(AuthError.emailTaken),
      );
    });

    test('açılışta 401 jetonu siler, sunucuya ulaşılamazsa jeton durur', () async {
      Future<(Session, String?)> open(int status) async {
        final tokens = MemoryTokenStorage()..token = 'jwt';
        final container = ProviderContainer.test(
          overrides: [
            tokenStorageProvider.overrideWithValue(tokens),
            authRepositoryProvider.overrideWithValue(
              ApiAuthRepository(api({'GET /v1/users/me': (status, null)})),
            ),
          ],
        );
        return (await container.read(authControllerProvider.future), tokens.token);
      }

      final (expired, noToken) = await open(401);
      expect(expired, isA<SignedOut>());
      expect(noToken, isNull);
      final (offline, token) = await open(503);
      expect(offline, isA<GuestSession>());
      expect(token, 'jwt');
    });
  });
}

import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../../../core/geo/geo_point.dart';
import '../../../core/network/api_client.dart';
import '../../discover/data/mock_places.dart';
import '../../discover/discover_providers.dart';

/// Yanıtta geçen mekân.
typedef ChatSource = ({String id, String name});

typedef ChatAnswer = ({String text, List<ChatSource> sources});

typedef ChatTurn = ({bool fromUser, String text});

/// Faz 4 ve 5 yapay zekâ uçlarının mobil karşılığı.
abstract interface class AssistantService {
  /// [history] eskiden yeniye, [message] hariç önceki iletilerdir.
  Future<ChatAnswer> chat({
    required String message,
    required List<ChatTurn> history,
    required String language,
    GeoPoint? location,
  });

  Future<String> translate(String text, {required String from, required String to});

  /// WAV kaydını yazıya çevirir; konuşma yoksa boş metin döner.
  Future<String> transcribe(Uint8List wav, {required String language});
}

class ApiAssistantService implements AssistantService {
  const ApiAssistantService(this._api);

  static const _timeout = Duration(seconds: 30);

  /// Sözleşme sınırları.
  static const _maxHistory = 10;
  static const _maxHistoryText = 4000;

  final ApiClient _api;

  @override
  Future<ChatAnswer> chat({
    required String message,
    required List<ChatTurn> history,
    required String language,
    GeoPoint? location,
  }) async {
    final recent = history.length > _maxHistory
        ? history.sublist(history.length - _maxHistory)
        : history;
    final json = await _api.send(
      'POST',
      'ai/chat',
      timeout: _timeout,
      body: {
        'mesaj': message,
        'gecmis': [
          for (final turn in recent)
            {
              'rol': turn.fromUser ? 'kullanici' : 'asistan',
              'metin': turn.text.length > _maxHistoryText
                  ? turn.text.substring(0, _maxHistoryText)
                  : turn.text,
            },
        ],
        'dil': language,
        'enlem': ?location?.latitude,
        'boylam': ?location?.longitude,
      },
    );
    final data = json! as Map<String, dynamic>;
    return (
      text: data['yanit'] as String,
      sources: [
        for (final place in (data['kaynaklar'] as List<dynamic>).cast<Map<String, dynamic>>())
          (id: '${place['mekan_id']}', name: place['mekan_adi'] as String),
      ],
    );
  }

  @override
  Future<String> translate(String text, {required String from, required String to}) async {
    final json = await _api.send(
      'POST',
      'ai/translate',
      timeout: _timeout,
      body: {'metin': text, 'kaynak_dil': from, 'hedef_dil': to},
    );
    return (json! as Map<String, dynamic>)['ceviri'] as String;
  }

  @override
  Future<String> transcribe(Uint8List wav, {required String language}) async {
    final json = await _api.upload(
      'ai/stt',
      timeout: const Duration(seconds: 40),
      fields: {'lang': language},
      file: http.MultipartFile.fromBytes(
        'audio',
        wav,
        filename: 'soru.wav',
        contentType: MediaType('audio', 'wav'),
      ),
    );
    final data = json! as Map<String, dynamic>;
    // Sunucu Gemini'ye ulaşamayınca konuşma yerine bir uyarı metni döndürür;
    // bu metin kullanıcının sorusuymuş gibi gönderilmemeli.
    if (data['kaynak'] != 'gemini') throw const ApiException(503);
    return (data['metin'] as String).trim();
  }
}

/// Sahte veri: örnek mekânlarla yanıtlar, gerçek çeviri yapmaz.
class MockAssistantService implements AssistantService {
  const MockAssistantService({this.delay = const Duration(milliseconds: 600)});

  final Duration delay;

  @override
  Future<ChatAnswer> chat({
    required String message,
    required List<ChatTurn> history,
    required String language,
    GeoPoint? location,
  }) async {
    await Future<void>.delayed(delay);
    final words = foldForSearch(message).split(RegExp('[^a-z0-9]+')).where((w) => w.length > 3);
    final matches = mockPlaces.where((place) {
      final text = foldForSearch(
        '${place.name.tr} ${place.name.en} ${place.description.tr} ${place.description.en}',
      );
      return words.any(text.contains);
    }).toList();
    final places = (matches.isEmpty ? mockPlaces : matches).take(2).toList();
    final names = places.map((place) => place.name.of(language)).join(', ');
    return (
      text: language == 'tr'
          ? 'Örnek yanıt: $names ilgini çekebilir.'
          : 'Sample answer: you might like $names.',
      sources: [for (final place in places) (id: place.id, name: place.name.of(language))],
    );
  }

  @override
  Future<String> translate(String text, {required String from, required String to}) async {
    await Future<void>.delayed(delay);
    return '[${from.toUpperCase()} → ${to.toUpperCase()}] $text';
  }

  @override
  Future<String> transcribe(Uint8List wav, {required String language}) async {
    await Future<void>.delayed(delay);
    return language == 'tr' ? 'Yakında müze var mı?' : 'Is there a museum nearby?';
  }
}

final assistantServiceProvider = Provider<AssistantService>((ref) {
  final api = ref.watch(apiClientProvider);
  return api == null ? const MockAssistantService() : ApiAssistantService(api);
});

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';
import '../../core/settings/locale_controller.dart';
import '../discover/data/place.dart';

/// Mekânın anlatımını uygulamanın dilinde hazırlatır.
abstract interface class GuideNarration {
  /// Ses dosyasının adresi. İlk istekte kayıt üretildiğinden uzun sürebilir.
  Future<Uri> prepare(String placeId, {required String language});
}

class ApiGuideNarration implements GuideNarration {
  const ApiGuideNarration(this._api);

  /// Sunucu önce metni, sonra sesi üretir; hazır kayıt hemen döner.
  static const _timeout = Duration(seconds: 60);

  final ApiClient _api;

  @override
  Future<Uri> prepare(String placeId, {required String language}) async {
    final json = await _api.send(
      'GET',
      'places/${Uri.encodeComponent(placeId)}/audio-guide?lang=$language',
      timeout: _timeout,
    );
    return _api.resolve((json! as Map<String, dynamic>)['ses_url'] as String);
  }
}

/// Sahte veri kullanılırken `null`.
final guideNarrationProvider = Provider<GuideNarration?>(
  (ref) => switch (ref.watch(apiClientProvider)) {
    final api? => ApiGuideNarration(api),
    null => null,
  },
);

final guideLanguageProvider = Provider<String>(
  (ref) => (ref.watch(localeProvider) ?? const Locale('tr')).languageCode,
);

/// Kaydı olmasa da gezi ve kültür mekânlarının anlatımı sunucuda hazırlanabilir.
bool canNarrate(Place place, GuideNarration? narration) =>
    place.audioGuideUrl != null || (narration != null && place.category == PlaceCategory.sights);

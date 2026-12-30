import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/config/app_config.dart';
import '../../../core/geo/geo_point.dart';
import 'place.dart';
import 'place_repository.dart';

/// `docs/api/openapi.json` içindeki `/places` uçlarını okur.
class ApiPlaceRepository implements PlaceRepository {
  const ApiPlaceRepository(this._baseUrl, this._client);

  static const _pageSize = 100;

  final Uri _baseUrl;
  final http.Client _client;

  @override
  Future<List<Place>> fetchPlaces() async {
    final places = <Place>[];
    for (var page = 1; ; page++) {
      final json = await _get('places', {'sayfa': '$page', 'sayfa_boyutu': '$_pageSize'});
      final results = json!['sonuclar'] as List<dynamic>;
      places.addAll(results.map((item) => _place(item as Map<String, dynamic>)));
      if (results.isEmpty || places.length >= (json['toplam'] as int)) return places;
    }
  }

  @override
  Future<Place?> fetchPlace(String id) async {
    final json = await _get('places/${Uri.encodeComponent(id)}');
    return json == null ? null : _place(json);
  }

  /// 404 için `null` döner.
  Future<Map<String, dynamic>?> _get(String path, [Map<String, String>? query]) async {
    final base = _baseUrl.toString().replaceFirst(RegExp(r'/+$'), '');
    final uri = Uri.parse('$base/$path').replace(queryParameters: query);
    final response = await _client.get(uri).timeout(serverTimeout);
    if (response.statusCode == 404) return null;
    if (response.statusCode != 200) {
      throw http.ClientException('HTTP ${response.statusCode}', uri);
    }
    return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
  }

  Place _place(Map<String, dynamic> json) {
    final audio = json['sesli_rehber_url'] as String?;
    return Place(
      id: '${json['mekan_id']}',
      name: LocalizedText.same(json['mekan_adi'] as String),
      category: switch ((json['kategori'] as Map<String, dynamic>)['modul_turu']) {
        'gastronomi' => PlaceCategory.gastronomy,
        'kisisel_bakim' => PlaceCategory.care,
        _ => PlaceCategory.sights,
      },
      district: json['adres'] as String? ?? '',
      description: LocalizedText.same(json['aciklama'] as String? ?? ''),
      rating: (json['ortalama_puan'] as num).toDouble(),
      reviewCount: json['yorum_sayisi'] as int,
      priceLevel: int.parse(json['fiyat_segmenti'] as String),
      distanceMeters: json['mesafe_m'] as int?,
      location: _point(json['enlem'], json['boylam']),
      hours: {
        for (final day in _list(json['calisma_saatleri']))
          if (day['kapali_mi'] == false && day['acilis'] != null && day['kapanis'] != null)
            day['gun'] as int: OpeningHours(
              _minutes(day['acilis'] as String),
              _minutes(day['kapanis'] as String),
            ),
      },
      hoursKnown: _list(json['calisma_saatleri']).isNotEmpty,
      specials: [
        for (final item in _list(json['spesiyaller']))
          Special(
            LocalizedText.same(item['ad'] as String),
            item['fiyat'] as num?,
            description: item['aciklama'] as String? ?? '',
          ),
      ],
      transit: [for (final line in _list(json['ulasim_hatlari'])) _stop(line)],
      audioGuideUrl: audio == null || audio.isEmpty ? null : _baseUrl.resolve(audio),
      coverUrl: _photo(json['kapak_foto_url'] as String?),
    );
  }

  /// Bozuk adres mekânı gizlemesin diye yok sayılır.
  static Uri? _photo(String? url) {
    final uri = Uri.tryParse(url ?? '');
    return uri != null && uri.isScheme('https') ? uri : null;
  }

  static TransitStop _stop(Map<String, dynamic> json) => TransitStop(
    type: switch (json['arac_turu']) {
      'metro' => TransitType.metro,
      'tren' => TransitType.train,
      _ => TransitType.bus,
    },
    line: json['hat_kodu'] as String,
    stop: json['durak_adi'] as String,
    walkMinutes: json['yurume_dakika'] as int,
    location: _point(json['durak_enlem'], json['durak_boylam']),
    transferNote: switch (json['aktarma_bilgisi']) {
      final String note when note.isNotEmpty => LocalizedText.same(note),
      _ => null,
    },
  );

  static List<Map<String, dynamic>> _list(Object? json) =>
      ((json ?? const <dynamic>[]) as List<dynamic>).cast<Map<String, dynamic>>();

  static GeoPoint _point(Object? lat, Object? lng) =>
      GeoPoint((lat! as num).toDouble(), (lng! as num).toDouble());

  static int _minutes(String time) {
    final parts = time.split(':');
    return int.parse(parts[0]) * 60 + int.parse(parts[1]);
  }
}

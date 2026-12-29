import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/geo/geo_point.dart';
import '../../../core/network/api_client.dart';
import '../../discover/data/place.dart';
import '../../discover/data/place_repository.dart';
import '../../reviews/data/review.dart';
import '../../reviews/data/review_repository.dart';

typedef ManagedCategory = ({int id, String name});

/// Mekân formunun alanları.
class PlaceInput {
  const PlaceInput({
    required this.name,
    required this.categoryId,
    required this.location,
    required this.priceLevel,
    this.description = '',
    this.address = '',
    this.coverUrl = '',
    this.ownerId,
  });

  final String name;
  final int categoryId;
  final GeoPoint location;

  /// 1-3.
  final int priceLevel;
  final String description;
  final String address;
  final String coverUrl;

  /// İşletme sahibinin hesap numarası. API mevcut sahibi bildirmediğinden
  /// okunurken `null` kalır, `null` gönderilmez.
  final int? ownerId;

  Map<String, Object?> toJson() => {
    'mekan_adi': name,
    'kategori_id': categoryId,
    'enlem': location.latitude,
    'boylam': location.longitude,
    'fiyat_segmenti': '$priceLevel',
    'aciklama': _orNull(description),
    'adres': _orNull(address),
    'kapak_foto_url': _orNull(coverUrl),
    'sahip_id': ?ownerId,
  };
}

/// Ulaşım hattı formunun alanları.
class LineInput {
  const LineInput({
    required this.type,
    required this.code,
    required this.stop,
    required this.location,
    this.transferNote = '',
  });

  final TransitType type;
  final String code;
  final String stop;
  final GeoPoint location;
  final String transferNote;

  Map<String, Object?> toJson() => {
    'arac_turu': switch (type) {
      TransitType.bus => 'otobus',
      TransitType.metro => 'metro',
      TransitType.train => 'tren',
    },
    'hat_kodu': code,
    'durak_adi': stop,
    'durak_enlem': location.latitude,
    'durak_boylam': location.longitude,
    'aktarma_bilgisi': _orNull(transferNote),
  };
}

String? _orNull(String text) => text.isEmpty ? null : text;

typedef ManagedLine = ({String id, LineInput data});

typedef ManagedPlace = ({String id, PlaceInput data, List<ManagedLine> lines});

/// Yönetici uçları. Yetkiyi sunucu denetler.
abstract interface class AdminRepository {
  Future<List<ManagedCategory>> fetchCategories();

  Future<ManagedPlace> fetchPlace(String id);

  /// Yeni mekânın kimliğini döndürür.
  Future<String> createPlace(PlaceInput input);

  /// Yalnızca değişen alanlar gönderilir.
  Future<void> updatePlace(ManagedPlace current, PlaceInput input);

  Future<void> deletePlace(String id);

  Future<void> createLine(String placeId, LineInput input);

  Future<void> updateLine(ManagedLine current, LineInput input);

  Future<void> deleteLine(String id);

  Future<List<ReviewReport>> fetchReports();

  /// Raporlanan yorumun içeriği; yayında değilse `null`.
  Future<Review?> findReview(String id);

  /// Yorumu gizler veya yayınlar, raporlarını incelendi yapar.
  Future<Review> setReviewVisible(String id, {required bool visible});
}

class ApiAdminRepository implements AdminRepository {
  const ApiAdminRepository(this._api, this._places, this._reviews);

  final ApiClient _api;
  final PlaceRepository _places;
  final ReviewRepository _reviews;

  @override
  Future<List<ManagedCategory>> fetchCategories() async => [
    for (final item in _list(await _api.send('GET', 'categories')))
      (id: item['kategori_id'] as int, name: item['kategori_adi'] as String),
  ];

  @override
  Future<ManagedPlace> fetchPlace(String id) async {
    final json = await _api.send('GET', 'places/${Uri.encodeComponent(id)}');
    final data = json! as Map<String, dynamic>;
    return (
      id: id,
      data: PlaceInput(
        name: data['mekan_adi'] as String,
        categoryId: (data['kategori'] as Map<String, dynamic>)['kategori_id'] as int,
        location: _point(data['enlem'], data['boylam']),
        priceLevel: int.parse(data['fiyat_segmenti'] as String),
        description: data['aciklama'] as String? ?? '',
        address: data['adres'] as String? ?? '',
        coverUrl: data['kapak_foto_url'] as String? ?? '',
      ),
      lines: [
        for (final line in _list(data['ulasim_hatlari']))
          (
            id: '${line['hat_id']}',
            data: LineInput(
              type: switch (line['arac_turu']) {
                'metro' => TransitType.metro,
                'tren' => TransitType.train,
                _ => TransitType.bus,
              },
              code: line['hat_kodu'] as String,
              stop: line['durak_adi'] as String,
              location: _point(line['durak_enlem'], line['durak_boylam']),
              transferNote: line['aktarma_bilgisi'] as String? ?? '',
            ),
          ),
      ],
    );
  }

  @override
  Future<String> createPlace(PlaceInput input) async {
    final json = await _api.send('POST', 'admin/places', body: input.toJson());
    return '${(json! as Map<String, dynamic>)['mekan_id']}';
  }

  @override
  Future<void> updatePlace(ManagedPlace current, PlaceInput input) =>
      _patch('admin/places/${current.id}', current.data.toJson(), input.toJson());

  @override
  Future<void> deletePlace(String id) => _api.send('DELETE', 'admin/places/$id');

  @override
  Future<void> createLine(String placeId, LineInput input) =>
      _api.send('POST', 'admin/transit', body: {'mekan_id': int.parse(placeId), ...input.toJson()});

  @override
  Future<void> updateLine(ManagedLine current, LineInput input) =>
      _patch('admin/transit/${current.id}', current.data.toJson(), input.toJson());

  @override
  Future<void> deleteLine(String id) => _api.send('DELETE', 'admin/transit/$id');

  @override
  Future<List<ReviewReport>> fetchReports() async => [
    for (final item in _list(await _api.send('GET', 'admin/reports'))) ReviewReport.fromJson(item),
  ];

  /// Rapor yanıtında yorumun metni ve mekânı yoktur, tek yorum getiren uç da
  /// yoktur. Bu yüzden yorumu olan mekânlar sırayla taranır.
  @override
  Future<Review?> findReview(String id) async {
    for (final place in await _places.fetchPlaces()) {
      var seen = 0;
      for (var page = 1; seen < place.reviewCount; page++) {
        final result = await _reviews.fetch(place.id, page: page);
        for (final review in result.items) {
          if (review.id == id) return review;
        }
        seen += result.items.length;
        if (result.items.isEmpty) break;
      }
    }
    return null;
  }

  @override
  Future<Review> setReviewVisible(String id, {required bool visible}) async {
    final json = await _api.send(
      'PATCH',
      'admin/reviews/$id',
      body: {'durum': visible ? 'yayinda' : 'gizli'},
    );
    return Review.fromJson(json! as Map<String, dynamic>, _api.resolve);
  }

  Future<void> _patch(String path, Map<String, Object?> before, Map<String, Object?> after) async {
    final changes = {
      for (final MapEntry(:key, :value) in after.entries)
        if (before[key] != value) key: value,
    };
    if (changes.isNotEmpty) await _api.send('PATCH', path, body: changes);
  }

  static List<Map<String, dynamic>> _list(Object? json) =>
      (json! as List<dynamic>).cast<Map<String, dynamic>>();

  static GeoPoint _point(Object? lat, Object? lng) =>
      GeoPoint((lat! as num).toDouble(), (lng! as num).toDouble());
}

class MockAdminRepository implements AdminRepository {
  MockAdminRepository(
    this._places,
    this._reviews, {
    this.delay = const Duration(milliseconds: 400),
  });

  final MockPlaceRepository _places;
  final MockReviewRepository _reviews;
  final Duration delay;
  int _count = 0;

  @override
  Future<List<ManagedCategory>> fetchCategories() async => const [
    (id: 0, name: 'Yeme içme'),
    (id: 1, name: 'Gezi ve kültür'),
    (id: 2, name: 'Kişisel bakım'),
  ];

  @override
  Future<ManagedPlace> fetchPlace(String id) async {
    await Future<void>.delayed(delay);
    final place = _place(id);
    return (
      id: id,
      data: PlaceInput(
        name: place.name.tr,
        categoryId: place.category.index,
        location: place.location,
        priceLevel: place.priceLevel.clamp(1, 3),
        description: place.description.tr,
        address: place.district,
      ),
      lines: [
        for (final (index, stop) in place.transit.indexed)
          (
            id: '$id/$index',
            data: LineInput(
              type: stop.type,
              code: stop.line,
              stop: stop.stop,
              location: stop.location,
              transferNote: stop.transferNote?.tr ?? '',
            ),
          ),
      ],
    );
  }

  @override
  Future<String> createPlace(PlaceInput input) async {
    await Future<void>.delayed(delay);
    final id = 'yeni-mekan-${++_count}';
    _places.places.add(
      Place(
        id: id,
        name: LocalizedText.same(input.name),
        category: PlaceCategory.values[input.categoryId],
        district: input.address,
        description: LocalizedText.same(input.description),
        rating: 0,
        reviewCount: 0,
        priceLevel: input.priceLevel,
        location: input.location,
        hours: const {},
      ),
    );
    return id;
  }

  @override
  Future<void> updatePlace(ManagedPlace current, PlaceInput input) async {
    await Future<void>.delayed(delay);
    _places.replace(
      _place(current.id).copyWith(
        name: LocalizedText.same(input.name),
        category: PlaceCategory.values[input.categoryId],
        district: input.address,
        description: LocalizedText.same(input.description),
        priceLevel: input.priceLevel,
        location: input.location,
      ),
    );
  }

  @override
  Future<void> deletePlace(String id) async {
    await Future<void>.delayed(delay);
    _places.places.remove(_place(id));
  }

  @override
  Future<void> createLine(String placeId, LineInput input) =>
      _changeLines(placeId, (lines) => lines.add(_stop(input)));

  @override
  Future<void> updateLine(ManagedLine current, LineInput input) {
    final (placeId, index) = _lineKey(current.id);
    return _changeLines(placeId, (lines) => lines[index] = _stop(input));
  }

  @override
  Future<void> deleteLine(String id) {
    final (placeId, index) = _lineKey(id);
    return _changeLines(placeId, (lines) => lines.removeAt(index));
  }

  @override
  Future<List<ReviewReport>> fetchReports() async {
    await Future<void>.delayed(delay);
    return [..._reviews.reports];
  }

  @override
  Future<Review?> findReview(String id) async {
    await Future<void>.delayed(delay);
    return _reviews.reviews.where((review) => review.id == id && review.visible).firstOrNull;
  }

  @override
  Future<Review> setReviewVisible(String id, {required bool visible}) async {
    await Future<void>.delayed(delay);
    for (final (index, report) in _reviews.reports.indexed) {
      if (report.reviewId != id) continue;
      _reviews.reports[index] = ReviewReport(
        id: report.id,
        reviewId: id,
        reason: report.reason,
        pending: false,
        date: report.date,
      );
    }
    return _reviews.replace(_reviews.byId(id).copyWith(visible: visible));
  }

  Place _place(String id) => _places.places.firstWhere(
    (place) => place.id == id,
    orElse: () => throw const ApiException(404),
  );

  Future<void> _changeLines(String placeId, void Function(List<TransitStop>) change) async {
    await Future<void>.delayed(delay);
    final place = _place(placeId);
    final lines = [...place.transit];
    change(lines);
    _places.replace(place.copyWith(transit: lines));
  }

  static (String, int) _lineKey(String id) {
    final slash = id.lastIndexOf('/');
    return (id.substring(0, slash), int.parse(id.substring(slash + 1)));
  }

  static TransitStop _stop(LineInput input) => TransitStop(
    type: input.type,
    line: input.code,
    stop: input.stop,
    walkMinutes: 5,
    location: input.location,
    transferNote: input.transferNote.isEmpty ? null : LocalizedText.same(input.transferNote),
  );
}

final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  final api = ref.watch(apiClientProvider);
  final places = ref.watch(placeRepositoryProvider);
  final reviews = ref.watch(reviewRepositoryProvider);
  return api == null
      ? MockAdminRepository(places as MockPlaceRepository, reviews as MockReviewRepository)
      : ApiAdminRepository(api, places, reviews);
});

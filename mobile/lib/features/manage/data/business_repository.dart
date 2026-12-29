import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../discover/data/place.dart';
import '../../discover/data/place_repository.dart';
import '../../reviews/data/review_repository.dart';

/// İşletme sahibinin uçları. Sunucu yalnızca kendi mekânına izin verir, başka
/// mekânda 403 döner.
abstract interface class BusinessRepository {
  /// [hours] içinde olmayan gün kapalı kaydedilir.
  Future<void> updateHours(String placeId, Map<int, OpeningHours> hours);

  /// Listenin tamamı eskisinin yerine geçer.
  Future<void> updateSpecials(String placeId, List<Special> specials);

  Future<void> reply(String reviewId, String text);
}

class ApiBusinessRepository implements BusinessRepository {
  const ApiBusinessRepository(this._api);

  final ApiClient _api;

  @override
  Future<void> updateHours(String placeId, Map<int, OpeningHours> hours) => _api.send(
    'PUT',
    'business/places/${Uri.encodeComponent(placeId)}/hours',
    body: [
      for (var day = 1; day <= 7; day++)
        {
          'gun': day,
          'acilis': _time(hours[day]?.openMinute),
          'kapanis': _time(hours[day]?.closeMinute),
          'kapali_mi': hours[day] == null,
        },
    ],
  );

  @override
  Future<void> updateSpecials(String placeId, List<Special> specials) => _api.send(
    'PUT',
    'business/places/${Uri.encodeComponent(placeId)}/specials',
    body: [
      for (final special in specials)
        {
          'ad': special.name.tr,
          'aciklama': special.description.isEmpty ? null : special.description,
          'fiyat': special.priceTry,
        },
    ],
  );

  @override
  Future<void> reply(String reviewId, String text) => _api.send(
    'POST',
    'business/reviews/${Uri.encodeComponent(reviewId)}/reply',
    body: {'yanit': text},
  );

  static String? _time(int? minute) => minute == null
      ? null
      : '${(minute ~/ 60 % 24).toString().padLeft(2, '0')}:'
            '${(minute % 60).toString().padLeft(2, '0')}:00';
}

class MockBusinessRepository implements BusinessRepository {
  const MockBusinessRepository(
    this._places,
    this._reviews, {
    this.delay = const Duration(milliseconds: 400),
  });

  final MockPlaceRepository _places;
  final MockReviewRepository _reviews;
  final Duration delay;

  @override
  Future<void> updateHours(String placeId, Map<int, OpeningHours> hours) async {
    await Future<void>.delayed(delay);
    _places.replace(_place(placeId).copyWith(hours: hours));
  }

  @override
  Future<void> updateSpecials(String placeId, List<Special> specials) async {
    await Future<void>.delayed(delay);
    _places.replace(_place(placeId).copyWith(specials: specials));
  }

  @override
  Future<void> reply(String reviewId, String text) async {
    await Future<void>.delayed(delay);
    _reviews.replace(_reviews.byId(reviewId).copyWith(reply: text, replyDate: DateTime.now()));
  }

  Place _place(String id) => _places.places.firstWhere((place) => place.id == id);
}

final businessRepositoryProvider = Provider<BusinessRepository>((ref) {
  final api = ref.watch(apiClientProvider);
  return api == null
      ? MockBusinessRepository(
          ref.watch(placeRepositoryProvider) as MockPlaceRepository,
          ref.watch(reviewRepositoryProvider) as MockReviewRepository,
        )
      : ApiBusinessRepository(api);
});

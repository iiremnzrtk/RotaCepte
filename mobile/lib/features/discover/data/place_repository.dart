import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../../core/config/app_config.dart';
import 'ankara_places.dart';
import 'api_place_repository.dart';
import 'mock_places.dart';
import 'place.dart';

/// Faz 3 API'sinin mobil karşılığı.
abstract interface class PlaceRepository {
  /// Liste özettir: durak ve spesiyaller boş gelebilir.
  Future<List<Place>> fetchPlaces();

  /// Durakları ve spesiyalleriyle tek mekân; kayıt yoksa `null`.
  Future<Place?> fetchPlace(String id);
}

/// Sahte veri: işletme ve yönetim ekranlarındaki değişiklikler [places]
/// listesinde, uygulama kapanana kadar durur.
class MockPlaceRepository implements PlaceRepository {
  MockPlaceRepository({
    this.delay = const Duration(milliseconds: 300),
    List<Place>? initialPlaces,
  }) : places = [...(initialPlaces ?? mockPlaces)];

  final Duration delay;
  final List<Place> places;

  void replace(Place place) => places[places.indexWhere((item) => item.id == place.id)] = place;

  @override
  Future<List<Place>> fetchPlaces() async {
    await Future<void>.delayed(delay);
    return [...places];
  }

  @override
  Future<Place?> fetchPlace(String id) async {
    await Future<void>.delayed(delay);
    return places.where((place) => place.id == id).firstOrNull;
  }
}

final httpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

final placeRepositoryProvider = Provider<PlaceRepository>(
  (ref) => apiBaseUrl.isEmpty
      ? MockPlaceRepository(initialPlaces: [...ankaraPlaces, ...mockPlaces])
      : ApiPlaceRepository(Uri.parse(apiBaseUrl), ref.watch(httpClientProvider)),
);

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../../core/config/app_config.dart';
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

class MockPlaceRepository implements PlaceRepository {
  const MockPlaceRepository({this.delay = const Duration(milliseconds: 300)});

  final Duration delay;

  @override
  Future<List<Place>> fetchPlaces() async {
    await Future<void>.delayed(delay);
    return mockPlaces;
  }

  @override
  Future<Place?> fetchPlace(String id) async {
    await Future<void>.delayed(delay);
    return mockPlaces.where((place) => place.id == id).firstOrNull;
  }
}

final httpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

final placeRepositoryProvider = Provider<PlaceRepository>(
  (ref) => apiBaseUrl.isEmpty
      ? const MockPlaceRepository()
      : ApiPlaceRepository(Uri.parse(apiBaseUrl), ref.watch(httpClientProvider)),
);

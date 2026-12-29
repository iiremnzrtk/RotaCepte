import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'mock_places.dart';
import 'place.dart';

/// Faz 3 API'sinin mobil karşılığı.
abstract interface class PlaceRepository {
  Future<List<Place>> fetchPlaces();
}

class MockPlaceRepository implements PlaceRepository {
  const MockPlaceRepository({this.delay = const Duration(milliseconds: 300)});

  final Duration delay;

  @override
  Future<List<Place>> fetchPlaces() async {
    await Future<void>.delayed(delay);
    return mockPlaces;
  }
}

final placeRepositoryProvider = Provider<PlaceRepository>((ref) => const MockPlaceRepository());

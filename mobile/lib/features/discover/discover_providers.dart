import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../offline/data/offline_pack.dart';
import '../offline/offline_fallback.dart';
import 'data/ankara_places.dart';
import 'data/api_place_repository.dart';
import 'data/place.dart';
import 'data/place_repository.dart';

/// Bağlantı yoksa indirilmiş paketlerdeki mekânlar gösterilir.
final placesProvider = FutureProvider<List<Place>>((ref) async {
  final repository = ref.watch(placeRepositoryProvider);
  try {
    final remote = await preferOfflineWhenSlow(ref, repository.fetchPlaces);
    if (repository is ApiPlaceRepository) {
      final seen = {for (final p in remote) p.id};
      return [...remote, for (final p in ankaraPlaces) if (!seen.contains(p.id)) p];
    }
    return remote;
  } catch (_) {
    final offline = await offlinePacksOrNull(ref);
    final places = {
      for (final pack in offline?.packs.values ?? const <OfflinePack>[])
        for (final place in pack.places) place.id: place,
    };
    if (repository is ApiPlaceRepository) {
      return [...ankaraPlaces, ...places.values];
    }
    if (places.isEmpty) rethrow;
    return places.values.toList();
  }
});

/// Durakları ve spesiyalleriyle tek mekân; bulunamazsa `null`.
final placeDetailProvider = FutureProvider.autoDispose.family<Place?, String>((ref, id) async {
  final repository = ref.watch(placeRepositoryProvider);
  if (repository is ApiPlaceRepository) {
    final local = ankaraPlaces.where((p) => p.id == id).firstOrNull;
    if (local != null) return local;
  }
  try {
    return await preferOfflineWhenSlow(ref, () => repository.fetchPlace(id));
  } catch (_) {
    final place = (await offlinePacksOrNull(ref))?.place(id);
    if (place == null) rethrow;
    return place;
  }
});

/// Seçili kategori; `null` hepsi demektir.
final categoryFilterProvider = NotifierProvider<CategoryFilter, PlaceCategory?>(CategoryFilter.new);

class CategoryFilter extends Notifier<PlaceCategory?> {
  @override
  PlaceCategory? build() => null;

  void select(PlaceCategory? category) => state = category;
}

final searchQueryProvider = NotifierProvider<SearchQuery, String>(SearchQuery.new);

class SearchQuery extends Notifier<String> {
  @override
  String build() => '';

  void update(String query) => state = query;
}

/// Seçili şehir filtresi; `null` tüm şehirler demektir.
final cityFilterProvider = NotifierProvider<CityFilter, String?>(CityFilter.new);

class CityFilter extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String? city) => state = city;
}

/// Seçili semt filtresi; `null` tüm semtler demektir.
final districtFilterProvider = NotifierProvider<DistrictFilter, String?>(DistrictFilter.new);

class DistrictFilter extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String? district) => state = district;
}

final filteredPlacesProvider = Provider<AsyncValue<List<Place>>>((ref) {
  final category = ref.watch(categoryFilterProvider);
  final query = ref.watch(searchQueryProvider);
  final district = ref.watch(districtFilterProvider);
  final city = ref.watch(cityFilterProvider);
  return ref.watch(placesProvider).whenData(
        (places) => filterPlaces(
          places,
          category: category,
          query: query,
          district: district,
          city: city,
        ),
      );
});

/// Mekânın hangi şehre ait olduğunu ilçe metni ve koordinattan belirler.
String cityOfPlace(Place place) {
  final d = foldForSearch(place.district);
  if (d.contains('ankara')) return 'Ankara';
  if (d.contains('bartin') || d.contains('amasra') || d.contains('inkumu')) return 'Bartın';
  if (d.contains('izmir')) return 'İzmir';

  final lat = place.location.latitude;
  final lng = place.location.longitude;
  if (lat >= 39.4 && lat <= 40.4 && lng >= 31.7 && lng <= 33.5) return 'Ankara';
  if (lat >= 41.2 && lat <= 42.0 && lng >= 31.9 && lng <= 32.9) return 'Bartın';
  if (lat >= 37.8 && lat <= 39.3 && lng >= 26.1 && lng <= 28.4) return 'İzmir';
  return 'Diğer';
}

/// AI Planla'da seçilebilen şehirler, mekânı çok olandan aza. Yalnızca
/// uygulamada bulunan Ankara mekânlarını sunucu bilmez, onlar sayılmaz.
final plannerCitiesProvider = Provider<List<String>>((ref) {
  final fromApi = ref.watch(placeRepositoryProvider) is ApiPlaceRepository;
  return plannerCities(
    ref.watch(placesProvider).value ?? const [],
    localIds: fromApi ? {for (final place in ankaraPlaces) place.id} : const {},
  );
});

List<String> plannerCities(List<Place> places, {Set<String> localIds = const {}}) {
  final counts = <String, int>{};
  for (final place in places) {
    if (localIds.contains(place.id)) continue;
    final city = cityOfPlace(place);
    if (city != 'Diğer') counts[city] = (counts[city] ?? 0) + 1;
  }
  return counts.keys.toList()..sort((a, b) => counts[b]!.compareTo(counts[a]!));
}

List<Place> filterPlaces(
  List<Place> places, {
  PlaceCategory? category,
  String query = '',
  String? district,
  String? city,
}) {
  final needle = foldForSearch(query.trim());
  final districtNeedle = district == null ? '' : foldForSearch(district);
  return [
    for (final place in places)
      if ((category == null || place.category == category) &&
          (city == null || cityOfPlace(place) == city) &&
          (districtNeedle.isEmpty || foldForSearch(place.district).contains(districtNeedle)) &&
          (needle.isEmpty ||
              foldForSearch('${place.name.tr} ${place.name.en} ${place.district}')
                  .contains(needle)))
        place,
  ];
}

/// Türkçe karakterleri ve büyük/küçük harfi yok sayar: "ÇINAR" ile "cinar" eşleşir.
String foldForSearch(String input) {
  const from = 'İIıÇçĞğÖöŞşÜüÂâÎîÛû';
  const to = 'iiiccggoossuuaaiiuu';
  final buffer = StringBuffer();
  for (final char in input.split('')) {
    final index = from.indexOf(char);
    buffer.write(index < 0 ? char.toLowerCase() : to[index]);
  }
  return buffer.toString();
}

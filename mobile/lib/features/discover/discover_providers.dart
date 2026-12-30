import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../offline/data/offline_pack.dart';
import '../offline/offline_controller.dart';
import 'data/place.dart';
import 'data/place_repository.dart';

/// Bağlantı yoksa indirilmiş paketlerdeki mekânlar gösterilir.
final placesProvider = FutureProvider<List<Place>>((ref) async {
  try {
    return await ref.watch(placeRepositoryProvider).fetchPlaces();
  } catch (_) {
    final offline = await _offlineOrNull(ref);
    final places = {
      for (final pack in offline?.packs.values ?? const <OfflinePack>[])
        for (final place in pack.places) place.id: place,
    };
    if (places.isEmpty) rethrow;
    return places.values.toList();
  }
});

/// Durakları ve spesiyalleriyle tek mekân; bulunamazsa `null`.
final placeDetailProvider = FutureProvider.autoDispose.family<Place?, String>((ref, id) async {
  try {
    return await ref.watch(placeRepositoryProvider).fetchPlace(id);
  } catch (_) {
    final place = (await _offlineOrNull(ref))?.place(id);
    if (place == null) rethrow;
    return place;
  }
});

Future<OfflineState?> _offlineOrNull(Ref ref) async {
  try {
    return await ref.read(offlineProvider.future);
  } catch (_) {
    return null;
  }
}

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
  return ref.watch(placesProvider).whenData(
        (places) => filterPlaces(places, category: category, query: query, district: district),
      );
});

List<Place> filterPlaces(
  List<Place> places, {
  PlaceCategory? category,
  String query = '',
  String? district,
}) {
  final needle = foldForSearch(query.trim());
  final districtNeedle = district == null ? '' : foldForSearch(district);
  return [
    for (final place in places)
      if ((category == null || place.category == category) &&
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

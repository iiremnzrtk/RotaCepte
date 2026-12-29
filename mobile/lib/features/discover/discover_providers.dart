import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'data/place.dart';
import 'data/place_repository.dart';

final placesProvider = FutureProvider<List<Place>>(
  (ref) => ref.watch(placeRepositoryProvider).fetchPlaces(),
);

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

final filteredPlacesProvider = Provider<AsyncValue<List<Place>>>((ref) {
  final category = ref.watch(categoryFilterProvider);
  final query = ref.watch(searchQueryProvider);
  return ref
      .watch(placesProvider)
      .whenData((places) => filterPlaces(places, category: category, query: query));
});

List<Place> filterPlaces(List<Place> places, {PlaceCategory? category, String query = ''}) {
  final needle = foldForSearch(query.trim());
  return [
    for (final place in places)
      if ((category == null || place.category == category) &&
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

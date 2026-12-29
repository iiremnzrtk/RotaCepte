import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../discover/data/place.dart';
import '../discover/data/place_repository.dart';
import '../reviews/data/review.dart';
import 'data/admin_repository.dart';

/// İşletmenin düzenlediği mekân. `placeDetailProvider`'dan farkı: çevrimdışı
/// kopyaya düşmez, yoksa eski liste sunucudakinin üzerine yazılabilirdi.
final businessPlaceProvider = FutureProvider.autoDispose.family<Place?, String>(
  (ref, id) => ref.watch(placeRepositoryProvider).fetchPlace(id),
  retry: (_, _) => null,
);

final adminPlaceProvider = FutureProvider.autoDispose.family<ManagedPlace, String>(
  (ref, id) => ref.watch(adminRepositoryProvider).fetchPlace(id),
  retry: (_, _) => null,
);

final managedCategoriesProvider = FutureProvider.autoDispose<List<ManagedCategory>>(
  (ref) => ref.watch(adminRepositoryProvider).fetchCategories(),
  retry: (_, _) => null,
);

final reportsProvider = FutureProvider.autoDispose<List<ReviewReport>>(
  (ref) => ref.watch(adminRepositoryProvider).fetchReports(),
  retry: (_, _) => null,
);

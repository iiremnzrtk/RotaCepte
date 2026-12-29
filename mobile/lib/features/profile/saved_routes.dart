import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_controller.dart';
import '../discover/data/place.dart';
import '../offline/offline_controller.dart';
import '../planner/data/route_plan.dart';
import '../planner/data/route_repository.dart';

class SavedRoute {
  const SavedRoute({
    required this.id,
    required this.name,
    required this.days,
    required this.placeIds,
    this.plan,
  });

  factory SavedRoute.fromJson(Map<String, dynamic> json) => SavedRoute(
    id: json['id'] as String,
    name: LocalizedText.fromJson(json['name'] as Map<String, dynamic>),
    days: json['days'] as int,
    placeIds: (json['placeIds'] as List<dynamic>).cast<String>(),
    plan: switch (json['plan']) {
      final Map<String, dynamic> plan => RoutePlan.fromJson(plan),
      _ => null,
    },
  );

  final String id;
  final LocalizedText name;
  final int days;
  final List<String> placeIds;

  /// Günlük program. Faz 7'de indirilmiş eski paketlerde bulunmaz.
  final RoutePlan? plan;

  int get stops =>
      plan?.days.fold<int>(0, (total, day) => total + day.stops.length) ?? placeIds.length;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name.toJson(),
    'days': days,
    'placeIds': placeIds,
    'plan': plan?.toJson(),
  };
}

/// Hesaptaki rotalar, yeniden eskiye. Misafirde boştur.
final savedRoutesProvider = AsyncNotifierProvider<SavedRoutes, List<SavedRoute>>(
  SavedRoutes.new,
  retry: (_, _) => null,
);

class SavedRoutes extends AsyncNotifier<List<SavedRoute>> {
  @override
  Future<List<SavedRoute>> build() async {
    if (ref.watch(signedInEmailProvider) == null) return const [];
    return ref.watch(routeRepositoryProvider).fetchRoutes();
  }

  /// Rotayı üretir ve listenin başına ekler.
  Future<SavedRoute> generate(PlanRequest request) async {
    final route = await ref.read(routeRepositoryProvider).generate(request);
    try {
      // Süren ilk yükleme sonradan bitip yeni rotayı listeden silmesin.
      await future;
    } catch (_) {
      // Liste yüklenememiş olsa da yeni rota gösterilir.
    }
    if (ref.mounted) {
      state = AsyncData([
        route,
        for (final saved in state.value ?? const <SavedRoute>[])
          if (saved.id != route.id) saved,
      ]);
    }
    return route;
  }
}

/// Hesaptaki veya cihaza indirilmiş rota; bulunamazsa `null`.
final routeProvider = Provider.autoDispose.family<AsyncValue<SavedRoute?>, String>((ref, id) {
  final offline = ref.watch(offlineProvider);
  if (offline.value?.packs[id] case final pack?) return AsyncData(pack.route);
  if (offline.isLoading) return const AsyncLoading();
  return ref
      .watch(savedRoutesProvider)
      .whenData((routes) => routes.where((route) => route.id == id).firstOrNull);
});

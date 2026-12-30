import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../discover/data/mock_places.dart';
import '../../discover/data/place.dart';
import '../../profile/saved_routes.dart';
import 'route_plan.dart';

class PlanRequest {
  const PlanRequest({
    required this.days,
    required this.budget,
    required this.interests,
    required this.languageCode,
    this.city,
    this.startDate,
  });

  final int days;

  /// 1 ekonomik, 2 orta, 3 yüksek.
  final int budget;
  final List<String> interests;
  final String languageCode;

  /// Rotanın ili; tek il varsa `null` kalabilir.
  final String? city;

  /// İlk gün; sunucu durakları o günlerin çalışma saatlerine uydurur.
  final DateTime? startDate;
}

/// Faz 5 rota uçlarının mobil karşılığı.
abstract interface class RouteRepository {
  Future<List<SavedRoute>> fetchRoutes();

  /// Rotayı üretir; sunucu aynı anda hesaba kaydeder.
  Future<SavedRoute> generate(PlanRequest request);
}

class ApiRouteRepository implements RouteRepository {
  const ApiRouteRepository(this._api);

  /// Sunucu Gemini'yi en çok 55 saniye bekler.
  static const _generateTimeout = Duration(seconds: 65);

  final ApiClient _api;

  @override
  Future<List<SavedRoute>> fetchRoutes() async {
    final json = await _api.send('GET', 'routes');
    return [for (final item in json! as List<dynamic>) _route(item as Map<String, dynamic>)];
  }

  @override
  Future<SavedRoute> generate(PlanRequest request) async {
    final json = await _api.send(
      'POST',
      'ai/routes/generate',
      timeout: _generateTimeout,
      body: {
        'gun_sayisi': request.days,
        'butce': '${request.budget}',
        'ilgi_alanlari': request.interests,
        'dil': request.languageCode,
        'il': ?request.city,
        'baslangic_tarihi': ?request.startDate?.toIso8601String().substring(0, 10),
      },
    );
    return _route(json! as Map<String, dynamic>);
  }

  static SavedRoute _route(Map<String, dynamic> json) {
    final plan = RoutePlan.fromJson(json['ai_program_json'] as Map<String, dynamic>);
    return SavedRoute(
      id: '${json['rota_id']}',
      name: LocalizedText.same(json['rota_basligi'] as String),
      days: json['gun_sayisi'] as int,
      placeIds: plan.placeIds,
      plan: plan,
    );
  }
}

/// Sahte veri: örnek mekânları günlere dağıtır, rotaları bellekte tutar.
class MockRouteRepository implements RouteRepository {
  MockRouteRepository({this.delay = const Duration(milliseconds: 900)});

  final Duration delay;
  int _count = 0;
  final _routes = <SavedRoute>[
    _sample(
      'liman-kale',
      const LocalizedText(tr: 'Liman ve kale turu', en: 'Harbour and castle tour'),
      const [
        ['liman-sofrasi', 'kale-terasi', 'kent-muzesi', 'cinar-kahvesi'],
      ],
    ),
    _sample(
      'hafta-sonu',
      const LocalizedText(tr: 'Hafta sonu lezzetleri', en: 'Weekend flavours'),
      const [
        ['cinar-kahvesi', 'kent-muzesi'],
        ['liman-sofrasi'],
      ],
    ),
  ];

  @override
  Future<List<SavedRoute>> fetchRoutes() async {
    await Future<void>.delayed(delay);
    return [..._routes];
  }

  @override
  Future<SavedRoute> generate(PlanRequest request) async {
    await Future<void>.delayed(delay);
    final affordable = [
      for (final place in mockPlaces)
        if (place.priceLevel <= request.budget) place,
    ];
    final english = request.languageCode != 'tr';
    final interests = request.interests.join(', ');
    final plan = _plan(
      [
        for (var day = 0; day < request.days; day++)
          [for (var i = 0; i < 3; i++) affordable[(day * 3 + i) % affordable.length]],
      ],
      request.languageCode,
      theme: interests,
    );
    final route = SavedRoute(
      id: 'ornek-${++_count}',
      name: LocalizedText.same(
        english ? '${request.days}-day sample route' : '${request.days} günlük örnek rota',
      ),
      days: request.days,
      placeIds: plan.placeIds,
      plan: plan,
    );
    _routes.insert(0, route);
    return route;
  }

  static SavedRoute _sample(String id, LocalizedText name, List<List<String>> days) {
    final plan = _plan([
      for (final day in days)
        [for (final id in day) mockPlaces.singleWhere((place) => place.id == id)],
    ], 'tr');
    return SavedRoute(id: id, name: name, days: days.length, placeIds: plan.placeIds, plan: plan);
  }

  static RoutePlan _plan(List<List<Place>> days, String language, {String theme = ''}) => RoutePlan(
    summary: '',
    days: [
      for (final (index, places) in days.indexed)
        PlanDay(
          number: index + 1,
          theme: theme,
          stops: [
            for (final (i, place) in places.indexed)
              PlanStop(
                time: '${(9 + 2 * i).toString().padLeft(2, '0')}:00',
                placeId: place.id,
                name: place.name.of(language),
                activity: place.description.of(language),
                minutes: 90,
              ),
          ],
        ),
    ],
  );
}

final routeRepositoryProvider = Provider<RouteRepository>((ref) {
  final api = ref.watch(apiClientProvider);
  return api == null ? MockRouteRepository() : ApiRouteRepository(api);
});

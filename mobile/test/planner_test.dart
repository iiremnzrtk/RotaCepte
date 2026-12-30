import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rotacepte/core/network/api_client.dart';
import 'package:rotacepte/features/discover/data/ankara_places.dart';
import 'package:rotacepte/features/discover/data/mock_places.dart';
import 'package:rotacepte/features/discover/data/place_repository.dart';
import 'package:rotacepte/features/discover/discover_providers.dart';
import 'package:rotacepte/features/planner/data/route_repository.dart';
import 'package:rotacepte/features/profile/saved_routes.dart';

import 'support.dart';

class FakeRoutes extends MockRouteRepository {
  FakeRoutes() : super(delay: Duration.zero);

  Object? error;
  PlanRequest? request;

  @override
  Future<SavedRoute> generate(PlanRequest request) {
    this.request = request;
    if (error case final error?) throw error;
    return super.generate(request);
  }
}

void main() {
  late FakeRoutes routes;
  late MemoryPackStore packs;

  setUp(() {
    routes = FakeRoutes();
    packs = MemoryPackStore();
  });

  Future<void> openLastStep(WidgetTester tester) async {
    await pumpApp(tester, token: sessionToken, routes: routes, packStore: packs);
    await tapText(tester, 'AI Planla');
    await tester.tap(find.byTooltip('Bir gün artır'));
    await tester.pumpAndSettle();
    expect(find.text('3 gün'), findsOneWidget);
    await tapText(tester, 'Devam et');
    await tapText(tester, 'Ekonomik');
    await tapText(tester, 'Devam et');
    await tapText(tester, 'Tarih');
    await tapText(tester, 'Müzeler');
  }

  testWidgets('sihirbaz rotayı üretir, tek dokunuşla çevrimdışı kaydedilir', (tester) async {
    await openLastStep(tester);
    await tapText(tester, 'Rotayı oluştur');
    final request = routes.request!;
    expect((request.days, request.budget, request.languageCode), (3, 1, 'tr'));
    expect(request.interests, ['Tarih', 'Müzeler']);
    expect(find.text('3 günlük örnek rota'), findsOneWidget);
    expect(find.text('1. gün'), findsOneWidget);

    await tapText(tester, 'Çevrimdışı kaydet');
    expect(packs.packs.keys, ['ornek-1']);
    expect(packs.packs.values.single.route.plan!.days, hasLength(3));
    expect(find.text('Haritada aç'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tapText(tester, 'Profil');
    expect(find.text('3 günlük örnek rota'), findsOneWidget);
  });

  testWidgets('seçilen şehir isteğe girer', (tester) async {
    final places = [...mockPlaces, ...ankaraPlaces.take(20)];
    await pumpApp(
      tester,
      token: sessionToken,
      routes: routes,
      places: MockPlaceRepository(delay: Duration.zero, initialPlaces: places),
    );
    await tapText(tester, 'AI Planla');
    expect(find.text('Hangi şehir?'), findsOneWidget);
    await tapText(tester, 'Bartın');
    await tapText(tester, 'Devam et');
    await tapText(tester, 'Devam et');
    await tapText(tester, 'Rotayı oluştur');
    expect(routes.request!.city, 'Bartın');
  });

  test('planlayıcı şehirleri: çok mekânlı önce, yalnızca uygulamada olanlar yok', () {
    final places = [...mockPlaces, ...ankaraPlaces.take(20)];
    expect(plannerCities(places), ['Ankara', 'Bartın']);
    expect(plannerCities(places, localIds: {for (final place in ankaraPlaces) place.id}), [
      'Bartın',
    ]);
  });

  testWidgets('hata seçimleri silmez, yeniden denenir', (tester) async {
    routes.error = const ApiException(503);
    await openLastStep(tester);
    await tapText(tester, 'Rotayı oluştur');
    expect(find.textContaining('servisi şu an yanıt vermiyor'), findsOneWidget);
    routes.error = null;
    await tapText(tester, 'Rotayı oluştur');
    expect(routes.request!.interests, ['Tarih', 'Müzeler']);
    expect(find.text('Günlük program'), findsOneWidget);
  });

  testWidgets('sistem geri tuşu önceki adıma döner', (tester) async {
    await openLastStep(tester);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Bütçen nasıl?'), findsOneWidget);
  });

  testWidgets('misafirden giriş istenir', (tester) async {
    await pumpApp(tester, routes: routes);
    await tapText(tester, 'Misafir olarak gez');
    await tapText(tester, 'AI Planla');
    expect(find.textContaining('Yapay zekâ özellikleri için'), findsOneWidget);
    expect(find.text('Rotayı oluştur'), findsNothing);
  });

  testWidgets('profildeki rota programını açar', (tester) async {
    await pumpApp(tester, token: sessionToken, routes: routes, packStore: packs);
    await tapText(tester, 'Profil');
    await tapText(tester, 'Hafta sonu lezzetleri');
    expect(find.text('1. gün'), findsOneWidget);
  });
}

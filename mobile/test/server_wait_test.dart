import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rotacepte/core/network/api_client.dart';
import 'package:rotacepte/core/storage/token_storage.dart';
import 'package:rotacepte/features/auth/auth_controller.dart';
import 'package:rotacepte/features/auth/data/auth_repository.dart';
import 'package:rotacepte/features/auth/widgets/auth_layout.dart';
import 'package:rotacepte/features/discover/data/api_place_repository.dart';
import 'package:rotacepte/features/discover/data/mock_places.dart';
import 'package:rotacepte/features/discover/data/place.dart';
import 'package:rotacepte/features/discover/data/place_repository.dart';
import 'package:rotacepte/features/discover/discover_providers.dart';
import 'package:rotacepte/features/offline/data/offline_pack.dart';
import 'package:rotacepte/features/offline/data/pack_store.dart';
import 'package:rotacepte/features/profile/saved_routes.dart';
import 'package:rotacepte/l10n/app_localizations.dart';

import 'support.dart';

/// Uyuyan sunucunun ilk yanıtı.
const wake = Duration(seconds: 60);

class SlowAuth extends MockAuthRepository {
  SlowAuth() : super(delay: Duration.zero);

  @override
  Future<AppUser> me(String token) async {
    await Future<void>.delayed(wake);
    return super.me(token);
  }
}

void main() {
  final pack = OfflinePack(
    route: const SavedRoute(
      id: 'tur',
      name: LocalizedText(tr: 'Tur', en: 'Tour'),
      days: 1,
      placeIds: ['kale-terasi'],
    ),
    places: [mockPlaces[1]],
    audioFiles: const {},
    mapRegionId: 1,
    bytes: 0,
  );

  ProviderContainer open({required bool withPack}) => ProviderContainer.test(
    retry: (_, _) => null,
    overrides: [
      packStoreProvider.overrideWithValue(MemoryPackStore([if (withPack) pack])),
      placeRepositoryProvider.overrideWithValue(MockPlaceRepository(delay: wake)),
      authRepositoryProvider.overrideWithValue(SlowAuth()),
      tokenStorageProvider.overrideWithValue(MemoryTokenStorage()..token = sessionToken),
    ],
  );

  testWidgets('bir dakika süren ilk yanıt hata sayılmaz', (tester) async {
    final client = MockClient((request) async {
      await Future<void>.delayed(wake);
      return http.Response(jsonEncode({'sonuclar': <Object>[], 'toplam': 0}), 200);
    });
    final base = Uri.parse('https://api.example/');
    List<Place>? places;
    Object? answer;
    ApiPlaceRepository(base, client).fetchPlaces().then((value) => places = value);
    ApiClient(base, client, MemoryTokenStorage()).send('GET', 'x').then((v) => answer = v);
    await tester.pump(wake);
    await tester.pump();
    expect(places, isEmpty);
    expect(answer, isNotNull);
  });

  testWidgets('paket yoksa sunucu beklenir, oturum ve mekânlar gelir', (tester) async {
    final container = open(withPack: false);
    container.listen(placesProvider, (_, _) {});
    container.listen(authControllerProvider, (_, _) {});
    await tester.pump(const Duration(seconds: 20));
    expect(container.read(placesProvider).isLoading, isTrue);
    expect(container.read(authControllerProvider).isLoading, isTrue);
    await tester.pump(wake);
    await tester.pump();
    expect(container.read(placesProvider).value, hasLength(6));
    expect(container.read(authControllerProvider).value, isA<SignedIn>());
  });

  testWidgets('paket varsa yavaş sunucu çevrimdışı açılışı geciktirmez', (tester) async {
    final container = open(withPack: true);
    container.listen(placesProvider, (_, _) {});
    container.listen(authControllerProvider, (_, _) {});
    await tester.pump();
    await tester.pump(const Duration(seconds: 9));
    await tester.pump();
    expect(container.read(placesProvider).value!.map((place) => place.id), ['kale-terasi']);
    expect(container.read(authControllerProvider).value, isA<GuestSession>());
    await tester.pump(wake);
  });

  testWidgets('bekleme uzayınca ana sayfa nedenini söyler', (tester) async {
    await pumpApp(tester, textScale: 2, places: MockPlaceRepository(delay: wake));
    final guest = find.text('Misafir olarak gez');
    await tester.scrollUntilVisible(guest, 200, scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(guest);
    await tester.pumpAndSettle();
    await tester.tap(guest);
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(find.textContaining('Sunucu uyanıyor'), findsNothing);
    await tester.pump(const Duration(seconds: 4));
    expect(find.textContaining('Sunucu uyanıyor'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pump(wake);
    await tester.pumpAndSettle();
    expect(find.textContaining('Sunucu uyanıyor'), findsNothing);
    expect(find.text('Liman Sofrası'), findsOneWidget);
  });

  testWidgets('giriş düğmesi de uzun beklemeyi açıklar', (tester) async {
    Widget button({required bool busy}) => MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: SubmitButton(label: 'Sign in', busy: busy, onPressed: () {}),
      ),
    );
    await tester.pumpWidget(button(busy: true));
    await tester.pump();
    await tester.pump(const Duration(seconds: 6));
    expect(find.textContaining('waking up'), findsOneWidget);
    await tester.pumpWidget(button(busy: false));
    await tester.pump();
    expect(find.textContaining('waking up'), findsNothing);
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rotacepte/features/discover/data/mock_places.dart';
import 'package:rotacepte/features/location/location_service.dart';

import 'support.dart';

FakeMap map(WidgetTester tester) => tester.widget<FakeMap>(find.byType(FakeMap));

final castle = mockPlaces.singleWhere((place) => place.id == 'kale-terasi').location;

void main() {
  testWidgets('haritadan seçilen mekânın durakları ve aktarması görünür', (tester) async {
    await pumpApp(tester, token: sessionToken);
    await tapText(tester, 'Harita & Ulaşım');
    expect(map(tester).places, hasLength(6));
    map(tester).onPlaceTap('kale-terasi');
    await tester.pumpAndSettle();
    expect(map(tester).selected?.transit, hasLength(2));
    expect(find.text('Otobüs K2'), findsOneWidget);
    expect(find.textContaining('Meydan, K2 hattına aktarma'), findsOneWidget);
    await tester.tap(find.byTooltip('Seçimi kapat'));
    await tester.pumpAndSettle();
    expect(map(tester).selected, isNull);
  });

  testWidgets('mekân sayfasından haritaya geçilir', (tester) async {
    await pumpApp(tester, token: sessionToken);
    await tapText(tester, 'Kale Seyir Terası');
    await tapText(tester, 'Haritada göster');
    expect(map(tester).selected?.id, 'kale-terasi');
  });

  testWidgets('konum açılır, haritada görünür ve kapatılır', (tester) async {
    final location = FakeLocationService();
    await pumpApp(tester, token: sessionToken, location: location);
    await tapText(tester, 'Harita & Ulaşım');
    await tester.tap(find.byTooltip('Konumumu göster'));
    await tester.pumpAndSettle();
    location.emit(41.6, 32.3);
    await tester.pumpAndSettle();
    expect(map(tester).user?.latitude, 41.6);
    expect(location.notices.single, isNull);
    await tester.tap(find.byTooltip('Konumu kapat'));
    await tester.pumpAndSettle();
    expect(map(tester).user, isNull);
    expect(location.fixes.hasListener, isFalse);
  });

  testWidgets('izin reddi açıklanır, rehber kapalı kalır', (tester) async {
    final location = FakeLocationService()..access = LocationAccess.deniedForever;
    await pumpApp(tester, token: sessionToken, location: location);
    await tapText(tester, 'Harita & Ulaşım');
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(find.textContaining('Konum izni kapalı'), findsOneWidget);
    expect(find.text('Ayarları aç'), findsOneWidget);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
  });

  testWidgets('yaklaşınca bildirim gider, bildirim mekânı açar', (tester) async {
    final location = FakeLocationService();
    final notifier = FakeGuideNotifier();
    await pumpApp(tester, token: sessionToken, location: location, notifier: notifier);
    await tapText(tester, 'Harita & Ulaşım');
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(location.notices.single, isNotNull);

    location.emit(castle.latitude + 0.01, castle.longitude);
    await tester.pumpAndSettle();
    expect(notifier.shown, isEmpty);
    location.emit(castle.latitude, castle.longitude);
    await tester.pumpAndSettle();
    location.emit(castle.latitude + 0.0001, castle.longitude);
    await tester.pumpAndSettle();
    expect(notifier.shown, ['kale-terasi']);
    expect(find.text('Kale Seyir Terası yakınındasın'), findsOneWidget);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(location.notices.last, isNull);

    notifier.tapped.add('kale-terasi');
    await tester.pumpAndSettle();
    expect(find.text('Çalışma saatleri'), findsOneWidget);
  });

  testWidgets('restoran yakınında rehber uyarısı gelmez', (tester) async {
    final location = FakeLocationService();
    final notifier = FakeGuideNotifier();
    await pumpApp(tester, token: sessionToken, location: location, notifier: notifier);
    await tapText(tester, 'Harita & Ulaşım');
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    location.emit(mockPlaces.first.location.latitude, mockPlaces.first.location.longitude);
    await tester.pumpAndSettle();
    expect(notifier.shown, isEmpty);
  });

  testWidgets('paket indirilir, haritada açılır ve silinir', (tester) async {
    final store = MemoryPackStore();
    await pumpApp(tester, token: sessionToken, packStore: store);
    await tapText(tester, 'Profil');
    await tapText(tester, 'Çevrimdışı paketler');
    await tester.tap(find.text('İndir').first);
    await tester.pumpAndSettle();
    expect(find.text('İndirildi, 2,0 MB'), findsOneWidget);

    await tapText(tester, 'Haritada aç');
    expect(find.text('Liman ve kale turu'), findsOneWidget);
    expect(map(tester).places, hasLength(4));

    await tester.tap(find.byTooltip('Çevrimdışı paketler'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Paketi sil');
    await tester.tap(find.widgetWithText(FilledButton, 'Paketi sil'));
    await tester.pumpAndSettle();
    expect(store.packs, isEmpty);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(map(tester).places, hasLength(6));
  });

  testWidgets('hesap silinince paketler de silinir', (tester) async {
    final store = MemoryPackStore();
    await pumpApp(tester, token: sessionToken, packStore: store);
    await tapText(tester, 'Profil');
    await tapText(tester, 'Çevrimdışı paketler');
    await tester.tap(find.text('İndir').first);
    await tester.pumpAndSettle();
    expect(store.packs, hasLength(1));
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tapText(tester, 'Hesabı sil');
    await tester.tap(find.widgetWithText(FilledButton, 'Hesabı sil'));
    await tester.pumpAndSettle();
    expect(store.packs, isEmpty);
  });
}

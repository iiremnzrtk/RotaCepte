import 'dart:async';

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

  testWidgets('yaklaşınca anlatım sunucudan istenir ve çalar', (tester) async {
    final location = FakeLocationService();
    final narration = FakeNarration();
    final audio = FakeAudio();
    await pumpApp(
      tester,
      token: sessionToken,
      location: location,
      narration: narration,
      audio: audio,
      speech: FakeSpeech()..available = false,
    );
    await tapText(tester, 'Harita & Ulaşım');
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(narration.asked, isEmpty);
    location.emit(castle.latitude, castle.longitude);
    await tester.pumpAndSettle();
    expect(narration.asked, [(placeId: 'kale-terasi', language: 'tr')]);
    expect(audio.playing, isTrue);
  });

  testWidgets('mekân sayfasında açıklama cihaz sesiyle okunur, durur ve biter', (tester) async {
    final narration = FakeNarration();
    final speech = FakeSpeech();
    await pumpApp(tester, token: sessionToken, narration: narration, speech: speech);
    await tapText(tester, 'Kale Seyir Terası');
    await tester.scrollUntilVisible(
      find.byTooltip('Oynat'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.byTooltip('Oynat'));
    await tester.pump(const Duration(seconds: 2));
    expect(speech.spoken.single.language, 'tr');
    expect(speech.spoken.single.text, isNotEmpty);
    expect(find.textContaining('0:02'), findsOneWidget);
    await tester.tap(find.byTooltip('Duraklat'));
    await tester.pump(const Duration(seconds: 2));
    expect(find.byTooltip('Oynat'), findsOneWidget);
    expect(speech.stopped, isPositive);

    await tester.tap(find.byTooltip('Oynat'));
    await tester.pump(const Duration(seconds: 1));
    expect(speech.spoken, hasLength(2));
    speech.finish();
    await tester.pumpAndSettle();
    expect(find.byTooltip('Oynat'), findsOneWidget);
    expect(narration.asked, isEmpty);
  });

  testWidgets('İngilizce kayıt hazırlanamazsa Türkçe açıklama okunur', (tester) async {
    final narration = FakeNarration()..error = StateError('502');
    final speech = FakeSpeech();
    await pumpApp(tester, token: sessionToken, locale: 'en', narration: narration, speech: speech);
    await tapText(tester, 'Castle Viewpoint');
    await tester.scrollUntilVisible(
      find.byTooltip('Play'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.byTooltip('Play'));
    await tester.pump(const Duration(seconds: 1));
    expect(narration.asked.single.language, 'en');
    expect(speech.spoken.single.language, 'tr');
    speech.finish();
    await tester.pumpAndSettle();
  });

  testWidgets('mekân sayfasında anlatım hazırlanır, büyük yazıda taşmaz', (tester) async {
    final narration = FakeNarration()..ready = Completer();
    final audio = FakeAudio();
    await pumpApp(
      tester,
      token: sessionToken,
      textScale: 2,
      narration: narration,
      audio: audio,
      speech: FakeSpeech()..available = false,
    );
    await tapText(tester, 'Kale Seyir Terası');
    await tester.scrollUntilVisible(
      find.byTooltip('Oynat'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.ensureVisible(find.byTooltip('Oynat'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Önizleme'), findsNothing);
    await tester.tap(find.byTooltip('Oynat'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.textContaining('Anlatım hazırlanıyor'), findsOneWidget);
    expect(tester.takeException(), isNull);
    narration.ready!.complete();
    await tester.pumpAndSettle();
    expect(find.textContaining('Anlatım hazırlanıyor'), findsNothing);
    expect(find.byTooltip('Duraklat'), findsOneWidget);
    expect(audio.playing, isTrue);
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

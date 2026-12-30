import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rotacepte/features/discover/data/place.dart';
import 'package:rotacepte/features/discover/data/place_repository.dart';

import 'support.dart';

void main() {
  testWidgets('dil seçimi, KVKK onaylı kayıt ve ana sayfa', (tester) async {
    final storage = await pumpApp(tester, locale: null);
    await tapText(tester, 'Türkçe');
    expect(find.text('Dilini seç'), findsOneWidget);
    await tapText(tester, 'Devam et');
    await tapText(tester, 'Hesabın yok mu? Kayıt ol');

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Deniz Kaya');
    await tester.enterText(fields.at(1), 'deniz@ornek.com');
    await tester.enterText(fields.at(2), 'parola123');
    await tapText(tester, 'Hesap oluştur');
    expect(find.text('Kayıt olmak için aydınlatma metnini onayla.'), findsOneWidget);
    expect(storage.token, isNull);

    await tester.ensureVisible(find.byType(Checkbox));
    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();
    await tapText(tester, 'Hesap oluştur');
    expect(find.text('Bugün nereye?'), findsOneWidget);
    expect(storage.token, isNotNull);
  });

  testWidgets('KVKK metni açılıp kayda geri dönülür', (tester) async {
    await pumpApp(tester);
    await tapText(tester, 'Hesabın yok mu? Kayıt ol');
    await tester.enterText(find.byType(TextFormField).first, 'Deniz Kaya');
    await tapText(tester, 'Metni oku');
    expect(find.text('KVKK Aydınlatma Metni'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Deniz Kaya'), findsOneWidget);
  });

  for (final (locale, open, last, ai) in [
    ('tr', 'Metni oku', 'Yorum yazdığın mekânların', 'Google Gemini'),
    ('en', 'Read the notice', 'The ratings of the places', 'Google Gemini'),
  ]) {
    testWidgets('KVKK metni büyük yazıda sonuna kadar okunur ($locale)', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpApp(tester, locale: locale, textScale: 2);
      await tapText(tester, locale == 'tr' ? 'Hesabın yok mu? Kayıt ol' : 'No account? Sign up');
      await tapText(tester, open);
      expect(find.textContaining('##'), findsNothing);
      for (final part in [ai, last]) {
        await tester.scrollUntilVisible(
          find.textContaining(part),
          200,
          scrollable: find.byType(Scrollable).last,
        );
      }
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      expect(tester.takeException(), isNull);
      handle.dispose();
    });
  }

  testWidgets('geçersiz giriş bilgisi gönderilmez', (tester) async {
    final storage = await pumpApp(tester);
    await tester.enterText(find.byType(TextFormField).at(0), 'deniz');
    await tester.enterText(find.byType(TextFormField).at(1), '123');
    await tester.tap(find.widgetWithText(FilledButton, 'Giriş yap'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Geçerli bir e-posta'), findsOneWidget);
    expect(find.text('Parola en az 8 karakter olmalı.'), findsOneWidget);
    expect(storage.token, isNull);
  });

  testWidgets('misafir gezer, sekmeler ve giriş düğmesi çalışır', (tester) async {
    await pumpApp(tester);
    await tapText(tester, 'Misafir olarak gez');
    expect(find.text('Bugün nereye?'), findsOneWidget);
    await tapText(tester, 'Harita & Ulaşım');
    expect(find.byType(FakeMap), findsOneWidget);
    await tapText(tester, 'AI Asistan');
    expect(find.textContaining('Yapay zekâ özellikleri için'), findsOneWidget);
    await tapText(tester, 'Profil');
    expect(find.text('Hesabı sil'), findsNothing);
    await tester.tap(find.widgetWithText(FilledButton, 'Giriş yap'));
    await tester.pumpAndSettle();
    expect(find.text('Misafir olarak gez'), findsOneWidget);
    await tapText(tester, 'Misafir olarak gez');
    expect(find.text('Bugün nereye?'), findsOneWidget);
  });

  testWidgets('filtre, boş sonuç ve mekân detayı', (tester) async {
    await pumpApp(tester, token: sessionToken);
    await tapText(tester, 'Gezi ve kültür');
    expect(find.text('2 mekân'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'berber');
    await tester.pumpAndSettle();
    expect(find.text('Eşleşen mekân yok'), findsOneWidget);
    await tapText(tester, 'Filtreleri kaldır');
    expect(find.text('6 mekân'), findsOneWidget);

    await tapText(tester, 'Kale Seyir Terası');
    expect(find.text('Sesli rehber'), findsOneWidget);
    await tester.tap(find.byTooltip('Oynat'));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('0:02 / 3:20'), findsOneWidget);
    await tester.tap(find.byTooltip('Duraklat'));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('0:02 / 3:20'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Otobüs K2'), 200);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Bugün nereye?'), findsOneWidget);
  });

  testWidgets('profil: dil değişir, hesap onayla silinir', (tester) async {
    final storage = await pumpApp(tester, token: sessionToken);
    await tapText(tester, 'Profil');
    expect(find.text('deniz@ornek.com'), findsOneWidget);
    await tapText(tester, 'English');
    expect(find.text('Saved routes'), findsOneWidget);
    await tapText(tester, 'Delete account');
    await tapText(tester, 'Cancel');
    expect(storage.token, isNotNull);
    await tapText(tester, 'Delete account');
    await tester.tap(find.widgetWithText(FilledButton, 'Delete account'));
    await tester.pumpAndSettle();
    expect(storage.token, isNull);
    expect(find.widgetWithText(FilledButton, 'Log in'), findsOneWidget);
  });

  testWidgets('çıkış jetonu siler', (tester) async {
    final storage = await pumpApp(tester, token: sessionToken);
    await tapText(tester, 'Profil');
    await tapText(tester, 'Çıkış yap');
    expect(storage.token, isNull);
    expect(find.text('Misafir olarak gez'), findsOneWidget);
  });

  testWidgets('bozuk jeton giriş ekranına düşürür', (tester) async {
    final storage = await pumpApp(tester, token: 'bozuk');
    expect(storage.token, isNull);
    expect(find.text('Misafir olarak gez'), findsOneWidget);
  });

  testWidgets('erişilebilirlik kuralları', (tester) async {
    final handle = tester.ensureSemantics();
    Future<void> check() async {
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    }

    await pumpApp(tester, token: sessionToken);
    await check();
    await tapText(tester, 'Profil');
    await check();
    await tapText(tester, 'Çevrimdışı paketler');
    await check();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tapText(tester, 'Harita & Ulaşım');
    await check();
    await tapText(tester, 'Kale Seyir Terası');
    await check();
    await tapText(tester, 'Keşfet');
    await tapText(tester, 'Kale Seyir Terası');
    await check();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tapText(tester, 'AI Asistan');
    await check();
    await tester.enterText(find.byType(TextField), 'müze');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Gönder'));
    await tester.pumpAndSettle();
    await check();
    await tapText(tester, 'Çeviri');
    await check();
    await tapText(tester, 'Keşfet');
    await tapText(tester, 'AI Planla');
    await check();
    await tapText(tester, 'Devam et');
    await check();
    await tapText(tester, 'Devam et');
    await check();
    await tapText(tester, 'Rotayı oluştur');
    await check();
    handle.dispose();
  });

  testWidgets('%200 yazı boyutunda taşma olmaz', (tester) async {
    await pumpApp(tester, textScale: 2);
    await tapText(tester, 'Hesabın yok mu? Kayıt ol');
    await tapText(tester, 'Hesabın var mı? Giriş yap');
    await tapText(tester, 'Misafir olarak gez');
    await tapText(tester, 'Kale Seyir Terası');
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tapText(tester, 'Harita & Ulaşım');
    await tapText(tester, 'Kale Seyir Terası');
    await tapText(tester, 'Profil');
    await tapText(tester, 'Çevrimdışı paketler');
    expect(tester.takeException(), isNull);
  });

  testWidgets('%200 yazı boyutunda asistan ve planlayıcı taşmaz', (tester) async {
    await pumpApp(tester, token: sessionToken, textScale: 2);
    await tapText(tester, 'AI Asistan');
    await tester.enterText(find.byType(TextField), 'müze');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Gönder'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Çeviri');
    await tapText(tester, 'Keşfet');
    await tapText(tester, 'AI Planla');
    await tapText(tester, 'Devam et');
    await tapText(tester, 'Devam et');
    await tapText(tester, 'Rotayı oluştur');
    expect(find.text('Günlük program'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('kapak fotoğrafı sahibiyle, yüklenmezse simgeyle görünür', (tester) async {
    final places = MockPlaceRepository(delay: Duration.zero);
    places.replace(
      Place.fromJson({
        ...places.places.first.toJson(),
        'coverUrl': 'https://foto.example/a.jpg#Deniz, CC BY 4.0',
        'hours': {
          for (var day = 1; day <= 7; day++) '$day': [0, 0],
        },
      }),
    );
    await pumpApp(tester, token: sessionToken, places: places);
    await tapText(tester, places.places.first.name.tr);
    expect(find.text('Fotoğraf: Deniz, CC BY 4.0'), findsOneWidget);
    // Testte ağ yoktur; fotoğrafın yerine kategori simgesi gelir.
    expect(find.byIcon(Icons.restaurant), findsWidgets);
    await tester.scrollUntilVisible(
      find.text('Ulaşım'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('24 saat açık'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('saati girilmemiş mekân kapalı görünmez', (tester) async {
    final places = MockPlaceRepository(delay: Duration.zero);
    places.replace(
      Place.fromJson({
        ...places.places.first.toJson(),
        'hours': <String, dynamic>{},
        'hoursKnown': false,
      }),
    );
    await pumpApp(tester, token: sessionToken, places: places);
    expect(find.text('Çalışma saati bilinmiyor'), findsOneWidget);
    await tapText(tester, places.places.first.name.tr);
    await tester.scrollUntilVisible(
      find.text('Ulaşım'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Çalışma saati bilinmiyor'), findsOneWidget);
    expect(find.text('Kapalı'), findsNothing);
    expect(find.text('Pazartesi'), findsNothing);
  });
}

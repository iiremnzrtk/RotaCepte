import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rotacepte/app.dart';
import 'package:rotacepte/core/settings/locale_controller.dart';
import 'package:rotacepte/core/storage/token_storage.dart';
import 'package:rotacepte/features/auth/data/auth_repository.dart';
import 'package:rotacepte/features/discover/data/place_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MemoryTokenStorage implements TokenStorage {
  String? token;

  @override
  Future<String?> read() async => token;

  @override
  Future<void> write(String value) async => token = value;

  @override
  Future<void> clear() async => token = null;
}

Future<MemoryTokenStorage> pumpApp(
  WidgetTester tester, {
  String? locale = 'tr',
  String? token,
  double textScale = 1,
}) async {
  tester.view.physicalSize = const Size(360, 780);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  SharedPreferences.setMockInitialValues({'locale': ?locale});
  final preferences = await SharedPreferences.getInstance();
  final storage = MemoryTokenStorage()..token = token;
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(preferences),
        tokenStorageProvider.overrideWithValue(storage),
        authRepositoryProvider.overrideWithValue(MockAuthRepository(delay: Duration.zero)),
        placeRepositoryProvider.overrideWithValue(const MockPlaceRepository(delay: Duration.zero)),
      ],
      child: const RotaCepteApp(),
    ),
  );
  await tester.pumpAndSettle();
  return storage;
}

Future<void> tapText(WidgetTester tester, String text) async {
  if (find.text(text).evaluate().isEmpty) {
    final list = find.byWidgetPredicate(
      (widget) => widget is Scrollable && widget.axisDirection == AxisDirection.down,
    );
    await tester.scrollUntilVisible(find.text(text), 200, scrollable: list.first);
  }
  final finder = find.text(text).last;
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

final sessionToken =
    'mock.${base64Url.encode(utf8.encode(jsonEncode({'sub': 'deniz@ornek.com', 'name': 'Deniz Kaya'})))}.unsigned';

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
    expect(find.text('Harita ve duraklar hazırlanıyor'), findsOneWidget);
    await tapText(tester, 'AI Asistan');
    expect(find.text('Asistan hazırlanıyor'), findsOneWidget);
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

  testWidgets('AI Planla ekranı açılır', (tester) async {
    await pumpApp(tester, token: sessionToken);
    await tapText(tester, 'AI Planla');
    expect(find.text('Rota planlayıcı hazırlanıyor'), findsOneWidget);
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
    await tapText(tester, 'Keşfet');
    await tapText(tester, 'Kale Seyir Terası');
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
    await tapText(tester, 'Profil');
    expect(tester.takeException(), isNull);
  });
}

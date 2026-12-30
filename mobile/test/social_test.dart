import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rotacepte/core/network/api_client.dart';
import 'package:rotacepte/features/discover/data/place_repository.dart';
import 'package:rotacepte/features/reviews/data/review.dart';
import 'package:rotacepte/features/reviews/data/review_photo.dart';
import 'package:rotacepte/features/reviews/data/review_repository.dart';

import 'support.dart';

class _Reviews extends MockReviewRepository {
  _Reviews(String? userId) : super(() => userId, delay: Duration.zero);

  int fetches = 0;
  bool photoFails = false;
  bool offline = false;

  @override
  Future<ReviewPage> fetch(String placeId, {required int page}) {
    fetches++;
    if (offline) throw const ApiException(503);
    return super.fetch(placeId, page: page);
  }

  @override
  Future<Review> addPhoto(String id, ReviewPhoto photo) {
    if (photoFails) throw const ApiException(503);
    return super.addPhoto(id, photo);
  }

  void add(String id, {String placeId = 'kale-terasi', String text = ''}) => reviews.insert(
    0,
    Review(
      id: id,
      placeId: placeId,
      userId: 'gezgin-9',
      rating: 3,
      date: DateTime(2026, 12, 28),
      text: text,
    ),
  );
}

void main() {
  const user = 'deniz@ornek.com';

  Future<void> openPlace(WidgetTester tester, {String waitFor = 'Yorumlar'}) async {
    await tapText(tester, 'Kale Seyir Terası');
    await tester.scrollUntilVisible(find.text(waitFor), 200);
    await tester.pumpAndSettle();
  }

  Finder field(String label) => find.widgetWithText(TextField, label);

  testWidgets('puan verilmeden gönderilmez; yorum fotoğrafla eklenir, düzenlenir, silinir', (
    tester,
  ) async {
    final reviews = _Reviews(user);
    await pumpApp(tester, token: sessionToken, reviews: reviews);
    await openPlace(tester);
    await tapText(tester, 'Yorum yaz');
    final button = find.widgetWithText(FilledButton, 'Önce puan ver');
    expect(tester.widget<FilledButton>(button).onPressed, isNull);

    await tester.tap(find.byTooltip('5 üzerinden 4 yıldız'));
    await tester.enterText(field('Yorumun (isteğe bağlı)'), '  Manzara çok güzel  ');
    await tapText(tester, 'Fotoğraf ekle');
    expect(find.bySemanticsLabel('Yorum fotoğrafı'), findsOneWidget);
    await tapText(tester, 'Yorumu yayınla');

    final saved = reviews.reviews.first;
    expect((saved.rating, saved.text, saved.photo != null), (4, 'Manzara çok güzel', true));
    expect(find.text('Senin yorumun'), findsOneWidget);
    expect(find.text('Yorum yaz'), findsNothing);

    await tapText(tester, 'Düzenle');
    await tester.tap(find.byTooltip('5 üzerinden 5 yıldız'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Yorumu yayınla');
    expect(reviews.reviews.first.rating, 5);

    await tapText(tester, 'Sil');
    await tapText(tester, 'Vazgeç');
    expect(reviews.reviews, hasLength(4));
    await tapText(tester, 'Sil');
    await tester.tap(find.widgetWithText(FilledButton, 'Sil'));
    await tester.pumpAndSettle();
    expect(reviews.reviews, hasLength(3));
    expect(find.text('Yorum yaz'), findsOneWidget);
  });

  testWidgets('fotoğraf yüklenemezse yeniden deneme ikinci yorum açmaz', (tester) async {
    final reviews = _Reviews(user)..photoFails = true;
    await pumpApp(tester, token: sessionToken, reviews: reviews);
    await openPlace(tester);
    await tapText(tester, 'Yorum yaz');
    await tester.tap(find.byTooltip('5 üzerinden 3 yıldız'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Fotoğraf ekle');
    await tapText(tester, 'Yorumu yayınla');
    expect(find.textContaining('fotoğraf yüklenemedi'), findsOneWidget);
    expect(reviews.reviews, hasLength(4));
    reviews.photoFails = false;
    await tapText(tester, 'Yorumu yayınla');
    expect(reviews.reviews, hasLength(4));
    expect(reviews.reviews.first.photo, isNotNull);
    expect(find.textContaining('fotoğraf yüklenemedi'), findsNothing);
  });

  testWidgets('uygun olmayan fotoğraf eklenmez', (tester) async {
    await pumpApp(
      tester,
      token: sessionToken,
      photos: FakePhotoPicker()..photo = utf8.encode('GIF89a'),
    );
    await openPlace(tester);
    await tapText(tester, 'Yorum yaz');
    await tapText(tester, 'Fotoğraf ekle');
    expect(find.textContaining('Yalnızca JPG veya PNG'), findsOneWidget);
  });

  testWidgets('liste 30 saniyede bir ve aşağı çekince yenilenir', (tester) async {
    final reviews = _Reviews(user);
    await pumpApp(tester, token: sessionToken, reviews: reviews);
    await openPlace(tester, waitFor: 'Yorum yaz');
    reviews.add('y1', text: 'Otomatik gelen yorum');
    await tester.pump(const Duration(seconds: 29));
    expect(find.text('Otomatik gelen yorum'), findsNothing);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('Otomatik gelen yorum', skipOffstage: false), findsOneWidget);

    // Bağlantı kesilirse eski liste kalır.
    reviews.offline = true;
    await tester.pump(const Duration(seconds: 31));
    await tester.pumpAndSettle();
    expect(find.text('Otomatik gelen yorum', skipOffstage: false), findsOneWidget);
    reviews.offline = false;

    // Uygulama arka plandayken istek gitmez.
    final before = reviews.fetches;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump(const Duration(seconds: 65));
    expect(reviews.fetches, before);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);

    await tester.drag(find.byType(ListView).last, const Offset(0, 6000));
    await tester.pumpAndSettle();
    final top = reviews.fetches;
    await tester.fling(find.byType(ListView).last, const Offset(0, 400), 1000);
    await tester.pumpAndSettle();
    expect(reviews.fetches, greaterThan(top));

    // Ekran kapanınca zamanlayıcı da durur.
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    final closed = reviews.fetches;
    await tester.pump(const Duration(seconds: 65));
    expect(reviews.fetches, closed);
  });

  testWidgets('sayfalar eklenir, yenileme açılan sayfaları kapatmaz', (tester) async {
    final reviews = _Reviews(user);
    for (var i = 1; i <= 5; i++) {
      reviews.add('y$i', text: 'yorum $i');
    }
    await pumpApp(tester, token: sessionToken, reviews: reviews);
    await openPlace(tester, waitFor: 'Yorum yaz');
    await tapText(tester, 'Daha fazla yorum');
    expect(find.text('Daha fazla yorum', skipOffstage: false), findsNothing);
    await tester.pump(const Duration(seconds: 31));
    await tester.pumpAndSettle();
    expect(find.text('yorum 1', skipOffstage: false), findsOneWidget);
    expect(find.textContaining('ucuz tur', skipOffstage: false), findsOneWidget);
  });

  testWidgets('misafir yazamaz ve bildiremez', (tester) async {
    await pumpApp(tester);
    await tapText(tester, 'Misafir olarak gez');
    await openPlace(tester);
    await tester.scrollUntilVisible(find.textContaining('ucuz tur'), 200);
    expect(find.text('Bildir'), findsNothing);
    await tapText(tester, 'Yorum yazmak için giriş yap');
    expect(find.text('Misafir olarak gez'), findsOneWidget);
  });

  testWidgets('yorum bildirilir', (tester) async {
    final reviews = _Reviews(user);
    await pumpApp(tester, token: sessionToken, reviews: reviews);
    await openPlace(tester, waitFor: 'Yorum yaz');
    await tapText(tester, 'Bildir');
    await tapText(tester, 'Uygunsuz fotoğraf');
    await tester.enterText(field('Açıklama (isteğe bağlı)'), 'yüz görünüyor');
    await tapText(tester, 'Bildirimi gönder');
    expect(reviews.reports.first.reason, 'Uygunsuz fotoğraf: yüz görünüyor');
    expect(find.text('Bildirimin yöneticiye iletildi.'), findsOneWidget);
  });

  testWidgets('işletme sahibi saatleri, spesiyalleri ve yanıtı kaydeder', (tester) async {
    const email = 'isletme@ornek.com';
    final reviews = _Reviews(email);
    final places = MockPlaceRepository(delay: Duration.zero);
    await pumpApp(tester, token: tokenFor(email), reviews: reviews, places: places);
    await tapText(tester, 'Profil');
    expect(find.text('Yönetici paneli'), findsNothing);
    await tapText(tester, 'İşletmem');
    await tapText(tester, 'Liman Sofrası');

    await tester.tap(find.widgetWithText(SwitchListTile, 'Pazartesi'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Saatleri kaydet');
    final hours = places.places.first.hours;
    expect(hours.keys, isNot(contains(1)));
    expect(hours[2]!.label, '11:00 – 23:00');
    expect(find.text('Kaydedildi.'), findsOneWidget);

    await tester.ensureVisible(find.widgetWithText(SwitchListTile, 'Pazartesi'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(SwitchListTile, 'Pazartesi'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Pazartesi saatlerini her güne uygula');
    await tapText(tester, 'Saatleri kaydet');
    final everyDay = places.places.first.hours;
    expect(everyDay.keys, hasLength(7));
    expect(everyDay.values.map((hours) => hours.label).toSet(), {everyDay[1]!.label});

    await tapText(tester, 'Spesiyal ekle');
    await tapText(tester, 'Spesiyalleri kaydet');
    expect(find.text('Bu alanı doldur.'), findsOneWidget);
    await tester.enterText(field('Spesiyalin adı').last, 'Balık çorbası');
    await tester.enterText(field('Fiyat, ₺ (isteğe bağlı)').last, 'bedava');
    await tapText(tester, 'Spesiyalleri kaydet');
    expect(find.textContaining('Fiyatı 120'), findsOneWidget);
    await tester.enterText(field('Fiyat, ₺ (isteğe bağlı)').last, '95,50');
    await tapText(tester, 'Spesiyalleri kaydet');
    final specials = places.places.first.specials;
    expect(specials.map((s) => s.priceTry), [420, 160, 95.5]);
    expect(specials.last.name.tr, 'Balık çorbası');

    await tapText(tester, 'Spesiyali çıkar');
    await tapText(tester, 'Spesiyalleri kaydet');
    expect(places.places.first.specials, hasLength(2));

    expect(find.text('Bildir'), findsOneWidget);
    await tapText(tester, 'Yanıtla');
    await tester.enterText(field('Yanıtın'), 'Teşekkür ederiz');
    await tester.pumpAndSettle();
    await tapText(tester, 'Yanıtı yayınla');
    expect(reviews.byId('ornek-3').reply, 'Teşekkür ederiz');
    expect(find.text('Teşekkür ederiz'), findsOneWidget);
  });

  testWidgets('yönetici raporlanan yorumu görür, gizler ve yayınlar', (tester) async {
    const email = 'admin@ornek.com';
    final reviews = _Reviews(email);
    await pumpApp(tester, token: tokenFor(email), reviews: reviews);
    await tapText(tester, 'Profil');
    await tapText(tester, 'Yönetici paneli');
    expect(find.text('• Reklam veya spam'), findsOneWidget);
    await tapText(tester, 'Yorumu göster');
    expect(find.textContaining('ucuz tur'), findsOneWidget);
    await tapText(tester, 'Gizle');
    expect(reviews.byId('ornek-2').visible, isFalse);
    expect(find.text('İncelendi, gizli'), findsOneWidget);
    await tapText(tester, 'Yayınla');
    expect(reviews.byId('ornek-2').visible, isTrue);
  });

  testWidgets('yönetici mekân ve hat ekler, düzenler, siler', (tester) async {
    const email = 'admin@ornek.com';
    final places = MockPlaceRepository(delay: Duration.zero);
    await pumpApp(tester, token: tokenFor(email), places: places);
    await tapText(tester, 'Profil');
    await tapText(tester, 'Yönetici paneli');
    await tapText(tester, 'Mekânlar');
    await tapText(tester, 'Mekân ekle');
    await tapText(tester, 'Mekânı kaydet');
    expect(find.text('Bu alanı doldur.'), findsNWidgets(2));
    await tester.enterText(field('Mekân adı'), 'Yeni Müze');
    await tester.enterText(field('Enlem'), '41,63');
    await tester.enterText(field('Boylam'), '200');
    await tester.ensureVisible(find.byType(DropdownButtonFormField<int>));
    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();
    await tapText(tester, 'Gezi ve kültür');
    await tapText(tester, 'Mekânı kaydet');
    expect(find.text('-180 ile 180 arasında bir sayı yaz.'), findsOneWidget);
    await tester.enterText(field('Boylam'), '32.33');
    await tapText(tester, 'Mekânı kaydet');
    expect(places.places.last.name.tr, 'Yeni Müze');
    expect(places.places.last.location.latitude, 41.63);
    expect(find.text('Mekânı düzenle'), findsOneWidget);

    await tapText(tester, 'Hat ekle');
    await tapText(tester, 'Metro');
    await tester.enterText(field('Hat kodu'), 'M9');
    await tester.enterText(field('Durak adı'), 'Müze');
    await tester.enterText(field('Enlem').last, '41.6');
    await tester.enterText(field('Boylam').last, '32.3');
    await tapText(tester, 'Hattı kaydet');
    expect(places.places.last.transit.single.line, 'M9');
    await tapText(tester, 'Metro M9');
    await tester.enterText(field('Durak adı'), 'Meydan');
    await tapText(tester, 'Hattı kaydet');
    expect(places.places.last.transit.single.stop, 'Meydan');
    await tester.tap(find.byTooltip('M9 hattını sil'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Sil'));
    await tester.pumpAndSettle();
    expect(places.places.last.transit, isEmpty);

    await tapText(tester, 'Mekânı sil');
    await tester.tap(find.widgetWithText(FilledButton, 'Sil'));
    await tester.pumpAndSettle();
    expect(places.places, hasLength(6));
    expect(find.text('Yönetici paneli'), findsOneWidget);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('yeni ekranlar erişilebilir, yazı boyutu $scale', (tester) async {
      final handle = tester.ensureSemantics();
      Future<void> check() async {
        expect(tester.takeException(), isNull);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
      }

      Future<void> back() async {
        await tester.tap(find.byType(BackButton).last);
        await tester.pumpAndSettle();
      }

      Future<void> closeSheet() async {
        Navigator.of(tester.element(find.byType(BottomSheet))).pop();
        await tester.pumpAndSettle();
      }

      await pumpApp(tester, token: tokenFor('isletme@ornek.com'), textScale: scale);
      await openPlace(tester, waitFor: 'Yorum yaz');
      await check();
      await tapText(tester, 'Yorum yaz');
      await tester.tap(find.byTooltip('5 üzerinden 4 yıldız'));
      await tester.pumpAndSettle();
      await check();
      await closeSheet();
      await tapText(tester, 'Bildir');
      await check();
      await closeSheet();
      await back();
      await tapText(tester, 'Profil');
      await tapText(tester, 'İşletmem');
      await check();
      await tapText(tester, 'Liman Sofrası');
      await check();
      await tapText(tester, 'Spesiyalleri kaydet');
      await check();
      // "Kaydedildi" bildirimi kapanmadan alttaki düğmeye dokunulamaz.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tapText(tester, 'Yanıtla');
      expect(find.byType(BottomSheet), findsOneWidget);
      await check();

      await tester.pumpWidget(const SizedBox());
      await pumpApp(tester, token: tokenFor('admin@ornek.com'), textScale: scale);
      await tapText(tester, 'Profil');
      await tapText(tester, 'Yönetici paneli');
      await tapText(tester, 'Yorumu göster');
      await check();
      await tapText(tester, 'Mekânlar');
      await check();
      await tapText(tester, 'Liman Sofrası');
      await check();
      await tapText(tester, 'Hat ekle');
      await check();
      handle.dispose();
    });
  }
}

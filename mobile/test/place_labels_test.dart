import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rotacepte/features/discover/data/ankara_places.dart';
import 'package:rotacepte/features/discover/data/mock_places.dart';
import 'package:rotacepte/features/discover/data/place.dart';
import 'package:rotacepte/features/discover/data/place_insights.dart';
import 'package:rotacepte/features/discover/widgets/place_labels.dart';
import 'package:rotacepte/l10n/app_localizations.dart';

void main() {
  Future<void> show(WidgetTester tester, Widget child) => tester.pumpWidget(
    MaterialApp(
      locale: const Locale('tr'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: child),
    ),
  );

  testWidgets('yorumu olmayan yer 0 puanlı görünmez', (tester) async {
    final json = mockPlaces.first.toJson();
    await show(tester, PlaceFacts(Place.fromJson({...json, 'reviewCount': 0, 'rating': 0})));
    expect(find.text('Henüz puan yok'), findsOneWidget);
    expect(find.byIcon(Icons.star), findsNothing);
    await show(tester, PlaceFacts(mockPlaces.first));
    expect(find.byIcon(Icons.star), findsOneWidget);
  });

  testWidgets('bütün gün açık yer 24 saat açık yazar', (tester) async {
    final place = mockPlaces.first.copyWith(
      hours: {for (var day = 1; day <= 7; day++) day: const OpeningHours(0, 0)},
    );
    await show(tester, OpenStatus(place));
    expect(find.text('24 saat açık'), findsOneWidget);
  });

  test('hazır Ankara yazıları başka şehirde gösterilmez', () {
    expect(hasInsights(ankaraPlaces.first), isTrue);
    expect(mockPlaces.where(hasInsights), isEmpty);
  });
}

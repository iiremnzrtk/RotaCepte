import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rotacepte/core/theme/season_theme.dart';
import 'package:rotacepte/features/discover/discover_providers.dart';
import 'package:rotacepte/features/discover/widgets/city_illustrations.dart';

void main() {
  testWidgets('her şehrin ana ekranda kartı var', (tester) async {
    tester.view.physicalSize = const Size(2400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    String? chosen;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CityShowcaseStrip(
            places: const [],
            selectedCity: null,
            palette: seasonPalettes.values.first,
            onSelectCity: (city) => chosen = city,
          ),
        ),
      ),
    );
    for (final city in cities) {
      await tester.tap(find.text(city));
      expect(chosen, city);
    }
  });
}

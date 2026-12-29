import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../discover/data/place.dart';

class SavedRoute {
  const SavedRoute({required this.name, required this.days, required this.stops});

  final LocalizedText name;
  final int days;
  final int stops;
}

/// Örnek veri. Gerçek rotalar Faz 8'de kaydedilir.
final savedRoutesProvider = Provider<List<SavedRoute>>(
  (ref) => const [
    SavedRoute(
      name: LocalizedText(tr: 'Liman ve kale turu', en: 'Harbour and castle tour'),
      days: 1,
      stops: 4,
    ),
    SavedRoute(
      name: LocalizedText(tr: 'Hafta sonu lezzetleri', en: 'Weekend flavours'),
      days: 2,
      stops: 7,
    ),
  ],
);

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../discover/data/place.dart';

class SavedRoute {
  const SavedRoute({
    required this.id,
    required this.name,
    required this.days,
    required this.placeIds,
  });

  factory SavedRoute.fromJson(Map<String, dynamic> json) => SavedRoute(
    id: json['id'] as String,
    name: LocalizedText.fromJson(json['name'] as Map<String, dynamic>),
    days: json['days'] as int,
    placeIds: (json['placeIds'] as List<dynamic>).cast<String>(),
  );

  final String id;
  final LocalizedText name;
  final int days;
  final List<String> placeIds;

  int get stops => placeIds.length;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name.toJson(),
    'days': days,
    'placeIds': placeIds,
  };
}

/// Örnek veri. Gerçek rotalar Faz 8'de kaydedilir; örnekler sahte mekânlara
/// bağlı olduğundan API kullanılırken liste boştur.
final savedRoutesProvider = Provider<List<SavedRoute>>(
  (ref) => apiBaseUrl.isNotEmpty
      ? const []
      : const [
          SavedRoute(
            id: 'liman-kale',
            name: LocalizedText(tr: 'Liman ve kale turu', en: 'Harbour and castle tour'),
            days: 1,
            placeIds: ['liman-sofrasi', 'kale-terasi', 'kent-muzesi', 'cinar-kahvesi'],
          ),
          SavedRoute(
            id: 'hafta-sonu',
            name: LocalizedText(tr: 'Hafta sonu lezzetleri', en: 'Weekend flavours'),
            days: 2,
            placeIds: ['cinar-kahvesi', 'kent-muzesi', 'liman-sofrasi'],
          ),
        ],
);

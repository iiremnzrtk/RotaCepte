enum PlaceCategory { gastronomy, sights, care }

enum TransitType { bus, metro, train }

/// Backend çeviriyi üstlenene kadar iki dilli örnek metin.
class LocalizedText {
  const LocalizedText({required this.tr, required this.en});

  final String tr;
  final String en;

  String of(String languageCode) => languageCode == 'tr' ? tr : en;
}

/// Gün içindeki dakikalarla açılış-kapanış. Kapanış açılıştan küçükse ertesi
/// güne sarkar (ör. 18:00-02:00).
class OpeningHours {
  const OpeningHours(this.openMinute, this.closeMinute);

  final int openMinute;
  final int closeMinute;

  bool get crossesMidnight => closeMinute <= openMinute;

  String get label => '${_format(openMinute)} – ${_format(closeMinute)}';

  static String _format(int minute) =>
      '${(minute ~/ 60 % 24).toString().padLeft(2, '0')}:${(minute % 60).toString().padLeft(2, '0')}';
}

class Special {
  const Special(this.name, this.priceTry);

  final LocalizedText name;
  final int priceTry;
}

class TransitStop {
  const TransitStop({
    required this.type,
    required this.line,
    required this.stop,
    required this.walkMinutes,
  });

  final TransitType type;
  final String line;
  final String stop;
  final int walkMinutes;
}

class Place {
  const Place({
    required this.id,
    required this.name,
    required this.category,
    required this.district,
    required this.description,
    required this.rating,
    required this.reviewCount,
    required this.priceLevel,
    required this.distanceMeters,
    required this.hours,
    this.specials = const [],
    this.transit = const [],
    this.audioGuide,
  });

  final String id;
  final LocalizedText name;
  final PlaceCategory category;
  final String district;
  final LocalizedText description;
  final double rating;
  final int reviewCount;

  /// 1-3 arası fiyat segmenti; ücretsiz yerlerde 0.
  final int priceLevel;
  final int distanceMeters;

  /// Anahtar [DateTime.weekday] (1 = pazartesi). Olmayan gün kapalıdır.
  final Map<int, OpeningHours> hours;
  final List<Special> specials;
  final List<TransitStop> transit;

  /// Sesli rehberin süresi; rehber yoksa `null`.
  final Duration? audioGuide;

  bool isOpenAt(DateTime time) {
    final minute = time.hour * 60 + time.minute;
    final today = hours[time.weekday];
    if (today != null && minute >= today.openMinute) {
      if (today.crossesMidnight || minute < today.closeMinute) return true;
    }
    final yesterday = hours[time.weekday == 1 ? 7 : time.weekday - 1];
    return yesterday != null && yesterday.crossesMidnight && minute < yesterday.closeMinute;
  }
}

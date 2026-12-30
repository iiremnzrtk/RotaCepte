import '../../../core/geo/geo_point.dart';

enum PlaceCategory { gastronomy, sights, care }

enum TransitType { bus, metro, train }

/// Backend çeviriyi üstlenene kadar iki dilli örnek metin.
class LocalizedText {
  const LocalizedText({required this.tr, required this.en});

  /// Tek dilli kaynak (API) için iki dilde de aynı metin.
  const LocalizedText.same(String text) : this(tr: text, en: text);

  factory LocalizedText.fromJson(Map<String, dynamic> json) =>
      LocalizedText(tr: json['tr'] as String, en: json['en'] as String);

  final String tr;
  final String en;

  Map<String, dynamic> toJson() => {'tr': tr, 'en': en};

  String of(String languageCode) => languageCode == 'tr' ? tr : en;
}

/// Gün içindeki dakikalarla açılış-kapanış. Kapanış açılıştan küçükse ertesi
/// güne sarkar (ör. 18:00-02:00).
class OpeningHours {
  const OpeningHours(this.openMinute, this.closeMinute);

  final int openMinute;
  final int closeMinute;

  bool get allDay => openMinute == closeMinute;

  bool get crossesMidnight => closeMinute <= openMinute;

  String get label => '${_format(openMinute)} – ${_format(closeMinute)}';

  static String _format(int minute) =>
      '${(minute ~/ 60 % 24).toString().padLeft(2, '0')}:${(minute % 60).toString().padLeft(2, '0')}';
}

class Special {
  const Special(this.name, this.priceTry, {this.description = ''});

  factory Special.fromJson(Map<String, dynamic> json) => Special(
    LocalizedText.fromJson(json['name'] as Map<String, dynamic>),
    json['priceTry'] as num?,
    description: json['description'] as String? ?? '',
  );

  final LocalizedText name;

  /// Fiyat girilmemişse `null`.
  final num? priceTry;
  final String description;

  Map<String, dynamic> toJson() => {
    'name': name.toJson(),
    'priceTry': priceTry,
    'description': description,
  };
}

class TransitStop {
  const TransitStop({
    required this.type,
    required this.line,
    required this.stop,
    required this.walkMinutes,
    required this.location,
    this.transferNote,
  });

  factory TransitStop.fromJson(Map<String, dynamic> json) => TransitStop(
    type: TransitType.values.byName(json['type'] as String),
    line: json['line'] as String,
    stop: json['stop'] as String,
    walkMinutes: json['walkMinutes'] as int,
    location: GeoPoint.fromJson(json['location'] as List<dynamic>),
    transferNote: switch (json['transferNote']) {
      final Map<String, dynamic> note => LocalizedText.fromJson(note),
      _ => null,
    },
  );

  final TransitType type;
  final String line;
  final String stop;
  final int walkMinutes;
  final GeoPoint location;
  final LocalizedText? transferNote;

  Map<String, dynamic> toJson() => {
    'type': type.name,
    'line': line,
    'stop': stop,
    'walkMinutes': walkMinutes,
    'location': location.toJson(),
    'transferNote': transferNote?.toJson(),
  };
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
    required this.location,
    required this.hours,
    this.hoursKnown = true,
    this.distanceMeters,
    this.specials = const [],
    this.transit = const [],
    this.audioGuide,
    this.audioGuideUrl,
    this.imageUrl,
    this.coverUrl,
  });

  factory Place.fromJson(Map<String, dynamic> json) => Place(
    id: json['id'] as String,
    name: LocalizedText.fromJson(json['name'] as Map<String, dynamic>),
    category: PlaceCategory.values.byName(json['category'] as String),
    district: json['district'] as String,
    description: LocalizedText.fromJson(json['description'] as Map<String, dynamic>),
    rating: (json['rating'] as num).toDouble(),
    reviewCount: json['reviewCount'] as int,
    priceLevel: json['priceLevel'] as int,
    distanceMeters: json['distanceMeters'] as int?,
    location: GeoPoint.fromJson(json['location'] as List<dynamic>),
    hours: {
      for (final MapEntry(:key, :value) in (json['hours'] as Map<String, dynamic>).entries)
        int.parse(key): OpeningHours((value as List<dynamic>)[0] as int, value[1] as int),
    },
    hoursKnown: json['hoursKnown'] as bool? ?? true,
    specials: [
      for (final item in json['specials'] as List<dynamic>)
        Special.fromJson(item as Map<String, dynamic>),
    ],
    transit: [
      for (final item in json['transit'] as List<dynamic>)
        TransitStop.fromJson(item as Map<String, dynamic>),
    ],
    audioGuide: switch (json['audioGuideSeconds']) {
      final int seconds => Duration(seconds: seconds),
      _ => null,
    },
    audioGuideUrl: switch (json['audioGuideUrl']) {
      final String url => Uri.parse(url),
      _ => null,
    },
    imageUrl: json['imageUrl'] as String?,
    coverUrl: switch (json['coverUrl']) {
      final String url => Uri.parse(url),
      _ => null,
    },
  );

  final String id;
  final LocalizedText name;
  final PlaceCategory category;
  final String district;
  final LocalizedText description;
  final double rating;
  final int reviewCount;

  /// 1-3 arası fiyat segmenti; ücretsiz yerlerde 0.
  final int priceLevel;

  /// Konum bilinmeden yapılan aramada `null`.
  final int? distanceMeters;
  final GeoPoint location;

  /// Anahtar [DateTime.weekday] (1 = pazartesi). Olmayan gün kapalıdır.
  final Map<int, OpeningHours> hours;

  /// Saat hiç girilmemişse `false`; o zaman boş [hours] kapalı demek değildir.
  final bool hoursKnown;
  final List<Special> specials;
  final List<TransitStop> transit;

  /// Sesli rehberin süresi; bilinmiyorsa `null`.
  final Duration? audioGuide;

  /// Ses kaydının adresi; kayıt henüz yoksa `null`.
  final Uri? audioGuideUrl;

  /// Mekân görseli (yerel asset yolu veya ağ adresi).
  final String? imageUrl;

  /// Kapak fotoğrafı; `#` sonrasında fotoğrafın sahibi ve lisansı yazar.
  final Uri? coverUrl;

  String get coverCredit => Uri.decodeComponent(coverUrl?.fragment ?? '');

  Place copyWith({
    LocalizedText? name,
    PlaceCategory? category,
    String? district,
    LocalizedText? description,
    int? priceLevel,
    GeoPoint? location,
    Map<int, OpeningHours>? hours,
    List<Special>? specials,
    List<TransitStop>? transit,
  }) => Place(
    id: id,
    name: name ?? this.name,
    category: category ?? this.category,
    district: district ?? this.district,
    description: description ?? this.description,
    rating: rating,
    reviewCount: reviewCount,
    priceLevel: priceLevel ?? this.priceLevel,
    distanceMeters: distanceMeters,
    location: location ?? this.location,
    hours: hours ?? this.hours,
    hoursKnown: hours != null || hoursKnown,
    specials: specials ?? this.specials,
    transit: transit ?? this.transit,
    audioGuide: audioGuide,
    audioGuideUrl: audioGuideUrl,
    imageUrl: imageUrl,
    coverUrl: coverUrl,
  );

  bool get hasAudioGuide => audioGuide != null || audioGuideUrl != null;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name.toJson(),
    'category': category.name,
    'district': district,
    'description': description.toJson(),
    'rating': rating,
    'reviewCount': reviewCount,
    'priceLevel': priceLevel,
    'distanceMeters': distanceMeters,
    'location': location.toJson(),
    'hours': {
      for (final MapEntry(:key, :value) in hours.entries)
        '$key': [value.openMinute, value.closeMinute],
    },
    'hoursKnown': hoursKnown,
    'specials': [for (final special in specials) special.toJson()],
    'transit': [for (final stop in transit) stop.toJson()],
    'audioGuideSeconds': audioGuide?.inSeconds,
    'audioGuideUrl': audioGuideUrl?.toString(),
    if (imageUrl != null) 'imageUrl': imageUrl,
    'coverUrl': coverUrl?.toString(),
  };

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

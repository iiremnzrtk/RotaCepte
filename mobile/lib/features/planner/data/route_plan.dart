/// Yapay zekânın ürettiği saatlik program. JSON biçimi API'deki
/// `ai_program_json` ile aynıdır, çevrimdışı pakette de böyle saklanır.
class RoutePlan {
  const RoutePlan({required this.summary, required this.days, this.startDate});

  factory RoutePlan.fromJson(Map<String, dynamic> json) => RoutePlan(
    summary: json['ozet'] as String? ?? '',
    startDate: DateTime.tryParse(json['baslangic_tarihi'] as String? ?? ''),
    days: [
      for (final day in json['gunler'] as List<dynamic>? ?? const [])
        PlanDay.fromJson(day as Map<String, dynamic>),
    ],
  );

  final String summary;
  final List<PlanDay> days;

  /// İlk günün tarihi; eski rotalarda yoktur.
  final DateTime? startDate;

  /// Kayıtlı mekânlar, programdaki sırayla ve yinelenmeden.
  List<String> get placeIds => {
    for (final day in days)
      for (final stop in day.stops) ?stop.placeId,
  }.toList();

  Map<String, dynamic> toJson() => {
    'ozet': summary,
    'baslangic_tarihi': ?startDate?.toIso8601String().substring(0, 10),
    'gunler': [for (final day in days) day.toJson()],
  };
}

class PlanDay {
  const PlanDay({required this.number, required this.theme, required this.stops});

  factory PlanDay.fromJson(Map<String, dynamic> json) => PlanDay(
    number: json['gun'] as int,
    theme: json['tema'] as String? ?? '',
    stops: [
      for (final stop in json['duraklar'] as List<dynamic>? ?? const [])
        PlanStop.fromJson(stop as Map<String, dynamic>),
    ],
  );

  final int number;
  final String theme;
  final List<PlanStop> stops;

  Map<String, dynamic> toJson() => {
    'gun': number,
    'tema': theme,
    'duraklar': [for (final stop in stops) stop.toJson()],
  };
}

class PlanStop {
  const PlanStop({
    required this.time,
    required this.name,
    required this.activity,
    required this.minutes,
    this.placeId,
    this.note,
  });

  factory PlanStop.fromJson(Map<String, dynamic> json) => PlanStop(
    time: json['saat'] as String,
    placeId: switch (json['mekan_id']) {
      null => null,
      final Object id => '$id',
    },
    name: json['mekan_adi'] as String,
    activity: json['aktivite'] as String? ?? '',
    minutes: json['sure_dakika'] as int,
    note: json['notlar'] as String?,
  );

  final String time;

  /// Program veritabanında olmayan bir yer önerdiyse `null`.
  final String? placeId;
  final String name;
  final String activity;
  final int minutes;
  final String? note;

  Map<String, dynamic> toJson() => {
    'saat': time,
    'mekan_id': placeId,
    'mekan_adi': name,
    'aktivite': activity,
    'sure_dakika': minutes,
    'notlar': note,
  };
}

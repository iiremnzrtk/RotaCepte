import 'place.dart';

Map<int, OpeningHours> _daily(OpeningHours hours, {Set<int> closed = const {}}) => {
  for (var day = 1; day <= 7; day++)
    if (!closed.contains(day)) day: hours,
};

/// Kurgusal örnek kayıtlar. Gerçek işletme, fiyat veya hat bilgisi değildir.
final mockPlaces = <Place>[
  Place(
    id: 'liman-sofrasi',
    name: const LocalizedText(tr: 'Liman Sofrası', en: 'Harbour Table'),
    category: PlaceCategory.gastronomy,
    district: 'Liman',
    description: const LocalizedText(
      tr: 'Günlük balık ve bol yeşillikli salata sunan, deniz kenarında küçük bir lokanta.',
      en: 'A small seaside restaurant serving the catch of the day with a generous green salad.',
    ),
    rating: 4.6,
    reviewCount: 212,
    priceLevel: 2,
    distanceMeters: 350,
    hours: _daily(const OpeningHours(11 * 60, 23 * 60)),
    specials: const [
      Special(LocalizedText(tr: 'Izgara levrek', en: 'Grilled sea bass'), 420),
      Special(LocalizedText(tr: 'Liman salatası', en: 'Harbour salad'), 160),
    ],
    transit: const [TransitStop(type: TransitType.bus, line: 'L1', stop: 'Liman', walkMinutes: 3)],
  ),
  Place(
    id: 'kale-terasi',
    name: const LocalizedText(tr: 'Kale Seyir Terası', en: 'Castle Viewpoint'),
    category: PlaceCategory.sights,
    district: 'Kale',
    description: const LocalizedText(
      tr: 'Eski surların üstünden limanı ve şehri gören seyir noktası. Gün batımında kalabalık olur.',
      en: 'A viewpoint on the old walls overlooking the harbour and the city. Busy at sunset.',
    ),
    rating: 4.8,
    reviewCount: 540,
    priceLevel: 0,
    distanceMeters: 900,
    hours: _daily(const OpeningHours(8 * 60, 20 * 60)),
    transit: const [
      TransitStop(type: TransitType.bus, line: 'K2', stop: 'Kale Kapısı', walkMinutes: 6),
      TransitStop(type: TransitType.metro, line: 'M1', stop: 'Meydan', walkMinutes: 14),
    ],
    audioGuide: const Duration(minutes: 3, seconds: 20),
  ),
  Place(
    id: 'kent-muzesi',
    name: const LocalizedText(tr: 'Kent Belleği Müzesi', en: 'City Memory Museum'),
    category: PlaceCategory.sights,
    district: 'Çarşı',
    description: const LocalizedText(
      tr: 'Şehrin gündelik yaşamını fotoğraflar, mektuplar ve ev eşyalarıyla anlatan müze.',
      en: 'A museum telling the story of daily life through photographs, letters and household objects.',
    ),
    rating: 4.4,
    reviewCount: 98,
    priceLevel: 1,
    distanceMeters: 1200,
    hours: _daily(const OpeningHours(9 * 60, 17 * 60), closed: {1}),
    transit: const [
      TransitStop(type: TransitType.metro, line: 'M1', stop: 'Çarşı', walkMinutes: 4),
      TransitStop(type: TransitType.train, line: 'B1', stop: 'Merkez Gar', walkMinutes: 11),
    ],
    audioGuide: const Duration(minutes: 5, seconds: 45),
  ),
  Place(
    id: 'cinar-kahvesi',
    name: const LocalizedText(tr: 'Çınaraltı Kahvesi', en: 'Plane Tree Coffee House'),
    category: PlaceCategory.gastronomy,
    district: 'Çarşı',
    description: const LocalizedText(
      tr: 'Ulu çınarın gölgesinde Türk kahvesi ve ev yapımı tatlılar.',
      en: 'Turkish coffee and homemade desserts in the shade of an old plane tree.',
    ),
    rating: 4.5,
    reviewCount: 176,
    priceLevel: 1,
    distanceMeters: 1100,
    hours: _daily(const OpeningHours(8 * 60, 24 * 60)),
    specials: const [
      Special(LocalizedText(tr: 'Közde Türk kahvesi', en: 'Ember-brewed Turkish coffee'), 90),
      Special(LocalizedText(tr: 'Fırın sütlaç', en: 'Baked rice pudding'), 120),
    ],
    transit: const [
      TransitStop(type: TransitType.metro, line: 'M1', stop: 'Çarşı', walkMinutes: 2),
    ],
  ),
  Place(
    id: 'usta-berber',
    name: const LocalizedText(tr: 'Usta Makas Berber', en: 'Master Scissors Barber'),
    category: PlaceCategory.care,
    district: 'Meydan',
    description: const LocalizedText(
      tr: 'Randevusuz saç ve sakal tıraşı. İngilizce konuşan personel var.',
      en: 'Walk-in haircuts and shaves. English-speaking staff available.',
    ),
    rating: 4.7,
    reviewCount: 64,
    priceLevel: 1,
    distanceMeters: 600,
    hours: _daily(const OpeningHours(9 * 60, 20 * 60), closed: {7}),
    transit: const [TransitStop(type: TransitType.bus, line: 'L1', stop: 'Meydan', walkMinutes: 1)],
  ),
  Place(
    id: 'nane-bakim',
    name: const LocalizedText(tr: 'Nane Kuaför ve Bakım', en: 'Mint Hair & Care'),
    category: PlaceCategory.care,
    district: 'Liman',
    description: const LocalizedText(
      tr: 'Saç, el ve cilt bakımı. Yoğun saatlerde randevu önerilir.',
      en: 'Hair, hand and skin care. Booking is recommended at busy hours.',
    ),
    rating: 4.3,
    reviewCount: 41,
    priceLevel: 2,
    distanceMeters: 450,
    hours: _daily(const OpeningHours(10 * 60, 19 * 60), closed: {7}),
  ),
];

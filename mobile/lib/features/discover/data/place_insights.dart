import 'ankara_places.dart';
import 'place.dart';

/// Aşağıdaki yazı ve fotoğraflar Ankara için hazırlandı; başka şehirdeki yerlerde gösterilmez.
bool hasInsights(Place place) => _ankaraIds.contains(place.id);

final _ankaraIds = {for (final place in ankaraPlaces) place.id};

/// Mekân detayında gösterilecek ek galeri fotoğrafları (özellikle müzeler ve tarihi yerler).
List<String> galleryPhotosFor(Place place) {
  final primary = place.imageUrl;
  final list = <String>[
    if (primary != null && primary.isNotEmpty) primary,
    if (place.category == PlaceCategory.sights) ...[
      if (place.name.tr.contains('Müze') || place.name.tr.contains('Sanat')) ...[
        'assets/images/muze_galeri.jpg',
        'assets/images/etnografya_muzesi.jpg',
        'assets/images/birinci_meclis.jpg',
        'assets/images/ikinci_meclis.jpg',
      ] else ...[
        'assets/images/ankara_kalesi.jpg',
        'assets/images/kale_sokak.jpg',
        'assets/images/park_agac.jpg',
      ],
    ] else if (place.category == PlaceCategory.gastronomy) ...[
      'assets/images/aspava_kebap.jpg',
      'assets/images/espresso_kafe.jpg',
      'assets/images/baklava_tatli.jpg',
    ] else ...[
      'assets/images/berber_kuafor.jpg',
      'assets/images/kuafor.jpg',
    ],
  ];
  return list.toSet().take(4).toList();
}

/// Mekâna özel bilgilendirici kısa yazı ve sosyal kullanım etiketleri.
({String summary, List<String> tags}) insightsFor(Place place, String languageCode) {
  final name = place.name.tr.toLowerCase();
  if (languageCode != 'tr') {
    return switch (place.category) {
      PlaceCategory.sights => (
        summary: 'Ideal for cultural walks, guided audio exploration, and photography.',
        tags: const ['Audio Guide Ready', 'Great for Photos', 'Weekend Route'],
      ),
      PlaceCategory.gastronomy => (
        summary: 'Great spot to meet friends, celebrate birthdays, or enjoy local flavors.',
        tags: const ['Friends Meetup', 'Birthday Friendly', 'Local Favorite'],
      ),
      PlaceCategory.care => (
        summary: 'Preferred for daily grooming as well as engagement & special-day styling.',
        tags: const ['Engagement & Bridal', 'Appointment Friendly', 'Clean Studio'],
      ),
    };
  }

  if (place.category == PlaceCategory.sights) {
    if (name.contains('müze') || name.contains('tbmm') || name.contains('köşk')) {
      return (
        summary: 'Tarihi atmosferi ve sergileriyle kültür gezileri için birebir. Sesli anlatımı açarak eserlerin ve salonların hikâyesini adım adım dinleyebilirsin.',
        tags: const [
          'Sesli Anlatımlı Gezi',
          'Fotoğraf Çekimine Uygun',
          'Okul & Aile Gezisi',
          'Hafta Sonu Rotası',
        ],
      );
    }
    return (
      summary: 'Arkadaşlarla yürüyüş, gün batımı manzarası ve açık hava fotoğrafçılığı için Ankara\'nın en çok tercih edilen noktalarından.',
      tags: const ['Arkadaşlarla Gidilir', 'Manzara & Fotoğraf', 'Açık Hava'],
    );
  }

  if (place.category == PlaceCategory.gastronomy) {
    if (name.contains('aspava')) {
      return (
        summary: 'Arkadaş gruplarıyla gece geç saatte bile gidilebilen, doğum günü ve kutlamalarda bol ikramlı sofralarıyla meşhur Ankara klasiği.',
        tags: const [
          'Arkadaşlarla Gidilir',
          'Doğum Günü Kutlanır',
          'Gece Geç Saate Kadar Açık',
          'Bol İkramlı',
        ],
      );
    }
    if (name.contains('kahve') ||
        name.contains('espresso') ||
        name.contains('roastery') ||
        name.contains('kafe')) {
      return (
        summary: 'Arkadaşlarla sohbet, ders/bilgisayar çalışması ve küçük doğum günü buluşmaları için sıcak ortamıyla öne çıkıyor.',
        tags: const ['Arkadaşlarla Gidilir', 'Doğum Günü Buluşması', 'Ders & Çalışma Dostu'],
      );
    }
    return (
      summary: 'Aile ve arkadaş yemekleri, özel gün kutlamaları ve yöresel lezzet deneyimi için tercih ediliyor.',
      tags: const ['Arkadaşlarla Gidilir', 'Doğum Günü Kutlanır', 'Aile Ortamı'],
    );
  }

  if (name.contains('kuaför') || name.contains('güzellik') || name.contains('gelin')) {
    return (
      summary: 'Nişan saçı, gelin başı, mezuniyet ve özel davet hazırlıkları için kullanıcıların en çok önerdiği salonlardan.',
      tags: const ['Nişan Saçı Burada Yapılır', 'Gelin & Mezuniyet', 'Randevulu Bakım'],
    );
  }

  return (
    summary: 'Günlük saç-sakal bakımı, damat tıraşı ve özel gün öncesi hızlı hazırlanma için yüksek puanlı tercih.',
    tags: const ['Damat & Özel Gün Tıraşı', 'Hızlı & Hijyenik', 'Yüksek Puanlı'],
  );
}

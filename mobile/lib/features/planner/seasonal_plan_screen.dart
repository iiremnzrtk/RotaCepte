import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';

enum _Season { winter, spring, summer, autumn }

enum _TravelMode { localOnly, bus, train, flight }

/// Mevsime göre Ankara önerileri, akıllı rota ve tahmini fiyat planı ekranı.
class SeasonalPlanScreen extends StatefulWidget {
  const SeasonalPlanScreen({super.key});

  @override
  State<SeasonalPlanScreen> createState() => _SeasonalPlanScreenState();
}

class _SeasonalPlanScreenState extends State<SeasonalPlanScreen> {
  _Season _season = _Season.winter;
  int _days = 2;
  int _people = 2;
  int _budgetTier = 2; // 1 = Ekonomik, 2 = Orta, 3 = Konfor
  _TravelMode _travelMode = _TravelMode.train;

  static const _seasonInfo = <_Season, ({
    String label,
    String headline,
    List<String> activities,
    List<String> routeStops,
  })>{
    _Season.winter: (
      label: 'Kış',
      headline: 'Sıcak müze turları, Hamamönü salep molası ve gece Aspava keyfi',
      activities: [
        'Anıtkabir ve Kurtuluş Savaşı Müzesi ziyareti (sabah 09:00)',
        'Anadolu Medeniyetleri Müzesi ve Rahmi M. Koç Müzesi kapalı galeri gezisi',
        'Hamamönü\'nde kumda Türk kahvesi ve sıcak salep molası',
        'Küçükesat Yıldız veya Özçelik Aspava\'da sıcak SSK dürüm akşam yemeği',
      ],
      routeStops: [
        '1. Gün: Kızılay → Anıtkabir → Tunalı Coffee Lab → Esat Aspava',
        '2. Gün: Ulus I. & II. TBMM → Anadolu Medeniyetleri Müzesi → Hamamönü',
      ],
    ),
    _Season.spring: (
      label: 'İlkbahar',
      headline: 'Çiçek açan parklar, kale yürüyüşü ve açık hava kafeleri',
      activities: [
        'Kuğulu Park ve Seğmenler Parkı\'nda bahar yürüyüşü',
        'Ankara Kalesi surlarından panoramik şehir manzarası',
        'Bahçelievler 7. Cadde ve GOP Filistin Caddesi\'nde bahçe kafeler',
        'Keçiören Şelalesi ve Teleferik gezisi',
      ],
      routeStops: [
        '1. Gün: Güvenpark → Kuğulu Park → Tunalı → Seğmenler Parkı',
        '2. Gün: Ankara Kalesi → Kaleiçi Avlu Kafe → Keçiören Şelalesi',
      ],
    ),
    _Season.summer: (
      label: 'Yaz',
      headline: 'Göl kenarı bisiklet, akşam parkları ve dondurma durakları',
      activities: [
        'Eymir Gölü\'nde sabah bisiklet turu ve göl kenarı kahvaltı',
        'Mogan Gölü veya Göksu Parkı\'nda gün batımı yürüyüşü',
        'AOÇ\'de taze keçi sütlü dondurma ve akşam kokoreç molası',
        'Atakule Botanik Parkı\'nda akşam serinliği',
      ],
      routeStops: [
        '1. Gün: Eymir Gölü → Atakule → GOP Brunch & Kafe',
        '2. Gün: AOÇ → Göksu Parkı → Eryaman Aspava',
      ],
    ),
    _Season.autumn: (
      label: 'Sonbahar',
      headline: 'Altın yapraklı parklar, sanat müzeleri ve 3. nesil kahve rotası',
      activities: [
        'CerModern ve Devlet Resim ve Heykel Müzesi sergileri',
        'Altınpark ve Kurtuluş Parkı\'nda sonbahar fotoğraf yürüyüşü',
        'Bestekar Sokak\'ta kitap & kahve ve Tunalı\'da tatlı molası',
        'MTA Tabiat Tarihi Müzesi ve ODTÜ Bilim Müzesi keşfi',
      ],
      routeStops: [
        '1. Gün: CerModern → Etnografya Müzesi → Bestekar Kitap & Kahve',
        '2. Gün: MTA Tabiat Tarihi Müzesi → Bahçelievler 7. Cadde',
      ],
    ),
  };

  int get _intercityRoundTripPerPerson => switch (_travelMode) {
    _TravelMode.localOnly => 0,
    _TravelMode.bus => 1100,
    _TravelMode.train => 1300,
    _TravelMode.flight => 3600,
  };

  int get _dailyFoodPerPerson => switch (_budgetTier) {
    1 => 550,
    2 => 950,
    _ => 1500,
  };

  int get _dailyTransportPerPerson => _budgetTier == 3 ? 250 : 120;

  int get _museumAndActivitiesPerPerson => _budgetTier == 1 ? 150 : 300;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final info = _seasonInfo[_season]!;
    final transportTotal = _intercityRoundTripPerPerson * _people +
        _dailyTransportPerPerson * _days * _people;
    final foodTotal = _dailyFoodPerPerson * _days * _people;
    final activityTotal = _museumAndActivitiesPerPerson * _days * _people;
    final grandTotal = transportTotal + foodTotal + activityTotal;

    return Scaffold(
      appBar: AppBar(title: const Text('Mevsim, Akıllı Rota & Fiyat Planı')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          Text('Bu Mevsim Ankara\'da Ne Yapılır?', style: text.titleLarge),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final s in _Season.values)
                ChoiceChip(
                  label: Text(_seasonInfo[s]!.label),
                  selected: _season == s,
                  onSelected: (_) => setState(() => _season = s),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.petrolTint,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(info.headline, style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                for (final act in info.activities)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text('• $act', style: text.bodyMedium),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text('Akıllı Rota & Fiyat Hesaplayıcı', style: text.titleLarge),
          const SizedBox(height: 12),
          _CounterRow(
            label: 'Gün sayısı',
            value: '$_days gün',
            onMinus: _days > 1 ? () => setState(() => _days--) : null,
            onPlus: _days < 7 ? () => setState(() => _days++) : null,
          ),
          const SizedBox(height: 8),
          _CounterRow(
            label: 'Kişi sayısı',
            value: '$_people kişi',
            onMinus: _people > 1 ? () => setState(() => _people--) : null,
            onPlus: _people < 8 ? () => setState(() => _people++) : null,
          ),
          const SizedBox(height: 12),
          Text('Bütçe Seviyesi', style: text.titleSmall),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Ekonomik (₺)'),
                selected: _budgetTier == 1,
                onSelected: (_) => setState(() => _budgetTier = 1),
              ),
              ChoiceChip(
                label: const Text('Orta (₺₺)'),
                selected: _budgetTier == 2,
                onSelected: (_) => setState(() => _budgetTier = 2),
              ),
              ChoiceChip(
                label: const Text('Konfor (₺₺₺)'),
                selected: _budgetTier == 3,
                onSelected: (_) => setState(() => _budgetTier = 3),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text('Şehirlerarası Geliş Ulaşımı', style: text.titleSmall),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Sadece Şehir İçi'),
                selected: _travelMode == _TravelMode.localOnly,
                onSelected: (_) => setState(() => _travelMode = _TravelMode.localOnly),
              ),
              ChoiceChip(
                label: const Text('Otobüs'),
                selected: _travelMode == _TravelMode.bus,
                onSelected: (_) => setState(() => _travelMode = _TravelMode.bus),
              ),
              ChoiceChip(
                label: const Text('YHT Tren'),
                selected: _travelMode == _TravelMode.train,
                onSelected: (_) => setState(() => _travelMode = _TravelMode.train),
              ),
              ChoiceChip(
                label: const Text('Uçak'),
                selected: _travelMode == _TravelMode.flight,
                onSelected: (_) => setState(() => _travelMode = _TravelMode.flight),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.divider),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tahmini Toplam Bütçe: $grandTotal ₺',
                  style: text.titleLarge?.copyWith(color: AppColors.petrol, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                Text('• Ulaşım (Şehir içi + gidiş-dönüş): $transportTotal ₺'),
                Text('• Yeme-İçme (Aspava, Kafe, Kahvaltı): $foodTotal ₺'),
                Text('• Müzeler & Aktiviteler: $activityTotal ₺'),
                const Divider(height: 20),
                Text('Önerilen Akıllı Rota', style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                for (final stop in info.routeStops)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(stop, style: text.bodyMedium),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CounterRow extends StatelessWidget {
  const _CounterRow({
    required this.label,
    required this.value,
    required this.onMinus,
    required this.onPlus,
  });

  final String label;
  final String value;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(label, style: Theme.of(context).textTheme.titleSmall)),
        IconButton.outlined(onPressed: onMinus, icon: const Icon(Icons.remove)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(value, style: Theme.of(context).textTheme.titleMedium),
        ),
        IconButton.outlined(onPressed: onPlus, icon: const Icon(Icons.add)),
      ],
    );
  }
}

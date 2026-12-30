import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';

/// Harita & Ulaşım ekranından açılan "Nereye Nasıl Gidilir?" ve
/// şehirlerarası uçak/otobüs/tren fiyat rehberi.
Future<void> showTransitGuideSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => const SizedBox(height: 540, child: _TransitGuideSheet()),
  );
}

class _TransitGuideSheet extends StatelessWidget {
  const _TransitGuideSheet();

  static const _cityRoutes = <({String destination, String route, String duration})>[
    (
      destination: 'Anıtkabir (Anıttepe)',
      route: 'A1 Ankaray ile Anadolu/Tandoğan durağında inip 8 dk yürüyüş veya Kızılay\'dan aktarma.',
      duration: '15-20 dk',
    ),
    (
      destination: 'Ankara Kalesi & Anadolu Medeniyetleri Müzesi',
      route: 'M1 Metro ile Ulus durağında inin; 12 dk yürüyüş veya Ulus\'tan 312 numaralı EGO otobüsü.',
      duration: '15-25 dk',
    ),
    (
      destination: 'Tunalı Hilmi, Kuğulu Park & Seğmenler',
      route: 'Kızılay Güvenpark önünden 114, 413 veya 185 numaralı EGO otobüsleri ve dolmuşlar.',
      duration: '10-15 dk',
    ),
    (
      destination: 'Bahçelievler 7. Cadde & Emek',
      route: 'A1 Ankaray ile Bahçelievler veya Emek durağında inin; cadde girişi 4 dk yürüme mesafesinde.',
      duration: '12-18 dk',
    ),
    (
      destination: 'Hamamönü & Ulucanlar Müzesi',
      route: 'A1 Ankaray ile Kurtuluş veya Dikimevi durağından 8-10 dk yürüyüş.',
      duration: '12-18 dk',
    ),
    (
      destination: 'Keçiören Şelalesi & Estergon Kalesi',
      route: 'M4 Keçiören Metrosu ile Şehitler veya Dutluk yönüne binip Keçiören Belediyesi durağında inin.',
      duration: '20-25 dk',
    ),
    (
      destination: 'Esenboğa Havalimanı (ESB)',
      route: 'Ankara Garı, AŞTİ ve Kızılay\'dan 442 numaralı BelkoAir / EGO Havaş otobüsleri (30 dk\'da bir).',
      duration: '40-50 dk',
    ),
    (
      destination: 'AŞTİ Şehirlerarası Otobüs Terminali',
      route: 'A1 Ankaray hattı ile doğrudan AŞTİ durağına inebilirsiniz.',
      duration: '10-20 dk',
    ),
  ];

  static const _intercityRoutes = <({
    String corridor,
    String train,
    String bus,
    String flight,
  })>[
    (
      corridor: 'Ankara ↔ İstanbul',
      train: 'YHT (4s 15dk): 540 – 780 ₺',
      bus: 'Otobüs (6s): 550 – 800 ₺',
      flight: 'Uçak (1s 10dk): 1.450 – 2.800 ₺',
    ),
    (
      corridor: 'Ankara ↔ Eskişehir',
      train: 'YHT (1s 25dk): 280 – 410 ₺',
      bus: 'Otobüs (3s): 300 – 450 ₺',
      flight: 'Doğrudan uçuş yok',
    ),
    (
      corridor: 'Ankara ↔ Konya',
      train: 'YHT (1s 50dk): 310 – 460 ₺',
      bus: 'Otobüs (3s 30dk): 320 – 480 ₺',
      flight: 'Doğrudan uçuş yok',
    ),
    (
      corridor: 'Ankara ↔ İzmir',
      train: 'İzmir Mavi Treni (13s): 450 – 650 ₺',
      bus: 'Otobüs (8s): 700 – 950 ₺',
      flight: 'Uçak (1s 15dk): 1.500 – 2.900 ₺',
    ),
    (
      corridor: 'Ankara ↔ Antalya',
      train: 'Doğrudan YHT yok',
      bus: 'Otobüs (7s 30dk): 650 – 900 ₺',
      flight: 'Uçak (1s 10dk): 1.400 – 2.600 ₺',
    ),
    (
      corridor: 'Ankara ↔ Bartın',
      train: 'Doğrudan tren yok',
      bus: 'Otobüs (4s 30dk): 420 – 600 ₺',
      flight: 'Doğrudan uçuş yok',
    ),
    (
      corridor: 'Ankara ↔ Kapadokya (Nevşehir)',
      train: 'Doğrudan tren yok',
      bus: 'Otobüs (3s 45dk): 380 – 550 ₺',
      flight: 'Doğrudan uçuş yok',
    ),
    (
      corridor: 'Ankara ↔ Trabzon',
      train: 'Doğrudan tren yok',
      bus: 'Otobüs (10s 30dk): 850 – 1.150 ₺',
      flight: 'Uçak (1s 20dk): 1.650 – 3.100 ₺',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 12, 6),
            child: Row(
              children: [
                const Icon(Icons.directions_transit, color: AppColors.petrol),
                const SizedBox(width: 8),
                Expanded(child: Text('Nereye Nasıl Gidilir?', style: text.titleLarge)),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          const TabBar(
            tabs: [
              Tab(text: 'Ankara Şehir İçi'),
              Tab(text: 'Uçak · Otobüs · Tren'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: _cityRoutes.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, index) {
                    final item = _cityRoutes[index];
                    return Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.divider),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  item.destination,
                                  style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                                ),
                              ),
                              Text(
                                item.duration,
                                style: text.labelMedium?.copyWith(color: AppColors.petrol),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(item.route, style: text.bodySmall),
                        ],
                      ),
                    );
                  },
                ),
                ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: _intercityRoutes.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, index) {
                    final item = _intercityRoutes[index];
                    return Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.divider),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.corridor,
                            style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 6),
                          _ModeLine(icon: Icons.train_outlined, text: item.train),
                          _ModeLine(icon: Icons.directions_bus_outlined, text: item.bus),
                          _ModeLine(icon: Icons.flight_outlined, text: item.flight),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeLine extends StatelessWidget {
  const _ModeLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.petrol),
          const SizedBox(width: 6),
          Expanded(child: Text(text, style: Theme.of(context).textTheme.bodySmall)),
        ],
      ),
    );
  }
}

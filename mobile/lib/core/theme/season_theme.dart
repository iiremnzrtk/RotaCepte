import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

enum AppSeason { winter, spring, summer, autumn }

class SeasonPalette {
  const SeasonPalette({
    required this.season,
    required this.label,
    required this.tagline,
    required this.icon,
    required this.gradientStart,
    required this.gradientEnd,
    required this.tint,
    required this.accent,
  });

  final AppSeason season;
  final String label;
  final String tagline;
  final IconData icon;
  final Color gradientStart;
  final Color gradientEnd;
  final Color tint;
  final Color accent;
}

const seasonPalettes = <AppSeason, SeasonPalette>{
  AppSeason.winter: SeasonPalette(
    season: AppSeason.winter,
    label: 'Kış',
    tagline: 'Sıcak müzeler, tarih durakları ve akşam lezzetleri',
    icon: Icons.ac_unit,
    gradientStart: Color(0xFF0E4D5C),
    gradientEnd: Color(0xFF1F6E84),
    tint: Color(0xFFEAF4F7),
    accent: Color(0xFF0E4D5C),
  ),
  AppSeason.spring: SeasonPalette(
    season: AppSeason.spring,
    label: 'İlkbahar',
    tagline: 'Çiçek açan parklar, kale yürüyüşleri ve bahçe kafeler',
    icon: Icons.local_florist_outlined,
    gradientStart: Color(0xFF1B6650),
    gradientEnd: Color(0xFF368D71),
    tint: Color(0xFFECF7F2),
    accent: Color(0xFF1B6650),
  ),
  AppSeason.summer: SeasonPalette(
    season: AppSeason.summer,
    label: 'Yaz',
    tagline: 'Deniz kıyısı, sahil rotaları ve gün batımı manzaraları',
    icon: Icons.wb_sunny_outlined,
    gradientStart: Color(0xFF0A6C86),
    gradientEnd: Color(0xFF1D96B2),
    tint: Color(0xFFE8F7FA),
    accent: Color(0xFFD9821E),
  ),
  AppSeason.autumn: SeasonPalette(
    season: AppSeason.autumn,
    label: 'Sonbahar',
    tagline: 'Altın yapraklı parklar, sanat galerileri ve 3. nesil kahve',
    icon: Icons.park_outlined,
    gradientStart: Color(0xFF8C3B24),
    gradientEnd: Color(0xFFC25C38),
    tint: Color(0xFFFAF1EA),
    accent: Color(0xFF8C3B24),
  ),
};

final seasonProvider = NotifierProvider<SeasonController, AppSeason>(SeasonController.new);

class SeasonController extends Notifier<AppSeason> {
  @override
  AppSeason build() {
    final month = DateTime.now().month;
    if (month >= 3 && month <= 5) return AppSeason.spring;
    if (month >= 6 && month <= 8) return AppSeason.summer;
    if (month >= 9 && month <= 11) return AppSeason.autumn;
    return AppSeason.winter;
  }

  void select(AppSeason season) => state = season;
}

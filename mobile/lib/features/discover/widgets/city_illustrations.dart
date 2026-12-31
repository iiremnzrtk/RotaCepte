import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/season_theme.dart';
import '../data/place.dart';
import '../discover_providers.dart';

/// Seçili şehre veya tüm Türkiye kıyı-başkent panoramasına uygun
/// el çizimi (ink-sketch) illüstrasyon çizer.
class CitySketchIllustration extends StatelessWidget {
  const CitySketchIllustration({
    required this.city,
    required this.strokeColor,
    this.height = 110,
    super.key,
  });

  final String? city;
  final Color strokeColor;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _CitySketchPainter(city: city, color: strokeColor),
      ),
    );
  }
}

class _CitySketchPainter extends CustomPainter {
  const _CitySketchPainter({required this.city, required this.color});

  final String? city;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final ink = Paint()
      ..color = color.withValues(alpha: 0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final soft = Paint()
      ..color = color.withValues(alpha: 0.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final w = size.width;
    final h = size.height;

    // Güneş / Ay dairesi ve ince ışınlar
    canvas.drawCircle(Offset(w * 0.85, h * 0.24), h * 0.11, ink);
    canvas.drawCircle(Offset(w * 0.85, h * 0.24), h * 0.16, soft);

    if (city == 'Ankara') {
      // Anıtkabir sütunları ve Ankara Kalesi silüeti
      final base = h * 0.82;
      canvas.drawLine(Offset(w * 0.06, base), Offset(w * 0.94, base), ink);
      // Anıtkabir platformu ve sütunları
      canvas.drawRect(Rect.fromLTWH(w * 0.16, h * 0.42, w * 0.34, h * 0.08), ink);
      canvas.drawRect(Rect.fromLTWH(w * 0.13, h * 0.72, w * 0.40, h * 0.10), ink);
      for (var i = 0; i < 6; i++) {
        final x = w * (0.19 + i * 0.055);
        canvas.drawLine(Offset(x, h * 0.50), Offset(x, h * 0.72), ink);
      }
      // Ankara Kalesi burçları
      final castle = Path()
        ..moveTo(w * 0.60, base)
        ..lineTo(w * 0.60, h * 0.52)
        ..lineTo(w * 0.65, h * 0.52)
        ..lineTo(w * 0.65, h * 0.58)
        ..lineTo(w * 0.70, h * 0.58)
        ..lineTo(w * 0.70, h * 0.50)
        ..lineTo(w * 0.77, h * 0.50)
        ..lineTo(w * 0.77, h * 0.58)
        ..lineTo(w * 0.82, h * 0.58)
        ..lineTo(w * 0.82, base);
      canvas.drawPath(castle, ink);
    } else if (city == 'Bartın') {
      // Amasra Kemere Köprüsü + kayalıklar + yelkenli + deniz dalgaları
      _drawWaves(canvas, size, ink, soft, h * 0.78);
      final bridge = Path()
        ..moveTo(w * 0.14, h * 0.78)
        ..lineTo(w * 0.14, h * 0.54)
        ..lineTo(w * 0.52, h * 0.54)
        ..lineTo(w * 0.52, h * 0.78);
      canvas.drawPath(bridge, ink);
      canvas.drawArc(
        Rect.fromLTWH(w * 0.21, h * 0.60, w * 0.24, h * 0.34),
        3.14,
        3.14,
        false,
        ink,
      );
      _drawSailboat(canvas, Offset(w * 0.70, h * 0.74), h * 0.24, ink);
    } else if (city == 'Eskişehir') {
      // Masal Şatosu kuleleri ve Porsuk
      _drawWaves(canvas, size, ink, soft, h * 0.80);
      for (final (x, top) in [(0.24, 0.48), (0.34, 0.34), (0.44, 0.48)]) {
        canvas.drawRect(Rect.fromLTRB(w * x, h * top, w * (x + 0.07), h * 0.78), ink);
        final roof = Path()
          ..moveTo(w * (x - 0.01), h * top)
          ..lineTo(w * (x + 0.035), h * (top - 0.20))
          ..lineTo(w * (x + 0.08), h * top)
          ..close();
        canvas.drawPath(roof, ink);
      }
      _drawSailboat(canvas, Offset(w * 0.68, h * 0.76), h * 0.20, ink);
    } else if (city == 'İzmir') {
      // İzmir Saat Kulesi + palmiye + Ege dalgaları + martı
      _drawWaves(canvas, size, ink, soft, h * 0.80);
      // Saat Kulesi
      canvas.drawRect(Rect.fromLTWH(w * 0.24, h * 0.42, w * 0.10, h * 0.38), ink);
      canvas.drawRect(Rect.fromLTWH(w * 0.22, h * 0.34, w * 0.14, h * 0.08), ink);
      canvas.drawCircle(Offset(w * 0.29, h * 0.38), 3.5, ink);
      final roof = Path()
        ..moveTo(w * 0.23, h * 0.34)
        ..lineTo(w * 0.29, h * 0.20)
        ..lineTo(w * 0.35, h * 0.34)
        ..close();
      canvas.drawPath(roof, ink);
      _drawSailboat(canvas, Offset(w * 0.58, h * 0.76), h * 0.22, ink);
      // Martı
      final gull = Path()
        ..moveTo(w * 0.56, h * 0.30)
        ..quadraticBezierTo(w * 0.60, h * 0.24, w * 0.63, h * 0.30)
        ..quadraticBezierTo(w * 0.66, h * 0.24, w * 0.70, h * 0.30);
      canvas.drawPath(gull, ink);
    } else if (city == 'Kocaeli') {
      // Körfez Köprüsü + yeşil tepeler + dalgalar
      _drawWaves(canvas, size, ink, soft, h * 0.79);
      canvas.drawLine(Offset(w * 0.10, h * 0.68), Offset(w * 0.90, h * 0.68), ink);
      for (final x in [w * 0.30, w * 0.64]) {
        canvas.drawLine(Offset(x, h * 0.32), Offset(x, h * 0.78), ink);
      }
      final cable = Path()
        ..moveTo(w * 0.12, h * 0.68)
        ..quadraticBezierTo(w * 0.21, h * 0.44, w * 0.30, h * 0.32)
        ..quadraticBezierTo(w * 0.47, h * 0.64, w * 0.64, h * 0.32)
        ..quadraticBezierTo(w * 0.77, h * 0.44, w * 0.88, h * 0.68);
      canvas.drawPath(cable, ink);
    } else {
      // Tüm şehirler: Dağlar, tarihi kubbe/kule, deniz dalgaları ve yelkenli
      final hills = Path()
        ..moveTo(w * 0.04, h * 0.74)
        ..quadraticBezierTo(w * 0.18, h * 0.46, w * 0.34, h * 0.70)
        ..quadraticBezierTo(w * 0.50, h * 0.42, w * 0.68, h * 0.72);
      canvas.drawPath(hills, soft);
      // Kubbe ve kule silüeti
      canvas.drawArc(
        Rect.fromLTWH(w * 0.22, h * 0.44, w * 0.18, h * 0.24),
        3.14,
        3.14,
        false,
        ink,
      );
      canvas.drawLine(Offset(w * 0.46, h * 0.34), Offset(w * 0.46, h * 0.72), ink);
      canvas.drawLine(Offset(w * 0.52, h * 0.34), Offset(w * 0.52, h * 0.72), ink);
      canvas.drawLine(Offset(w * 0.46, h * 0.34), Offset(w * 0.52, h * 0.34), ink);
      _drawWaves(canvas, size, ink, soft, h * 0.78);
      _drawSailboat(canvas, Offset(w * 0.72, h * 0.74), h * 0.24, ink);
    }
  }

  void _drawWaves(Canvas canvas, Size size, Paint ink, Paint soft, double y) {
    for (var row = 0; row < 2; row++) {
      final path = Path();
      final baseY = y + row * 8;
      path.moveTo(size.width * 0.05, baseY);
      for (var i = 0; i < 6; i++) {
        final x1 = size.width * (0.05 + i * 0.15 + 0.075);
        final x2 = size.width * (0.05 + (i + 1) * 0.15);
        path.quadraticBezierTo(x1, baseY - 5, x2, baseY);
      }
      canvas.drawPath(path, row == 0 ? ink : soft);
    }
  }

  void _drawSailboat(Canvas canvas, Offset base, double height, Paint ink) {
    final hull = Path()
      ..moveTo(base.dx - height * 0.7, base.dy)
      ..lineTo(base.dx + height * 0.7, base.dy)
      ..lineTo(base.dx + height * 0.45, base.dy + height * 0.28)
      ..lineTo(base.dx - height * 0.45, base.dy + height * 0.28)
      ..close();
    canvas.drawPath(hull, ink);
    final sail = Path()
      ..moveTo(base.dx, base.dy)
      ..lineTo(base.dx, base.dy - height)
      ..lineTo(base.dx + height * 0.65, base.dy - height * 0.12)
      ..close();
    canvas.drawPath(sail, ink);
  }

  @override
  bool shouldRepaint(covariant _CitySketchPainter old) =>
      old.city != city || old.color != color;
}

typedef _CityCardData = ({
  String name,
  String subtitle,
  String imageAsset,
});

const _cityCards = <_CityCardData>[
  (name: 'Ankara', subtitle: 'Başkent · Müzeler & Tarih', imageAsset: 'assets/images/anitkabir.jpg'),
  (name: 'Bartın', subtitle: 'Karadeniz · Amasra & Sahil', imageAsset: 'assets/images/amasra_sahil.jpg'),
  (name: 'Eskişehir', subtitle: 'Porsuk · Odunpazarı & Masal Şatosu', imageAsset: 'assets/images/eskisehir_masal_satosu.jpg'),
  (name: 'İzmir', subtitle: 'Ege · Deniz & Saat Kulesi', imageAsset: 'assets/images/izmir_deniz.jpg'),
  (name: 'Kocaeli', subtitle: 'Marmara · Körfez & Doğa', imageAsset: 'assets/images/kocaeli_korfez.jpg'),
];

/// Şehirlerin deniz & simge fotoğraflı, el çizimi temalı vitrin şeridi.
class CityShowcaseStrip extends StatelessWidget {
  const CityShowcaseStrip({
    required this.places,
    required this.selectedCity,
    required this.palette,
    required this.onSelectCity,
    super.key,
  });

  final List<Place> places;
  final String? selectedCity;
  final SeasonPalette palette;
  final ValueChanged<String?> onSelectCity;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 82,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
        itemCount: _cityCards.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final card = _cityCards[index];
          final count = places.where((p) => cityOfPlace(p) == card.name).length;
          final isSelected = selectedCity == card.name;
          return SizedBox(
            width: 168,
            child: Material(
              clipBehavior: Clip.antiAlias,
              elevation: isSelected ? 3 : 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(
                  color: isSelected ? palette.accent : AppColors.divider,
                  width: isSelected ? 2 : 1,
                ),
              ),
              child: InkWell(
                onTap: () => onSelectCity(isSelected ? null : card.name),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      card.imageAsset,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => ColoredBox(color: palette.tint),
                    ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.12),
                            Colors.black.withValues(alpha: 0.72),
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  card.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.22),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  '$count',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            card.subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white, fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

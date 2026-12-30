import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../data/place.dart';

typedef CategoryStyle = ({IconData icon, Color color, Color tint});

extension PlaceCategoryUi on PlaceCategory {
  CategoryStyle get style => switch (this) {
    PlaceCategory.gastronomy => (
      icon: Icons.restaurant,
      color: AppColors.terracotta,
      tint: AppColors.terracottaTint,
    ),
    PlaceCategory.sights => (
      icon: Icons.account_balance,
      color: AppColors.petrol,
      tint: AppColors.petrolTint,
    ),
    PlaceCategory.care => (
      icon: Icons.content_cut,
      color: AppColors.plum,
      tint: AppColors.plumTint,
    ),
  };

  String label(AppLocalizations l10n) => switch (this) {
    PlaceCategory.gastronomy => l10n.categoryGastronomy,
    PlaceCategory.sights => l10n.categorySights,
    PlaceCategory.care => l10n.categoryCare,
  };
}

extension OpeningHoursUi on OpeningHours {
  String text(AppLocalizations l10n) => allDay ? l10n.openAllDay : label;
}

extension PlaceUi on Place {
  String subtitle(AppLocalizations l10n) =>
      district.isEmpty ? category.label(l10n) : '${category.label(l10n)}, $district';
}

String formatDecimal(double value, String languageCode) {
  final text = value.toStringAsFixed(1);
  return languageCode == 'tr' ? text.replaceAll('.', ',') : text;
}

/// Tam sayıysa kuruşsuz: 120, 120,50.
String formatPrice(num value, String languageCode) {
  final text = value.toStringAsFixed(value == value.roundToDouble() ? 0 : 2);
  return languageCode == 'tr' ? text.replaceAll('.', ',') : text;
}

/// Pazartesiden pazara.
List<String> weekdayNames(String languageCode) => _weekdays[languageCode] ?? _weekdays['en']!;

const _weekdays = {
  'tr': ['Pazartesi', 'Salı', 'Çarşamba', 'Perşembe', 'Cuma', 'Cumartesi', 'Pazar'],
  'en': ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'],
};

String formatDistance(int meters, String languageCode) =>
    meters < 1000 ? '$meters m' : '${formatDecimal(meters / 1000, languageCode)} km';

/// Puan, fiyat ve uzaklık satırı. Simgeler ekran okuyucuya sözle aktarılır.
class PlaceFacts extends StatelessWidget {
  const PlaceFacts(this.place, {super.key});

  final Place place;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final style = Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.muted);
    final rating = formatDecimal(place.rating, language);
    return Wrap(
      spacing: 12,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        // Yorumu olmayan yer 0 puanlı görünmesin.
        if (place.reviewCount == 0)
          Text(l10n.notRated, style: style)
        else
          Semantics(
            label: l10n.ratingLabel(rating, place.reviewCount),
            excludeSemantics: true,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.star, size: 16, color: AppColors.star),
                const SizedBox(width: 4),
                Text(
                  rating,
                  style: style?.copyWith(color: AppColors.ink, fontWeight: FontWeight.w600),
                ),
                Flexible(child: Text(' (${place.reviewCount})', style: style)),
              ],
            ),
          ),
        if (place.priceLevel == 0)
          Text(l10n.free, style: style)
        else
          Text(
            '₺' * place.priceLevel,
            semanticsLabel: l10n.priceLevelLabel(place.priceLevel),
            style: style,
          ),
        if (place.distanceMeters case final meters?)
          Text(formatDistance(meters, language), style: style),
      ],
    );
  }
}

class OpenStatus extends StatelessWidget {
  const OpenStatus(this.place, {super.key});

  final Place place;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final now = DateTime.now();
    final todayHours = place.hours[now.weekday];
    final (statusText, color) = switch (place) {
      Place(hoursKnown: false) => (l10n.hoursUnknown, AppColors.muted),
      _ when place.isOpenAt(now) => (l10n.openNow, AppColors.success),
      _ => (l10n.closedNow, AppColors.error),
    };
    final label = switch (todayHours) {
      final hours? when place.hoursKnown =>
        hours.allDay && place.isOpenAt(now) ? l10n.openAllDay : '$statusText · ${hours.label}',
      _ => statusText,
    };
    return Text(
      label,
      style: Theme.of(context).textTheme.bodySmall
          ?.copyWith(color: color, fontWeight: FontWeight.w600),
    );
  }
}

/// Mekân fotoğrafını (yerel asset veya ağ görseli) düzenli şekilde gösterir;
/// fotoğraf yoksa veya yüklenemezse kategori simgesine düşer.
class PlacePhoto extends StatelessWidget {
  const PlacePhoto({
    required this.place,
    required this.width,
    required this.height,
    required this.borderRadius,
    required this.iconSize,
    super.key,
  });

  final Place place;
  final double? width;
  final double height;
  final double borderRadius;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final style = place.category.style;
    final fallback = Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: style.tint,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      child: Icon(style.icon, size: iconSize, color: style.color),
    );
    final path = place.imageUrl ?? place.coverUrl?.removeFragment().toString();
    if (path == null || path.isEmpty) return fallback;

    final image = path.startsWith('assets/')
        ? Image.asset(
            path,
            width: width,
            height: height,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => fallback,
          )
        : Image.network(
            path,
            width: width,
            height: height,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => fallback,
          );

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: ColoredBox(color: style.tint, child: image),
    );
  }
}

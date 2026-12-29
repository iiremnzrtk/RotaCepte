import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../data/place.dart';
import '../discover_providers.dart';
import '../widgets/audio_guide_control.dart';
import '../widgets/place_labels.dart';

class PlaceDetailScreen extends ConsumerWidget {
  const PlaceDetailScreen({required this.placeId, super.key});

  final String placeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final places = ref.watch(placesProvider);
    final place = places.value?.where((place) => place.id == placeId).firstOrNull;
    return Scaffold(
      appBar: AppBar(),
      body: place != null
          ? _Details(place)
          : Center(
              child: places.isLoading
                  ? const CircularProgressIndicator()
                  : Text(places.hasError ? l10n.loadError : l10n.placeNotFound),
            ),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details(this.place);

  final Place place;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final language = Localizations.localeOf(context).languageCode;
    final style = place.category.style;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
      children: [
        Container(
          height: 160,
          decoration: BoxDecoration(color: style.tint, borderRadius: BorderRadius.circular(16)),
          child: Icon(style.icon, size: 56, color: style.color),
        ),
        const SizedBox(height: 20),
        Semantics(header: true, child: Text(place.name.of(language), style: text.headlineSmall)),
        const SizedBox(height: 4),
        Text(
          '${place.category.label(l10n)}, ${place.district}',
          style: text.bodyMedium?.copyWith(color: AppColors.muted),
        ),
        const SizedBox(height: 10),
        PlaceFacts(place),
        const SizedBox(height: 16),
        Text(place.description.of(language), style: text.bodyLarge),
        if (place.audioGuide case final duration?) ...[
          const SizedBox(height: 20),
          AudioGuideControl(duration: duration),
        ],
        _SectionTitle(l10n.openingHours),
        OpenStatus(place),
        const SizedBox(height: 8),
        _HoursTable(place),
        if (place.specials.isNotEmpty) ...[
          _SectionTitle(l10n.specials),
          for (final special in place.specials)
            _LabelledRow(label: special.name.of(language), value: '${special.priceTry} ₺'),
        ],
        _SectionTitle(l10n.gettingThere),
        if (place.transit.isEmpty) Text(l10n.noTransit),
        for (final stop in place.transit) _TransitRow(stop),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 28, bottom: 8),
      child: Semantics(
        header: true,
        child: Text(title, style: Theme.of(context).textTheme.titleLarge),
      ),
    );
  }
}

class _HoursTable extends StatelessWidget {
  const _HoursTable(this.place);

  final Place place;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final names = _weekdays[Localizations.localeOf(context).languageCode] ?? _weekdays['en']!;
    final today = DateTime.now().weekday;
    return Column(
      children: [
        for (var day = 1; day <= 7; day++)
          _LabelledRow(
            label: names[day - 1],
            value: place.hours[day]?.label ?? l10n.closed,
            emphasized: day == today,
          ),
      ],
    );
  }

  static const _weekdays = {
    'tr': ['Pazartesi', 'Salı', 'Çarşamba', 'Perşembe', 'Cuma', 'Cumartesi', 'Pazar'],
    'en': ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'],
  };
}

class _LabelledRow extends StatelessWidget {
  const _LabelledRow({required this.label, required this.value, this.emphasized = false});

  final String label;
  final String value;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium
        ?.copyWith(fontWeight: emphasized ? FontWeight.w700 : null);
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            Expanded(child: Text(label, style: style)),
            const SizedBox(width: 12),
            Text(value, style: style),
          ],
        ),
      ),
    );
  }
}

class _TransitRow extends StatelessWidget {
  const _TransitRow(this.stop);

  final TransitStop stop;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (icon, type) = switch (stop.type) {
      TransitType.bus => (Icons.directions_bus, l10n.bus),
      TransitType.metro => (Icons.subway, l10n.metro),
      TransitType.train => (Icons.train, l10n.train),
    };
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: AppColors.petrol),
      title: Text('$type ${stop.line}'),
      subtitle: Text('${stop.stop}, ${l10n.walkMinutes(stop.walkMinutes)}'),
    );
  }
}

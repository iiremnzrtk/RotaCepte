import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/server_wait.dart';
import '../../map/map_providers.dart';
import '../../reviews/reviews_controller.dart';
import '../../reviews/widgets/reviews_section.dart';
import '../data/place.dart';
import '../data/place_insights.dart';
import '../discover_providers.dart';
import '../widgets/audio_guide_control.dart';
import '../widgets/place_labels.dart';
import '../widgets/transit_stop_tile.dart';

class PlaceDetailScreen extends ConsumerWidget {
  const PlaceDetailScreen({required this.placeId, super.key});

  final String placeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final detail = ref.watch(placeDetailProvider(placeId));
    final place = detail.value;
    return Scaffold(
      appBar: AppBar(),
      body: place != null
          ? ReviewAutoRefresh(
              placeId: placeId,
              child: RefreshIndicator(
                onRefresh: () {
                  ref.invalidate(placeDetailProvider(placeId));
                  return pullToRefreshReviews(context, ref, placeId);
                },
                child: _Details(place),
              ),
            )
          : Center(
              child: detail.hasError
                  ? Text(l10n.loadError)
                  : detail.isLoading
                  ? const ServerLoading()
                  : Text(l10n.placeNotFound),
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
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
      children: [
        PlacePhoto(
          place: place,
          width: double.infinity,
          height: 200,
          borderRadius: 16,
          iconSize: 56,
        ),
        if (place.coverCredit.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            l10n.photoCredit(place.coverCredit),
            style: text.bodySmall?.copyWith(color: AppColors.muted),
          ),
        ],
        const SizedBox(height: 20),
        Semantics(header: true, child: Text(place.name.of(language), style: text.headlineSmall)),
        const SizedBox(height: 4),
        Text(place.subtitle(l10n), style: text.bodyMedium?.copyWith(color: AppColors.muted)),
        const SizedBox(height: 10),
        PlaceFacts(place),
        const SizedBox(height: 16),
        Text(place.description.of(language), style: text.bodyLarge),
        AudioGuideSection(place: place, topSpacing: 20),
        _SectionTitle(l10n.openingHours),
        OpenStatus(place),
        if (place.hoursKnown) ...[const SizedBox(height: 8), _HoursTable(place)],
        if (place.specials.isNotEmpty) ...[
          _SectionTitle(l10n.specials),
          for (final special in place.specials)
            _LabelledRow(
              label: special.name.of(language),
              detail: special.description,
              value: switch (special.priceTry) {
                final price? => '${formatPrice(price, language)} ₺',
                null => '',
              },
            ),
        ],
        _SectionTitle(l10n.gettingThere),
        if (place.transit.isEmpty) Text(l10n.noTransit),
        for (final stop in place.transit) TransitStopTile(stop),
        const SizedBox(height: 8),
        _ShowOnMapButton(place.id),
        _SectionTitle(l10n.reviews),
        ReviewsSection(placeId: place.id),
        if (hasInsights(place)) ...[
          _InsightsCard(place: place, language: language),
          _GalleryStrip(place),
        ],
      ],
    );
  }
}

class _GalleryStrip extends StatelessWidget {
  const _GalleryStrip(this.place);

  final Place place;

  @override
  Widget build(BuildContext context) {
    final photos = galleryPhotosFor(place);
    if (photos.length <= 1) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Row(
        children: [
          for (var i = 0; i < photos.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.asset(
                  photos[i],
                  height: 76,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _InsightsCard extends StatelessWidget {
  const _InsightsCard({required this.place, required this.language});

  final Place place;
  final String language;

  @override
  Widget build(BuildContext context) {
    final info = insightsFor(place, language);
    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            info.summary,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.ink),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final tag in info.tags)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.petrolTint,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    tag,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.petrol,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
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
    final names = weekdayNames(Localizations.localeOf(context).languageCode);
    final today = DateTime.now().weekday;
    return Column(
      children: [
        for (var day = 1; day <= 7; day++)
          _LabelledRow(
            label: names[day - 1],
            value: place.hours[day]?.text(l10n) ?? l10n.closed,
            emphasized: day == today,
          ),
      ],
    );
  }
}

class _LabelledRow extends StatelessWidget {
  const _LabelledRow({
    required this.label,
    required this.value,
    this.detail = '',
    this.emphasized = false,
  });

  final String label;

  /// Etiketin altındaki açıklama.
  final String detail;
  final String value;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium
        ?.copyWith(fontWeight: emphasized ? FontWeight.w700 : null);
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        // Büyük yazıda değer alt satıra geçer.
        child: SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 12,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: style),
                  if (detail.isNotEmpty)
                    Text(
                      detail,
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: AppColors.muted),
                    ),
                ],
              ),
              Text(value, style: style),
            ],
          ),
        ),
      ),
    );
  }
}

class _ShowOnMapButton extends ConsumerWidget {
  const _ShowOnMapButton(this.placeId);

  final String placeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: OutlinedButton.icon(
        onPressed: () {
          ref.read(mapViewProvider.notifier).showPlace(placeId);
          context.go(Routes.map);
        },
        icon: const Icon(Icons.map_outlined),
        label: Text(AppLocalizations.of(context).showOnMap),
      ),
    );
  }
}

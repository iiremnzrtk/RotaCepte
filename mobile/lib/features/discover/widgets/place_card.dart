import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../data/place.dart';
import 'place_labels.dart';

class PlaceCard extends StatelessWidget {
  const PlaceCard({required this.place, required this.onTap, super.key});

  final Place place;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final style = place.category.style;
    final language = Localizations.localeOf(context).languageCode;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: Material(
          color: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: AppColors.divider),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 72,
                    height: 88,
                    decoration: BoxDecoration(
                      color: style.tint,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(style.icon, size: 30, color: style.color),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(place.name.of(language), style: text.titleMedium),
                        const SizedBox(height: 2),
                        Text(
                          '${place.category.label(l10n)}, ${place.district}',
                          style: text.bodySmall?.copyWith(color: AppColors.muted),
                        ),
                        const SizedBox(height: 8),
                        PlaceFacts(place),
                        const SizedBox(height: 4),
                        OpenStatus(place),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

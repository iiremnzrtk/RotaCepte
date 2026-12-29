import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';

class StarRating extends StatelessWidget {
  const StarRating(this.rating, {super.key});

  final int rating;

  @override
  Widget build(BuildContext context) => Semantics(
    label: AppLocalizations.of(context).starsLabel(rating),
    excludeSemantics: true,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var star = 1; star <= 5; star++)
          Icon(star <= rating ? Icons.star : Icons.star_border, size: 18, color: AppColors.star),
      ],
    ),
  );
}

/// 0, henüz puan seçilmediğini gösterir.
class StarInput extends StatelessWidget {
  const StarInput({required this.rating, required this.onChanged, super.key});

  final int rating;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Wrap(
      children: [
        for (var star = 1; star <= 5; star++)
          Semantics(
            selected: star == rating,
            child: IconButton(
              tooltip: l10n.starsLabel(star),
              iconSize: 32,
              color: AppColors.star,
              onPressed: () => onChanged(star),
              icon: Icon(star <= rating ? Icons.star : Icons.star_border),
            ),
          ),
      ],
    );
  }
}

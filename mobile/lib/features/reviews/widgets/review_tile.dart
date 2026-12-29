import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../data/review.dart';
import 'star_rating.dart';

class ReviewTile extends StatelessWidget {
  const ReviewTile(this.review, {this.own = false, this.actions = const [], super.key});

  final Review review;
  final bool own;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final date = MaterialLocalizations.of(context).formatCompactDate(review.date.toLocal());
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              StarRating(review.rating),
              // API yorum sahibinin adını vermez.
              Text(own ? l10n.yourReview : l10n.visitor, style: text.titleMedium),
              Text(date, style: text.bodySmall?.copyWith(color: AppColors.muted)),
            ],
          ),
          if (review.text.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(review.text, style: text.bodyLarge),
          ],
          if (review.photo case final photo?) ...[const SizedBox(height: 10), ReviewImage(photo)],
          if (review.reply.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.petrolTint,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.businessReply, style: text.titleMedium),
                  const SizedBox(height: 2),
                  Text(review.reply, style: text.bodyMedium),
                ],
              ),
            ),
          ],
          if (actions.isNotEmpty) Wrap(spacing: 4, children: actions),
        ],
      ),
    );
  }
}

/// Yorum fotoğrafı; yüklenemezse yerini açıklama alır.
class ReviewImage extends StatelessWidget {
  ReviewImage(Uri url, {super.key})
    : _image = switch (url.data) {
        // Sahte veride fotoğraf sunucu yerine adresin içindedir.
        final data? => MemoryImage(data.contentAsBytes()),
        null => NetworkImage('$url'),
      };

  ReviewImage.memory(Uint8List bytes, {super.key}) : _image = MemoryImage(bytes);

  final ImageProvider _image;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image(
        image: _image,
        height: 200,
        width: double.infinity,
        fit: BoxFit.cover,
        semanticLabel: l10n.reviewPhoto,
        errorBuilder: (_, _, _) => Text(l10n.photoLoadError),
      ),
    );
  }
}

import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_error_text.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/form_sheet.dart';
import '../data/review.dart';
import '../data/review_photo.dart';
import '../data/review_repository.dart';
import '../reviews_controller.dart';
import 'review_tile.dart';
import 'star_rating.dart';

/// Yeni yorum veya [review] verilirse düzenleme formu.
class ReviewForm extends ConsumerStatefulWidget {
  const ReviewForm({required this.placeId, this.review, super.key});

  final String placeId;
  final Review? review;

  @override
  ConsumerState<ReviewForm> createState() => _ReviewFormState();
}

class _ReviewFormState extends ConsumerState<ReviewForm> with FormSubmit {
  /// Sunucudaki kayıt. Yorum kaydedilip fotoğraf yüklenemezse yeniden deneme
  /// ikinci bir yorum açmaz, bunu günceller.
  late Review? _saved = widget.review;
  late int _rating = widget.review?.rating ?? 0;
  late final _text = TextEditingController(text: widget.review?.text);
  ReviewPhoto? _photo;
  String? _photoError;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final l10n = AppLocalizations.of(context);
    String? error;
    Uint8List? bytes;
    ReviewPhoto? photo;
    try {
      bytes = await ref.read(photoPickerProvider).pick();
      if (bytes == null) return;
      photo = ReviewPhoto(bytes);
    } on PhotoException catch (exception) {
      error = switch (exception.problem) {
        PhotoProblem.unsupported => l10n.photoUnsupported,
        PhotoProblem.tooLarge => l10n.photoTooLarge,
      };
    } catch (exception) {
      debugPrint('Fotoğraf seçilemedi: $exception');
      error = l10n.photoPickFailed;
    }
    if (!mounted) return;
    setState(() {
      _photo = photo ?? _photo;
      _photoError = error;
    });
  }

  Future<void> _submit() async {
    final repository = ref.read(reviewRepositoryProvider);
    final reviews = ref.read(reviewsProvider(widget.placeId).notifier);
    final text = _text.text.trim();
    var textSaved = false;
    final done = await submit(
      () async {
        _saved = switch (_saved) {
          null => await repository.create(widget.placeId, rating: _rating, text: text),
          final saved => await repository.update(saved.id, rating: _rating, text: text),
        };
        textSaved = true;
        if (_photo case final photo?) await repository.addPhoto(_saved!.id, photo);
      },
      describe: (l10n, error) => switch (error) {
        _ when textSaved => l10n.photoUploadFailed,
        ApiException(statusCode: 409) => l10n.reviewExists,
        _ => manageErrorText(l10n, error),
      },
    );
    if (textSaved) await reviews.reviewsChanged();
    if (done && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final photo = _photo;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetTitle(_saved == null ? l10n.writeReview : l10n.editReview),
        StarInput(rating: _rating, onChanged: (rating) => setState(() => _rating = rating)),
        const SizedBox(height: 12),
        TextField(
          controller: _text,
          minLines: 3,
          maxLines: 6,
          maxLength: 2000,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(labelText: l10n.reviewText, alignLabelWithHint: true),
        ),
        const SizedBox(height: 8),
        if (photo != null)
          ReviewImage.memory(photo.bytes)
        else if (_saved?.photo case final url?)
          ReviewImage(url),
        Wrap(
          children: [
            TextButton.icon(
              onPressed: busy ? null : _pickPhoto,
              icon: const Icon(Icons.add_photo_alternate_outlined),
              label: Text(
                photo == null && _saved?.photo == null ? l10n.addPhoto : l10n.changePhoto,
              ),
            ),
            if (photo != null)
              TextButton(
                onPressed: busy ? null : () => setState(() => _photo = null),
                child: Text(l10n.removePhoto),
              ),
          ],
        ),
        if (_photoError case final error?) ErrorText(error),
        const SizedBox(height: 12),
        SubmitArea(
          label: _rating == 0 ? l10n.chooseRating : l10n.publishReview,
          busy: busy,
          error: submitError,
          onSubmit: _rating == 0 ? null : _submit,
        ),
      ],
    );
  }
}

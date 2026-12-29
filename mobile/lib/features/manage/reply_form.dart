import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../shared/form_sheet.dart';
import '../reviews/data/review.dart';
import '../reviews/reviews_controller.dart';
import 'data/business_repository.dart';

/// İşletmenin yoruma yanıtı.
class ReplyForm extends ConsumerStatefulWidget {
  const ReplyForm(this.review, {super.key});

  final Review review;

  @override
  ConsumerState<ReplyForm> createState() => _ReplyFormState();
}

class _ReplyFormState extends ConsumerState<ReplyForm> with FormSubmit {
  late final _text = TextEditingController(text: widget.review.reply);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final reviews = ref.read(reviewsProvider(widget.review.placeId).notifier);
    final sent = await submit(
      () => ref.read(businessRepositoryProvider).reply(widget.review.id, _text.text.trim()),
    );
    if (!sent) return;
    await reviews.reviewsChanged();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetTitle(l10n.replyTitle),
        if (widget.review.text.isNotEmpty) ...[
          Text(widget.review.text),
          const SizedBox(height: 16),
        ],
        TextField(
          controller: _text,
          minLines: 3,
          maxLines: 6,
          maxLength: 2000,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(labelText: l10n.replyText, alignLabelWithHint: true),
        ),
        const SizedBox(height: 12),
        ValueListenableBuilder(
          valueListenable: _text,
          builder: (context, value, _) => SubmitArea(
            label: l10n.publishReply,
            busy: busy,
            error: submitError,
            onSubmit: value.text.trim().isEmpty ? null : _submit,
          ),
        ),
      ],
    );
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/network/api_error_text.dart';
import '../../../core/router/app_router.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/form_sheet.dart';
import '../../auth/auth_controller.dart';
import '../../manage/reply_form.dart';
import '../data/review.dart';
import '../data/review_repository.dart';
import '../reviews_controller.dart';
import 'report_form.dart';
import 'review_form.dart';
import 'review_tile.dart';

/// Mekânın yorumları. [manage], işletme sahibine yanıtlama düğmesini gösterir
/// ve yorum yazmayı kaldırır.
class ReviewsSection extends ConsumerWidget {
  const ReviewsSection({required this.placeId, this.manage = false, super.key});

  final String placeId;
  final bool manage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final userId = ref.watch(signedInUserProvider)?.id;
    final reviews = ref.watch(reviewsProvider(placeId));
    final items = reviews.value?.items ?? const <Review>[];
    final hasOwn = items.any((review) => review.userId == userId);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!manage && userId == null)
          OutlinedButton(
            onPressed: () => context.go(Routes.login),
            child: Text(l10n.signInToReview, textAlign: TextAlign.center),
          )
        else if (!manage && reviews.hasValue && !hasOwn)
          OutlinedButton.icon(
            onPressed: () => showFormSheet<void>(context, ReviewForm(placeId: placeId)),
            icon: const Icon(Icons.rate_review_outlined),
            label: Text(l10n.writeReview),
          ),
        const SizedBox(height: 8),
        ...switch (reviews) {
          AsyncValue(value: ReviewsState(items: [])) => [Text(l10n.reviewsEmpty)],
          AsyncValue(value: final state?) => [
            for (final (index, review) in state.items.indexed) ...[
              if (index > 0) const Divider(),
              ReviewTile(
                review,
                own: review.userId == userId,
                actions: _actions(context, ref, l10n, review, userId),
              ),
            ],
            if (state.hasMore) _LoadMore(placeId),
          ],
          AsyncValue(hasError: true) => [
            Text(l10n.reviewsLoadError),
            TextButton(
              onPressed: () => ref.invalidate(reviewsProvider(placeId)),
              child: Text(l10n.retry),
            ),
          ],
          _ => const [Center(child: CircularProgressIndicator())],
        },
      ],
    );
  }

  List<Widget> _actions(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    Review review,
    String? userId,
  ) => [
    if (manage)
      TextButton(
        onPressed: () => showFormSheet<void>(context, ReplyForm(review)),
        child: Text(review.reply.isEmpty ? l10n.reply : l10n.editReply),
      ),
    if (review.userId == userId) ...[
      if (!manage)
        TextButton(
          onPressed: () =>
              showFormSheet<void>(context, ReviewForm(placeId: placeId, review: review)),
          child: Text(l10n.edit),
        ),
      TextButton(onPressed: () => _delete(context, ref, review), child: Text(l10n.delete)),
    ] else if (userId != null)
      TextButton(onPressed: () => _report(context, review), child: Text(l10n.report)),
  ];

  Future<void> _report(BuildContext context, Review review) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final sent = await showFormSheet<bool>(context, ReportForm(review.id));
    if (sent ?? false) messenger.showSnackBar(SnackBar(content: Text(l10n.reportSent)));
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, Review review) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final repository = ref.read(reviewRepositoryProvider);
    final reviews = ref.read(reviewsProvider(placeId).notifier);
    if (!await confirmDelete(context, title: l10n.deleteReviewTitle, body: l10n.deleteReviewBody)) {
      return;
    }
    try {
      await repository.delete(review.id);
      await reviews.reviewsChanged();
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(manageErrorText(l10n, error))));
    }
  }
}

class _LoadMore extends ConsumerStatefulWidget {
  const _LoadMore(this.placeId);

  final String placeId;

  @override
  ConsumerState<_LoadMore> createState() => _LoadMoreState();
}

class _LoadMoreState extends ConsumerState<_LoadMore> with FormSubmit {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextButton(
          onPressed: busy
              ? null
              : () => submit(ref.read(reviewsProvider(widget.placeId).notifier).loadMore),
          child: Text(busy ? l10n.loadingMore : l10n.moreReviews),
        ),
        if (submitError case final error?) ErrorText(error),
      ],
    );
  }
}

/// Aşağı çekince yorumları yeniler; bağlantı yoksa haber verir.
Future<void> pullToRefreshReviews(BuildContext context, WidgetRef ref, String placeId) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  try {
    await ref.read(reviewsProvider(placeId).notifier).refresh();
  } catch (error) {
    messenger.showSnackBar(SnackBar(content: Text(manageErrorText(l10n, error))));
  }
}

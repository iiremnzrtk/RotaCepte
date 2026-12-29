import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/form_sheet.dart';
import '../discover/discover_providers.dart';
import '../reviews/data/review.dart';
import '../reviews/reviews_controller.dart';
import '../reviews/widgets/review_tile.dart';
import 'data/admin_repository.dart';
import 'manage_providers.dart';
import 'managed_place_list.dart';

/// Yönetici paneli: raporlanan yorumlar ve mekânlar.
class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.adminTitle),
          bottom: TabBar(
            tabs: [
              Tab(text: l10n.adminReports),
              Tab(text: l10n.adminPlaces),
            ],
          ),
        ),
        body: SafeArea(
          child: TabBarView(
            children: [
              const _Reports(),
              ManagedPlaceList(
                header: FilledButton.icon(
                  onPressed: () => context.push(Routes.adminNewPlace),
                  icon: const Icon(Icons.add),
                  label: Text(l10n.addPlace),
                ),
                onTap: (place) => context.push(Routes.adminPlace(place.id)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Reports extends ConsumerWidget {
  const _Reports();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final reports = ref.watch(reportsProvider);
    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(reportsProvider);
        // Hata aşağıda, listenin yerinde gösterilir.
        await ref.read(reportsProvider.future).then<void>((_) {}, onError: (_) {});
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        children: switch (reports) {
          AsyncValue(hasError: true, isLoading: false) => [
            Text(l10n.reportsLoadError),
            TextButton(onPressed: () => ref.invalidate(reportsProvider), child: Text(l10n.retry)),
          ],
          AsyncValue(value: []) => [Text(l10n.reportsEmpty)],
          AsyncValue(:final value?) => [
            for (final group in groupReports(value))
              _ReportedReview(group, key: ValueKey(group.first.reviewId)),
          ],
          _ => const [Center(child: CircularProgressIndicator())],
        },
      ),
    );
  }
}

/// Aynı yorumun raporlarını birleştirir; bekleyeni olanlar önce gelir.
List<List<ReviewReport>> groupReports(List<ReviewReport> reports) {
  final groups = <String, List<ReviewReport>>{};
  for (final report in reports) {
    (groups[report.reviewId] ??= []).add(report);
  }
  bool pending(List<ReviewReport> group) => group.any((report) => report.pending);
  return [...groups.values.where(pending), ...groups.values.where((group) => !pending(group))];
}

class _ReportedReview extends ConsumerStatefulWidget {
  const _ReportedReview(this.reports, {super.key});

  final List<ReviewReport> reports;

  @override
  ConsumerState<_ReportedReview> createState() => _ReportedReviewState();
}

class _ReportedReviewState extends ConsumerState<_ReportedReview>
    with FormSubmit, AutomaticKeepAliveClientMixin {
  Review? _review;
  bool _missing = false;

  /// Açılan yorum kaydırınca kapanmasın.
  @override
  bool get wantKeepAlive => true;

  String get _id => widget.reports.first.reviewId;

  Future<void> _show() => submit(() async {
    final review = await ref.read(adminRepositoryProvider).findReview(_id);
    if (!mounted) return;
    setState(() {
      _review = review;
      _missing = review == null;
    });
  });

  Future<void> _setVisible(bool visible) => submit(() async {
    final review = await ref.read(adminRepositoryProvider).setReviewVisible(_id, visible: visible);
    if (!mounted) return;
    setState(() {
      _review = review;
      _missing = false;
    });
    ref.invalidate(reportsProvider);
    ref.invalidate(reviewsProvider(review.placeId));
    ref.invalidate(placeDetailProvider(review.placeId));
    ref.invalidate(placesProvider);
  });

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final review = _review;
    final pending = widget.reports.any((report) => report.pending);
    final status = [
      pending ? l10n.reportPending : l10n.reportReviewed,
      if (review != null) review.visible ? l10n.reviewVisible : l10n.reviewHidden,
    ].join(', ');
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      color: AppColors.surface,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.reviewNumber(_id), style: text.titleMedium),
            Text(status, style: text.bodySmall?.copyWith(color: AppColors.muted)),
            const SizedBox(height: 8),
            for (final report in widget.reports) Text('• ${report.reason}'),
            if (review != null) ...[const Divider(height: 24), ReviewTile(review)],
            if (_missing) ...[const SizedBox(height: 8), Text(l10n.reviewNotFound)],
            if (submitError case final error?) ...[const SizedBox(height: 8), ErrorText(error)],
            const SizedBox(height: 8),
            Wrap(
              spacing: 4,
              children: [
                if (review == null)
                  TextButton(onPressed: busy ? null : _show, child: Text(l10n.showReview)),
                if (review?.visible ?? true)
                  TextButton(
                    style: TextButton.styleFrom(foregroundColor: AppColors.error),
                    onPressed: busy ? null : () => _setVisible(false),
                    child: Text(l10n.hideReview),
                  ),
                if (pending || review == null || !review.visible)
                  TextButton(
                    onPressed: busy ? null : () => _setVisible(true),
                    child: Text(
                      review != null && review.visible ? l10n.keepReview : l10n.publishAgain,
                    ),
                  ),
              ],
            ),
            if (busy) const LinearProgressIndicator(),
          ],
        ),
      ),
    );
  }
}

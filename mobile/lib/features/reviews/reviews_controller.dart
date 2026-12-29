import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../discover/discover_providers.dart';
import 'data/review.dart';
import 'data/review_repository.dart';

const reviewRefreshInterval = Duration(seconds: 30);

class ReviewsState {
  const ReviewsState(this.items, {required this.hasMore});

  final List<Review> items;
  final bool hasMore;
}

/// Mekânın yayındaki yorumları; anahtar mekân kimliğidir.
final reviewsProvider = AsyncNotifierProvider.autoDispose
    .family<ReviewsController, ReviewsState, String>(ReviewsController.new, retry: (_, _) => null);

class ReviewsController extends AsyncNotifier<ReviewsState> {
  ReviewsController(this.placeId);

  final String placeId;
  int _pages = 1;
  int _request = 0;
  int _running = 0;

  @override
  Future<ReviewsState> build() {
    _pages = 1;
    return _load(ref.watch(reviewRepositoryProvider), 1);
  }

  /// Açık sayfaların hepsini yeniler. Hata çağırana iletilir, liste değişmez.
  Future<void> refresh() => _reload(_pages);

  Future<void> loadMore() => _reload(_pages + 1);

  /// Zamanlayıcının yenilemesi: süren isteği bozmaz, hatayı göstermez.
  Future<void> poll() async {
    if (_running > 0 || state.isLoading) return;
    try {
      await refresh();
    } catch (error) {
      debugPrint('Yorumlar yenilenemedi: $error');
    }
  }

  /// Yorum eklenince, değişince veya silinince: mekânın puanı da değişir.
  Future<void> reviewsChanged() async {
    if (!ref.mounted) return;
    ref.invalidate(placeDetailProvider(placeId));
    ref.invalidate(placesProvider);
    try {
      await refresh();
    } catch (error) {
      debugPrint('Yorumlar yenilenemedi: $error');
    }
  }

  Future<void> _reload(int pages) async {
    final request = ++_request;
    _running++;
    try {
      final next = await _load(ref.read(reviewRepositoryProvider), pages);
      // Daha yeni bir istek başladıysa bu yanıt eskidir.
      if (!ref.mounted || request != _request) return;
      _pages = pages;
      state = AsyncData(next);
    } finally {
      _running--;
    }
  }

  Future<ReviewsState> _load(ReviewRepository repository, int pages) async {
    // Araya yeni yorum girince aynı kayıt iki sayfada gelebilir.
    final items = <String, Review>{};
    var hasMore = true;
    for (var page = 1; page <= pages && hasMore; page++) {
      final result = await repository.fetch(placeId, page: page);
      for (final review in result.items) {
        items[review.id] = review;
      }
      hasMore = result.items.isNotEmpty && items.length < result.total;
    }
    return ReviewsState(items.values.toList(), hasMore: hasMore);
  }
}

/// Ekran önde ve uygulama açıkken yorumları 30 saniyede bir yeniler.
class ReviewAutoRefresh extends ConsumerStatefulWidget {
  const ReviewAutoRefresh({required this.placeId, required this.child, super.key});

  final String placeId;
  final Widget child;

  @override
  ConsumerState<ReviewAutoRefresh> createState() => _ReviewAutoRefreshState();
}

class _ReviewAutoRefreshState extends ConsumerState<ReviewAutoRefresh> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(reviewRefreshInterval, (_) => _tick());
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  void _tick() {
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    final foreground = lifecycle == null || lifecycle == AppLifecycleState.resumed;
    if (foreground && (ModalRoute.of(context)?.isCurrent ?? true)) {
      ref.read(reviewsProvider(widget.placeId).notifier).poll();
    }
  }

  @override
  Widget build(BuildContext context) {
    // Yorumlar kaydırılıp ekrandan çıksa da liste bellekte kalır.
    ref.listen(reviewsProvider(widget.placeId), (_, _) {});
    return widget.child;
  }
}

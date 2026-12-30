import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../../../core/network/api_client.dart';
import '../../auth/auth_controller.dart';
import 'review.dart';
import 'review_photo.dart';

/// Faz 9 yorum uçlarının mobil karşılığı.
abstract interface class ReviewRepository {
  /// Yalnızca yayındaki yorumlar; [page] 1'den başlar.
  Future<ReviewPage> fetch(String placeId, {required int page});

  Future<Review> create(String placeId, {required int rating, required String text});

  Future<Review> update(String id, {required int rating, required String text});

  Future<void> delete(String id);

  /// Varsa eski fotoğrafın yerine geçer.
  Future<Review> addPhoto(String id, ReviewPhoto photo);

  Future<void> report(String id, String reason);
}

class ApiReviewRepository implements ReviewRepository {
  const ApiReviewRepository(this._api);

  static const pageSize = 20;

  final ApiClient _api;

  @override
  Future<ReviewPage> fetch(String placeId, {required int page}) async {
    final json = await _api.send(
      'GET',
      'places/${Uri.encodeComponent(placeId)}/reviews?sayfa=$page&sayfa_boyutu=$pageSize',
    );
    final data = json! as Map<String, dynamic>;
    return ReviewPage([
      for (final item in data['ogeler'] as List<dynamic>) _review(item),
    ], total: data['toplam'] as int);
  }

  @override
  Future<Review> create(String placeId, {required int rating, required String text}) async =>
      _review(
        await _api.send(
          'POST',
          'places/${Uri.encodeComponent(placeId)}/reviews',
          body: {'puan': rating, 'yorum_metni': text},
        ),
      );

  @override
  Future<Review> update(String id, {required int rating, required String text}) async =>
      _review(await _api.send('PATCH', _path(id), body: {'puan': rating, 'yorum_metni': text}));

  @override
  Future<void> delete(String id) => _api.send('DELETE', _path(id));

  @override
  Future<Review> addPhoto(String id, ReviewPhoto photo) async => _review(
    await _api.upload(
      '${_path(id)}/photo',
      timeout: const Duration(seconds: 60),
      file: http.MultipartFile.fromBytes(
        'photo',
        photo.bytes,
        filename: 'yorum.${photo.subtype == 'png' ? 'png' : 'jpg'}',
        contentType: MediaType('image', photo.subtype),
      ),
    ),
  );

  @override
  Future<void> report(String id, String reason) =>
      _api.send('POST', '${_path(id)}/report', body: {'sebep': reason});

  static String _path(String id) => 'reviews/${Uri.encodeComponent(id)}';

  Review _review(Object? json) => Review.fromJson(json! as Map<String, dynamic>, _api.resolve);
}

/// Sahte veri: yorumlar ve raporlar bellekte durur. İşletme ve yönetim
/// ekranlarının sahte depoları da aynı listeyi kullanır.
class MockReviewRepository implements ReviewRepository {
  MockReviewRepository(
    this._userId, {
    this.delay = const Duration(milliseconds: 400),
    List<Review>? initialReviews,
  }) : reviews = initialReviews ?? List.of(_baseReviews);

  static const _pageSize = 5;

  final String? Function() _userId;
  final Duration delay;
  int _count = 0;

  static final List<Review> _baseReviews = [
    Review(
      id: 'ornek-1',
      placeId: 'kale-terasi',
      userId: 'gezgin-1',
      rating: 5,
      date: DateTime(2026, 12, 20),
      text: 'Örnek yorum: gün batımı için erken gelin, yer çabuk doluyor.',
      reply: 'Örnek yanıt: teşekkürler, yine bekleriz.',
      replyDate: DateTime(2026, 12, 21),
    ),
    Review(
      id: 'ornek-2',
      placeId: 'kale-terasi',
      userId: 'gezgin-2',
      rating: 2,
      date: DateTime(2026, 12, 18),
      text: 'Örnek yorum: ucuz tur için bu numarayı arayın.',
    ),
    Review(
      id: 'ornek-3',
      placeId: 'liman-sofrasi',
      userId: 'gezgin-1',
      rating: 4,
      date: DateTime(2026, 12, 15),
      text: 'Örnek yorum: balık tazeydi, servis biraz yavaştı.',
    ),
  ];

  static final List<Review> ankaraReviews = [
    Review(
      id: 'ankara-yorum-1',
      placeId: 'anitkabir',
      userId: 'irem-1',
      rating: 5,
      date: DateTime(2026, 12, 22),
      text: 'Sesli anlatımı açıp Kurtuluş Savaşı Müzesi\'ni gezmek çok etkileyiciydi, sabah erken saatte gelmenizi öneririm.',
    ),
    Review(
      id: 'ankara-yorum-2',
      placeId: 'ankara-kalesi',
      userId: 'sevval-1',
      rating: 5,
      date: DateTime(2026, 12, 21),
      text: 'Arkadaşlarla gün batımında çıktık, manzara harika ve fotoğraf çekmek için çok güzel noktalar var.',
    ),
    Review(
      id: 'ankara-yorum-3',
      placeId: 'anadolu-medeniyetleri-muzesi',
      userId: 'busra-1',
      rating: 5,
      date: DateTime(2026, 12, 20),
      text: 'Hitit ve Frig eserlerini sesli rehberle gezmek harika oldu, Ankara\'da mutlaka görülmesi gereken müze.',
    ),
    Review(
      id: 'ankara-yorum-4',
      placeId: 'yildiz-aspava-esat',
      userId: 'irem-1',
      rating: 5,
      date: DateTime(2026, 12, 24),
      text: 'Arkadaş grubumuzla doğum günü kutlaması için geldik; SSK dürüm, patates, cacık ve çay ikramları efsaneydi!',
    ),
    Review(
      id: 'ankara-yorum-5',
      placeId: 'ozcelik-aspava-esat',
      userId: 'gezgin-3',
      rating: 5,
      date: DateTime(2026, 12, 23),
      text: 'Gece 1\'de bile sıcak ve hızlı servis vardı. Arkadaşlarla gidilecek en iyi Ankara Aspava\'larından.',
    ),
    Review(
      id: 'ankara-yorum-6',
      placeId: 'tunali-coffee-lab',
      userId: 'sevval-1',
      rating: 5,
      date: DateTime(2026, 12, 22),
      text: 'Arkadaşlarla kahve ve kruvasan molası için geldik, ortamı çok sakin ve sıcak.',
    ),
    Review(
      id: 'ankara-yorum-7',
      placeId: 'tunali-stil-kuafor',
      userId: 'irem-1',
      rating: 5,
      date: DateTime(2026, 12, 19),
      text: 'Nişan saçımı burada yaptırdım, tam istediğim gibi oldu ve gün boyu hiç bozulmadı!',
    ),
    Review(
      id: 'ankara-yorum-8',
      placeId: 'gop-prestij-kuafor',
      userId: 'gezgin-4',
      rating: 5,
      date: DateTime(2026, 12, 18),
      text: 'Nişan ve gelin saçı için en güzel yerlerden biri, ekip çok ilgili.',
    ),
    Review(
      id: 'ankara-yorum-9',
      placeId: 'kocatepe-camii',
      userId: 'gezgin-5',
      rating: 5,
      date: DateTime(2026, 12, 25),
      text: 'Kızılay merkezden yürüyerek kolayca ulaştık, mimarisi ve avlusu çok huzurlu.',
    ),
    Review(
      id: 'ankara-yorum-10',
      placeId: 'cermodern',
      userId: 'busra-1',
      rating: 5,
      date: DateTime(2026, 12, 20),
      text: 'Sergileri gezip bahçesinde fotoğraf çektik, hafta sonu arkadaşlarla gidilecek çok keyifli bir sanat merkezi.',
    ),
  ];

  final List<Review> reviews;

  final List<ReviewReport> reports = [
    ReviewReport(
      id: 'rapor-1',
      reviewId: 'ornek-2',
      reason: 'Reklam veya spam',
      pending: true,
      date: DateTime(2026, 12, 19),
    ),
  ];

  Review byId(String id) =>
      reviews.firstWhere((review) => review.id == id, orElse: () => throw const ApiException(404));

  Review replace(Review review) => reviews[reviews.indexOf(byId(review.id))] = review;

  @override
  Future<ReviewPage> fetch(String placeId, {required int page}) async {
    await Future<void>.delayed(delay);
    final all = [
      for (final review in reviews)
        if (review.placeId == placeId && review.visible) review,
    ];
    return ReviewPage(all.skip((page - 1) * _pageSize).take(_pageSize).toList(), total: all.length);
  }

  @override
  Future<Review> create(String placeId, {required int rating, required String text}) async {
    await Future<void>.delayed(delay);
    final userId = _userId() ?? (throw const ApiException(401));
    if (reviews.any((review) => review.placeId == placeId && review.userId == userId)) {
      throw const ApiException(409);
    }
    final review = Review(
      id: 'yeni-${++_count}',
      placeId: placeId,
      userId: userId,
      rating: rating,
      date: DateTime.now(),
      text: text,
    );
    reviews.insert(0, review);
    return review;
  }

  @override
  Future<Review> update(String id, {required int rating, required String text}) async {
    await Future<void>.delayed(delay);
    return replace(byId(id).copyWith(rating: rating, text: text));
  }

  @override
  Future<void> delete(String id) async {
    await Future<void>.delayed(delay);
    reviews.remove(byId(id));
    reports.removeWhere((report) => report.reviewId == id);
  }

  @override
  Future<Review> addPhoto(String id, ReviewPhoto photo) async {
    await Future<void>.delayed(delay);
    return replace(
      byId(id).copyWith(photo: Uri.dataFromBytes(photo.bytes, mimeType: 'image/${photo.subtype}')),
    );
  }

  @override
  Future<void> report(String id, String reason) async {
    await Future<void>.delayed(delay);
    reports.insert(
      0,
      ReviewReport(
        id: 'rapor-yeni-${++_count}',
        reviewId: byId(id).id,
        reason: reason,
        pending: true,
        date: DateTime.now(),
      ),
    );
  }
}

final reviewRepositoryProvider = Provider<ReviewRepository>((ref) {
  final api = ref.watch(apiClientProvider);
  return api == null
      ? MockReviewRepository(
          () => ref.read(signedInUserProvider)?.id,
          initialReviews: [
            ...MockReviewRepository._baseReviews,
            ...MockReviewRepository.ankaraReviews,
          ],
        )
      : ApiReviewRepository(api);
});

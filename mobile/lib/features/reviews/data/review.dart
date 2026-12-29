class Review {
  const Review({
    required this.id,
    required this.placeId,
    required this.userId,
    required this.rating,
    required this.date,
    this.text = '',
    this.photo,
    this.visible = true,
    this.reply = '',
    this.replyDate,
  });

  /// Sözleşmedeki `YorumYaniti`. [resolve], göreli fotoğraf adresini tamamlar.
  factory Review.fromJson(Map<String, dynamic> json, Uri Function(String) resolve) => Review(
    id: '${json['yorum_id']}',
    placeId: '${json['mekan_id']}',
    userId: '${json['kullanici_id']}',
    rating: json['puan'] as int,
    date: DateTime.parse(json['tarih'] as String),
    text: json['yorum_metni'] as String? ?? '',
    photo: switch (json['foto_url']) {
      final String url when url.isNotEmpty => resolve(url),
      _ => null,
    },
    visible: json['durum'] == 'yayinda',
    reply: json['isletme_yaniti'] as String? ?? '',
    replyDate: switch (json['yanit_tarihi']) {
      final String date => DateTime.parse(date),
      _ => null,
    },
  );

  final String id;
  final String placeId;
  final String userId;

  /// 1-5.
  final int rating;
  final DateTime date;
  final String text;
  final Uri? photo;

  /// Yönetici gizlediyse `false`; mekân sayfasındaki listede yer almaz.
  final bool visible;
  final String reply;
  final DateTime? replyDate;

  Review copyWith({
    int? rating,
    String? text,
    Uri? photo,
    bool? visible,
    String? reply,
    DateTime? replyDate,
  }) => Review(
    id: id,
    placeId: placeId,
    userId: userId,
    rating: rating ?? this.rating,
    date: date,
    text: text ?? this.text,
    photo: photo ?? this.photo,
    visible: visible ?? this.visible,
    reply: reply ?? this.reply,
    replyDate: replyDate ?? this.replyDate,
  );
}

class ReviewPage {
  const ReviewPage(this.items, {required this.total});

  final List<Review> items;

  /// Bütün sayfalardaki yorum sayısı.
  final int total;
}

/// Bir yorum için gönderilen tek şikâyet.
class ReviewReport {
  const ReviewReport({
    required this.id,
    required this.reviewId,
    required this.reason,
    required this.pending,
    required this.date,
  });

  factory ReviewReport.fromJson(Map<String, dynamic> json) => ReviewReport(
    id: '${json['rapor_id']}',
    reviewId: '${json['yorum_id']}',
    reason: json['sebep'] as String,
    pending: json['durum'] == 'beklemede',
    date: DateTime.parse(json['tarih'] as String),
  );

  final String id;
  final String reviewId;
  final String reason;
  final bool pending;
  final DateTime date;
}

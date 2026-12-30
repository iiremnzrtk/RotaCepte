import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'offline_controller.dart';

const _fallbackAfter = Duration(seconds: 8);

/// İndirilmiş paketler; yoksa veya yerel depo okunamazsa `null`.
Future<OfflineState?> offlinePacksOrNull(Ref ref) async {
  try {
    final offline = await ref.read(offlineProvider.future);
    return offline.packs.isEmpty ? null : offline;
  } catch (_) {
    return null;
  }
}

/// Paket varsa isteği kısa bekler ki zayıf bağlantıda çevrimdışı açılış gecikmesin.
/// Paket yoksa uyuyan sunucunun yanıtı beklenir.
Future<T> preferOfflineWhenSlow<T>(Ref ref, Future<T> Function() request) async =>
    await offlinePacksOrNull(ref) == null ? request() : request().timeout(_fallbackAfter);

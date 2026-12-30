import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/geo/geo_point.dart';
import '../../core/network/api_client.dart';
import '../discover/data/place.dart';
import '../discover/data/place_repository.dart';
import '../guide/guide_narration.dart';
import '../profile/saved_routes.dart';
import 'data/map_region_downloader.dart';
import 'data/offline_pack.dart';
import 'data/pack_store.dart';

class OfflineState {
  const OfflineState({
    this.packs = const {},
    this.progress = const {},
    this.directories = const {},
  });

  /// Rota kimliği -> paket.
  final Map<String, OfflinePack> packs;

  /// Süren indirmeler: rota kimliği -> 0-1 arası ilerleme.
  final Map<String, double> progress;

  /// Rota kimliği -> paket klasörü.
  final Map<String, String> directories;

  Place? place(String id) =>
      packs.values.expand((pack) => pack.places).where((place) => place.id == id).firstOrNull;

  /// Mekânın indirilmiş anlatım dosyası.
  String? audioFile(String placeId) {
    for (final MapEntry(key: routeId, value: pack) in packs.entries) {
      if (pack.audioFiles[placeId] case final name?) return '${directories[routeId]}/$name';
    }
    return null;
  }
}

final offlineProvider = AsyncNotifierProvider<OfflineController, OfflineState>(
  OfflineController.new,
);

class OfflineController extends AsyncNotifier<OfflineState> {
  PackStore? get _store => ref.read(packStoreProvider);

  @override
  Future<OfflineState> build() async {
    final store = ref.watch(packStoreProvider);
    if (store == null) return const OfflineState();
    final packs = await store.load();
    return OfflineState(
      packs: {for (final pack in packs) pack.route.id: pack},
      directories: {
        for (final pack in packs) pack.route.id: await store.directoryOf(pack.route.id),
      },
    );
  }

  /// Mekânları, sesli rehberleri ve haritayı indirir. Hata olursa yarım kalan
  /// dosyaları siler ve hatayı iletir.
  Future<void> download(SavedRoute route) async {
    final store = _store;
    if (store == null) throw UnsupportedError('Çevrimdışı paket yalnızca mobil uygulamada var');
    final current = await future;
    if (current.progress.containsKey(route.id) || current.packs.containsKey(route.id)) return;
    final maps = ref.read(mapRegionDownloaderProvider);
    final repository = ref.read(placeRepositoryProvider);

    _update(progress: {...current.progress, route.id: 0});
    try {
      await store.prepare(route.id);
      final places = <Place>[];
      for (final id in route.placeIds) {
        final place = await repository.fetchPlace(id);
        // Yapay zekâ olmayan bir mekân numarası yazabilir; o durak haritaya girmez.
        if (place != null) places.add(place);
      }
      if (places.isEmpty) throw StateError('Rotada kayıtlı mekân yok: ${route.id}');

      var bytes = 0;
      final audioFiles = <String, String>{};
      for (final place in places) {
        if (await _narrationUrl(place) case final url?) {
          final file = await store.saveAudio(route.id, place.id, url);
          audioFiles[place.id] = file.name;
          bytes += file.bytes;
        }
      }
      _setProgress(route.id, 0.1);

      final region = await maps.download(
        route.id,
        GeoBounds.around([
          for (final place in places) ...[
            place.location,
            for (final stop in place.transit) stop.location,
          ],
        ], paddingMeters: 1000),
        onProgress: (fraction) => _setProgress(route.id, 0.1 + 0.9 * fraction),
      );
      final pack = OfflinePack(
        route: route,
        places: places,
        audioFiles: audioFiles,
        mapRegionId: region.id,
        bytes: bytes + region.bytes,
      );
      await store.commit(pack);
      final directory = await store.directoryOf(route.id);
      final latest = state.requireValue;
      _update(
        packs: {...latest.packs, route.id: pack},
        progress: {...latest.progress}..remove(route.id),
        directories: {...latest.directories, route.id: directory},
      );
    } catch (_) {
      await _quietly(() => maps.deleteFor(route.id));
      await _quietly(() => store.delete(route.id));
      _update(progress: {...state.requireValue.progress}..remove(route.id));
      rethrow;
    }
  }

  /// Sunucunun hazırlayamadığı anlatım pakete girmez; harita ve mekânlar yine iner.
  /// Bağlantı hatası indirmeyi durdurur.
  Future<Uri?> _narrationUrl(Place place) async {
    final narration = ref.read(guideNarrationProvider);
    if (narration == null) return place.audioGuideUrl;
    if (!canNarrate(place, narration)) return null;
    try {
      return await narration.prepare(place.id, language: ref.read(guideLanguageProvider));
    } on ApiException {
      return null;
    }
  }

  Future<void> delete(String routeId) async {
    final current = await future;
    // Önce harita: başarısız olursa paket listede kalır ve yeniden silinebilir.
    await ref.read(mapRegionDownloaderProvider).deleteFor(routeId);
    await _store?.delete(routeId);
    _update(
      packs: {...current.packs}..remove(routeId),
      directories: {...current.directories}..remove(routeId),
    );
  }

  Future<void> deleteAll() async {
    for (final routeId in (await future).packs.keys.toList()) {
      await delete(routeId);
    }
  }

  void _setProgress(String routeId, double value) {
    final progress = state.value?.progress;
    if (progress == null || !progress.containsKey(routeId)) return;
    // Yüzde değişmedikçe ekran yeniden çizilmez.
    if ((progress[routeId]! * 100).floor() == (value * 100).floor()) return;
    _update(progress: {...progress, routeId: value});
  }

  void _update({
    Map<String, OfflinePack>? packs,
    Map<String, double>? progress,
    Map<String, String>? directories,
  }) {
    if (!ref.mounted) return;
    final current = state.requireValue;
    state = AsyncData(
      OfflineState(
        packs: packs ?? current.packs,
        progress: progress ?? current.progress,
        directories: directories ?? current.directories,
      ),
    );
  }

  static Future<void> _quietly(Future<void> Function() action) async {
    try {
      await action();
    } catch (_) {
      // Asıl hata korunur; kalan dosyalar sonraki açılışta temizlenir.
    }
  }
}

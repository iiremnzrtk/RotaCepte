import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maplibre_gl/maplibre_gl.dart' as ml;

import '../../../core/config/app_config.dart';
import '../../../core/geo/geo_point.dart';

/// OpenFreeMap'in indirme başına sınırları: https://openfreemap.org/tos/
const maxRegionTiles = 3000;
const maxRegionBytes = 50 * 1000 * 1000;

const minRegionZoom = 9;

/// Karolar 14. seviyede biter, harita daha yakını aynı veriden çizer.
const _maxRegionZoom = 14;

class MapRegionException implements Exception {
  const MapRegionException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Karo sınırına sığan en yakın seviye.
int regionMaxZoom(GeoBounds bounds) {
  for (var zoom = _maxRegionZoom; zoom >= minRegionZoom; zoom--) {
    if (bounds.tileCount(minRegionZoom, zoom) <= maxRegionTiles) return zoom;
  }
  throw const MapRegionException('Bölge çevrimdışı indirme için çok geniş');
}

abstract interface class MapRegionDownloader {
  Future<({int id, int bytes})> download(
    String routeId,
    GeoBounds bounds, {
    required void Function(double fraction) onProgress,
  });

  /// Rotanın bütün bölgelerini siler, yarım kalanlar dahil.
  Future<void> deleteFor(String routeId);
}

final mapRegionDownloaderProvider = Provider<MapRegionDownloader>(
  (ref) => const MapLibreRegionDownloader(),
);

class MapLibreRegionDownloader implements MapRegionDownloader {
  const MapLibreRegionDownloader();

  /// MapLibre bağlantı kesilince hata vermeden bekler; bu süre ilerleme
  /// olmazsa indirme başarısız sayılır.
  static const _stallTimeout = Duration(seconds: 45);

  @override
  Future<({int id, int bytes})> download(
    String routeId,
    GeoBounds bounds, {
    required void Function(double fraction) onProgress,
  }) async {
    final maxZoom = regionMaxZoom(bounds);
    await deleteFor(routeId);
    await ml.setOfflineTileCountLimit(maxRegionTiles);

    final done = Completer<int>();
    final result = done.future..ignore();
    void fail(Object error) {
      if (!done.isCompleted) done.completeError(error);
    }

    var bytes = 0;
    Timer? watchdog;
    void restartWatchdog() {
      watchdog?.cancel();
      if (done.isCompleted) return;
      watchdog = Timer(_stallTimeout, () => fail(const MapRegionException('Bağlantı kesildi')));
    }

    restartWatchdog();
    int? regionId;
    try {
      final region = await ml.downloadOfflineRegion(
        ml.OfflineRegionDefinition(
          bounds: ml.LatLngBounds(
            southwest: ml.LatLng(bounds.southWest.latitude, bounds.southWest.longitude),
            northeast: ml.LatLng(bounds.northEast.latitude, bounds.northEast.longitude),
          ),
          mapStyleUrl: mapStyleUrl,
          minZoom: minRegionZoom.toDouble(),
          maxZoom: maxZoom.toDouble(),
        ),
        metadata: {'routeId': routeId},
        onEvent: (event) {
          if (done.isCompleted) return;
          switch (event) {
            case ml.InProgress():
              if (event.completedResourceSize > bytes) restartWatchdog();
              bytes = event.completedResourceSize;
              if (bytes > maxRegionBytes) {
                fail(const MapRegionException('Harita bölgesi 50 MB sınırını aştı'));
              } else {
                onProgress((event.progress / 100).clamp(0, 1).toDouble());
              }
            case ml.Success():
              done.complete(bytes);
            case ml.Error():
              fail(event.cause);
          }
        },
      );
      regionId = region.id;
      return (id: region.id, bytes: await result);
    } catch (_) {
      if (regionId != null) {
        try {
          await ml.deleteOfflineRegion(regionId);
        } catch (error) {
          debugPrint('Yarım harita bölgesi silinemedi: $error');
        }
      }
      rethrow;
    } finally {
      watchdog?.cancel();
    }
  }

  @override
  Future<void> deleteFor(String routeId) async {
    for (final region in await ml.getListOfRegions()) {
      if (region.metadata['routeId'] == routeId) await ml.deleteOfflineRegion(region.id);
    }
  }
}

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maplibre_gl/maplibre_gl.dart' hide Error;
import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../../core/geo/geo_point.dart';
import '../../core/theme/app_colors.dart';
import '../discover/data/place.dart';
import 'map_geojson.dart';

typedef CityMapBuilder = Widget Function({
  required List<Place> places,
  required Place? selected,
  required GeoPoint? user,
  required ValueChanged<String> onPlaceTap,
});

/// Testlerde yerel görünüm gerektirmeyen bir sahtesiyle değiştirilir.
final cityMapBuilderProvider = Provider<CityMapBuilder>(
  (ref) =>
      ({required places, required selected, required user, required onPlaceTap}) =>
          CityMap(places: places, selected: selected, user: user, onPlaceTap: onPlaceTap),
);

/// Mekânları, seçili mekânın duraklarını ve kullanıcının konumunu çizer.
class CityMap extends StatefulWidget {
  const CityMap({
    required this.places,
    required this.selected,
    required this.user,
    required this.onPlaceTap,
    super.key,
  });

  final List<Place> places;
  final Place? selected;
  final GeoPoint? user;
  final ValueChanged<String> onPlaceTap;

  @override
  State<CityMap> createState() => _CityMapState();
}

class _CityMapState extends State<CityMap> {
  static const _font = ['Noto Sans Regular'];

  MapLibreMapController? _controller;
  bool _styleReady = false;
  Future<void> _pending = Future.value();

  @override
  void didUpdateWidget(CityMap old) {
    super.didUpdateWidget(old);
    if (!_styleReady) return;
    final placesChanged = !identical(old.places, widget.places);
    final selectionChanged = old.selected?.id != widget.selected?.id;
    if (placesChanged || selectionChanged) {
      _enqueue(_syncPlaces);
      _enqueue(_fitCamera);
    }
    if (old.user != widget.user) {
      _enqueue(_syncUser);
      // Konum ilk açıldığında haritada görünür kılınır, sonra kamera serbesttir.
      if (old.user == null && widget.selected == null) _enqueue(_centerOnUser);
    }
  }

  /// Çağrılar sırayla işlenir, son durum her zaman en son yazılır.
  void _enqueue(Future<void> Function() action) {
    _pending = _pending.then((_) async {
      if (!mounted || !_styleReady) return;
      try {
        await action();
      } catch (error) {
        debugPrint('Harita güncellenemedi: $error');
      }
    });
  }

  Future<void> _onStyleLoaded() async {
    final controller = _controller;
    if (controller == null || !mounted) return;
    final petrol = AppColors.petrol.toHexStringRGB();
    final ink = AppColors.ink.toHexStringRGB();
    const white = '#FFFFFF';
    final empty = userGeoJson(null);
    try {
      for (final source in ['walks', 'transfers', 'stops', 'user']) {
        await controller.addGeoJsonSource(source, empty);
      }
      await controller.addGeoJsonSource('places', empty, promoteId: 'id');
      await controller.addLineLayer(
        'walks',
        'walks-line',
        LineLayerProperties(
          lineColor: ink,
          lineWidth: 3,
          lineDasharray: const [
            'literal',
            [1.5, 1.5],
          ],
        ),
        enableInteraction: false,
      );
      await controller.addLineLayer(
        'transfers',
        'transfers-line',
        LineLayerProperties(lineColor: petrol, lineWidth: 5),
        enableInteraction: false,
      );
      await controller.addCircleLayer(
        'places',
        'places-circle',
        const CircleLayerProperties(
          circleRadius: ['get', 'radius'],
          circleColor: ['get', 'color'],
          circleStrokeColor: white,
          circleStrokeWidth: 3,
        ),
      );
      await controller.addCircleLayer(
        'stops',
        'stops-circle',
        CircleLayerProperties(
          circleRadius: 7,
          circleColor: white,
          circleStrokeColor: petrol,
          circleStrokeWidth: 4,
        ),
        enableInteraction: false,
      );
      // Son eklenen katmanın yazısı çakışmada korunur: seçili mekânın durakları.
      for (final source in ['places', 'stops']) {
        await controller.addSymbolLayer(
          source,
          '$source-label',
          SymbolLayerProperties(
            textField: const ['get', 'label'],
            textFont: const ['literal', _font],
            textSize: source == 'places' ? 14 : 13,
            textColor: ink,
            textHaloColor: white,
            textHaloWidth: 2,
            textAnchor: 'top',
            textOffset: const [
              'literal',
              [0, 1],
            ],
          ),
          enableInteraction: source == 'places',
        );
      }
      await controller.addCircleLayer(
        'user',
        'user-circle',
        const CircleLayerProperties(
          circleRadius: 8,
          circleColor: '#1A73E8',
          circleStrokeColor: white,
          circleStrokeWidth: 3,
        ),
        enableInteraction: false,
      );
    } catch (error) {
      debugPrint('Harita katmanları eklenemedi: $error');
      return;
    }
    _styleReady = true;
    _enqueue(_syncPlaces);
    _enqueue(_syncUser);
    _enqueue(_fitCamera);
  }

  Future<void> _syncPlaces() async {
    final controller = _controller!;
    final selected = widget.selected;
    await controller.setGeoJsonSource(
      'places',
      placesGeoJson(
        widget.places,
        selectedId: selected?.id,
        language: Localizations.localeOf(context).languageCode,
      ),
    );
    await controller.setGeoJsonSource('stops', stopsGeoJson(selected));
    await controller.setGeoJsonSource('walks', connectionsGeoJson(selected, transfers: false));
    await controller.setGeoJsonSource('transfers', connectionsGeoJson(selected, transfers: true));
  }

  Future<void> _syncUser() => _controller!.setGeoJsonSource('user', userGeoJson(widget.user));

  Future<void> _centerOnUser() async {
    if (widget.user case final user?) {
      await _controller!.animateCamera(
        CameraUpdate.newLatLngZoom(LatLng(user.latitude, user.longitude), 15),
      );
    }
  }

  Future<void> _fitCamera() async {
    final bounds = _bounds();
    if (bounds == null) return;
    await _controller!.animateCamera(
      CameraUpdate.newLatLngBounds(bounds, left: 48, top: 48, right: 48, bottom: 48),
    );
  }

  LatLngBounds? _bounds() {
    final selected = widget.selected;
    final points = selected == null
        ? [for (final place in widget.places) place.location]
        : [selected.location, for (final stop in selected.transit) stop.location];
    if (points.isEmpty) return null;
    final bounds = GeoBounds.around(points, paddingMeters: 150);
    return LatLngBounds(
      southwest: LatLng(bounds.southWest.latitude, bounds.southWest.longitude),
      northeast: LatLng(bounds.northEast.latitude, bounds.northEast.longitude),
    );
  }

  @override
  Widget build(BuildContext context) {
    final center = widget.places.firstOrNull?.location ?? const GeoPoint(39, 35);
    return MapLibreMap(
      styleString: mapStyleUrl,
      initialCameraPosition: CameraPosition(
        target: LatLng(center.latitude, center.longitude),
        zoom: widget.places.isEmpty ? 5 : 13,
      ),
      // Tarayıcıda atıf MapLibre'nin kendi satırıyla ikinci kez yazılmaz.
      attributionEnabled: !kIsWeb,
      tiltGesturesEnabled: false,
      onMapCreated: (controller) {
        _controller = controller;
        controller.onFeatureTapped.add((_, _, id, layerId, _) {
          if (mounted && layerId.startsWith('places')) widget.onPlaceTap(id);
        });
      },
      onStyleLoadedCallback: () => unawaited(_onStyleLoaded()),
    );
  }
}

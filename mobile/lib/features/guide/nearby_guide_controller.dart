import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/settings/locale_controller.dart';
import '../../l10n/app_localizations.dart';
import '../discover/data/place.dart';
import '../discover/discover_providers.dart';
import '../location/location_controller.dart';
import '../location/location_service.dart';
import 'geofence.dart';
import 'guide_narration.dart';
import 'guide_notifier.dart';
import 'guide_playback.dart';

class NearbyGuideState {
  const NearbyGuideState({this.enabled = false, this.place});

  final bool enabled;

  /// Son yaklaşılan mekân.
  final Place? place;
}

final nearbyGuideProvider = NotifierProvider<NearbyGuideController, NearbyGuideState>(
  NearbyGuideController.new,
);

/// Gezi ve kültür mekânlarına yaklaşınca bildirim gönderir ve
/// çalınabiliyorsa anlatımı başlatır.
class NearbyGuideController extends Notifier<NearbyGuideState> {
  final _tracker = GeofenceTracker();

  AppLocalizations get _l10n =>
      lookupAppLocalizations(ref.read(localeProvider) ?? const Locale('tr'));

  @override
  NearbyGuideState build() {
    ref.listen(locationProvider, (_, location) {
      if (!state.enabled) return;
      if (!location.active) {
        _tracker.reset();
        state = const NearbyGuideState();
      } else if (location.fix case final fix?) {
        _check(fix);
      }
    });
    // Mekânlar konumdan sonra yüklenirse eldeki konum yeniden denenir.
    ref.listen(placesProvider, (_, _) {
      final fix = ref.read(locationProvider).fix;
      if (state.enabled && fix != null) _check(fix);
    });
    return const NearbyGuideState();
  }

  /// Konum izni verilmezse `false`.
  Future<bool> enable() async {
    final l10n = _l10n;
    final started = await ref
        .read(locationProvider.notifier)
        .start(
          notice: (
            title: l10n.nearbyGuide,
            text: l10n.nearbyRunning,
            channel: l10n.nearbyRunningChannel,
          ),
        );
    if (!started || !ref.mounted) return false;
    try {
      await ref.read(guideNotifierProvider).prepare();
    } catch (_) {
      // Bildirim kurulamazsa uyarı harita ekranında görünür.
    }
    if (!ref.mounted || !ref.read(locationProvider).active) return false;
    state = const NearbyGuideState(enabled: true);
    if (ref.read(locationProvider).fix case final fix?) _check(fix);
    return true;
  }

  Future<void> disable() async {
    _tracker.reset();
    state = const NearbyGuideState();
    // Kalıcı bildirimi kaldırır, haritadaki konum açık kalır.
    if (ref.read(locationProvider).active) await ref.read(locationProvider.notifier).start();
  }

  void _check(LocationFix fix) {
    final sights = (ref.read(placesProvider).value ?? const <Place>[]).where(
      (place) => place.category == PlaceCategory.sights,
    );
    final entered = _tracker.update(fix, sights);
    if (entered.isEmpty) return;
    state = NearbyGuideState(enabled: true, place: entered.first);
    for (final place in entered) {
      unawaited(_notify(place));
    }
    final narration = ref.read(guideNarrationProvider);
    final withAudio = entered.where((place) => canNarrate(place, narration)).firstOrNull;
    if (withAudio != null && !ref.read(guidePlaybackProvider).active) {
      unawaited(ref.read(guidePlaybackProvider.notifier).play(withAudio));
    }
  }

  Future<void> _notify(Place place) async {
    final l10n = _l10n;
    try {
      await ref
          .read(guideNotifierProvider)
          .show(
            placeId: place.id,
            title: l10n.nearbyTitle(place.name.of(l10n.localeName)),
            body: l10n.nearbyBody,
            channel: l10n.nearbyGuide,
          );
    } catch (_) {
      // Uyarı harita ekranında zaten görünür.
    }
  }
}

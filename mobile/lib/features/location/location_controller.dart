import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'location_service.dart';

class LocationState {
  const LocationState({this.active = false, this.access, this.fix});

  final bool active;

  /// Son izin isteğinin sonucu; henüz istenmediyse `null`.
  final LocationAccess? access;

  /// Yalnızca son konum tutulur, geçmiş saklanmaz (KVKK).
  final LocationFix? fix;
}

final locationProvider = NotifierProvider<LocationController, LocationState>(
  LocationController.new,
);

class LocationController extends Notifier<LocationState> {
  StreamSubscription<LocationFix>? _subscription;

  LocationService get _service => ref.read(locationServiceProvider);

  @override
  LocationState build() {
    ref.onDispose(() => _subscription?.cancel());
    return const LocationState();
  }

  /// Gerekirse izin ister. [notice] verilirse Android'de arka planda da sürer.
  Future<bool> start({ForegroundNotice? notice}) async {
    LocationAccess access;
    try {
      access = await _service.requestAccess();
    } catch (_) {
      access = LocationAccess.denied;
    }
    if (!ref.mounted) return false;
    if (access != LocationAccess.granted) {
      _cancel();
      state = LocationState(access: access);
      return false;
    }
    _cancel();
    state = LocationState(active: true, access: access, fix: state.fix);
    _subscription = _service
        .watch(notice: notice)
        .listen(
          (fix) => state = LocationState(active: true, access: LocationAccess.granted, fix: fix),
          onError: (Object _) {
            // İzin veya konum servisi sonradan kapatıldı.
            _cancel();
            state = const LocationState(access: LocationAccess.serviceOff);
          },
        );
    return true;
  }

  void stop() {
    _cancel();
    state = const LocationState();
  }

  /// İptal beklenmez: geolocator yeni ayarla dinlemeye hemen izin verir.
  void _cancel() {
    unawaited(_subscription?.cancel());
    _subscription = null;
  }
}

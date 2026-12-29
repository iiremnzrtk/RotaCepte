import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../../core/geo/geo_point.dart';

enum LocationAccess { granted, denied, deniedForever, serviceOff }

class LocationFix {
  const LocationFix(this.point, {required this.accuracyMeters});

  final GeoPoint point;
  final double accuracyMeters;
}

/// Android'de ekran kapalıyken konum almayı sürdüren kalıcı bildirimin metni.
typedef ForegroundNotice = ({String title, String text, String channel});

abstract interface class LocationService {
  Future<LocationAccess> requestAccess();

  Stream<LocationFix> watch({ForegroundNotice? notice});

  Future<void> openSettings();
}

final locationServiceProvider = Provider<LocationService>((ref) => const DeviceLocationService());

class DeviceLocationService implements LocationService {
  const DeviceLocationService();

  @override
  Future<LocationAccess> requestAccess() async {
    if (!await Geolocator.isLocationServiceEnabled()) return LocationAccess.serviceOff;
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
    return switch (permission) {
      LocationPermission.always || LocationPermission.whileInUse => LocationAccess.granted,
      LocationPermission.deniedForever => LocationAccess.deniedForever,
      _ => LocationAccess.denied,
    };
  }

  @override
  Stream<LocationFix> watch({ForegroundNotice? notice}) =>
      Geolocator.getPositionStream(locationSettings: _settings(notice)).map(
        (position) => LocationFix(
          GeoPoint(position.latitude, position.longitude),
          accuracyMeters: position.accuracy,
        ),
      );

  static LocationSettings _settings(ForegroundNotice? notice) {
    const distanceFilter = 10;
    if (kIsWeb) return const LocationSettings(distanceFilter: distanceFilter);
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => AndroidSettings(
        distanceFilter: distanceFilter,
        intervalDuration: const Duration(seconds: 5),
        foregroundNotificationConfig: notice == null
            ? null
            : ForegroundNotificationConfig(
                notificationTitle: notice.title,
                notificationText: notice.text,
                notificationChannelName: notice.channel,
                setOngoing: true,
              ),
      ),
      // UIBackgroundModes tanımlı değil; arka plan güncellemesi istenirse iOS uygulamayı kapatır.
      TargetPlatform.iOS => AppleSettings(
        distanceFilter: distanceFilter,
        allowBackgroundLocationUpdates: false,
      ),
      _ => const LocationSettings(distanceFilter: distanceFilter),
    };
  }

  @override
  Future<void> openSettings() async {
    await (await Geolocator.isLocationServiceEnabled()
        ? Geolocator.openAppSettings()
        : Geolocator.openLocationSettings());
  }
}

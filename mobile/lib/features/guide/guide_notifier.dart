import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

abstract interface class GuideNotifier {
  /// Bildirim iznini ister. Reddedilirse uyarı yalnızca harita ekranında görünür.
  Future<void> prepare();

  Future<void> show({
    required String placeId,
    required String title,
    required String body,
    required String channel,
  });

  /// Dokunulan bildirimin mekân kimliği.
  Stream<String> get taps;
}

final guideNotifierProvider = Provider<GuideNotifier>((ref) {
  final notifier = LocalGuideNotifier();
  ref.onDispose(notifier.dispose);
  return notifier;
});

final guideNotificationTapsProvider = StreamProvider<String>(
  (ref) => ref.watch(guideNotifierProvider).taps,
);

class LocalGuideNotifier implements GuideNotifier {
  final _plugin = FlutterLocalNotificationsPlugin();
  final _taps = StreamController<String>.broadcast();
  bool _ready = false;

  // Tarayıcı önizlemesinde bildirim gönderilmez.
  static bool get _supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  Stream<String> get taps => _taps.stream;

  void dispose() => _taps.close();

  @override
  Future<void> prepare() async {
    if (!_supported) return;
    if (!_ready) {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('ic_stat_guide'),
          iOS: DarwinInitializationSettings(),
        ),
        onDidReceiveNotificationResponse: (response) {
          if (response.payload case final placeId?) _taps.add(placeId);
        },
      );
      _ready = true;
    }
    await _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  }

  @override
  Future<void> show({
    required String placeId,
    required String title,
    required String body,
    required String channel,
  }) async {
    if (!_ready) return;
    await _plugin.show(
      id: placeId.hashCode & 0x7fffffff,
      title: title,
      body: body,
      payload: placeId,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          'nearby_guide',
          channel,
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: const DarwinNotificationDetails(),
      ),
    );
  }
}

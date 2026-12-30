import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

import '../discover/data/place.dart';
import '../offline/offline_controller.dart';
import 'guide_narration.dart';

/// Ses çalar. Testlerde sahtesiyle değiştirilir.
abstract interface class GuideAudio {
  Future<Duration?> load(Uri source);
  Future<void> play();
  Future<void> pause();
  Future<void> seekToStart();
  Stream<Duration> get positions;
  Stream<void> get completed;
  Future<void> dispose();
}

class JustAudioGuide implements GuideAudio {
  final _player = AudioPlayer();

  @override
  Future<Duration?> load(Uri source) => _player.setAudioSource(AudioSource.uri(source));

  // just_audio'nun play() sonucu kayıt bitince tamamlanır, beklenmez.
  @override
  Future<void> play() async => unawaited(_player.play());

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> seekToStart() => _player.seek(Duration.zero);

  @override
  Stream<Duration> get positions => _player.positionStream;

  @override
  Stream<void> get completed =>
      _player.processingStateStream.where((state) => state == ProcessingState.completed);

  @override
  Future<void> dispose() => _player.dispose();
}

final guideAudioProvider = Provider<GuideAudio>((ref) {
  final audio = JustAudioGuide();
  ref.onDispose(audio.dispose);
  return audio;
});

class GuidePlaybackState {
  const GuidePlaybackState({
    this.placeId,
    this.playing = false,
    this.preparing = false,
    this.position = Duration.zero,
    this.total,
    this.failed = false,
  });

  final String? placeId;
  final bool playing;

  /// Sunucu kaydı hazırlıyor; ses henüz başlamadı.
  final bool preparing;
  final Duration position;
  final Duration? total;
  final bool failed;

  bool get active => playing || preparing;

  GuidePlaybackState copyWith({bool? playing, Duration? position}) => GuidePlaybackState(
    placeId: placeId,
    playing: playing ?? this.playing,
    position: position ?? this.position,
    total: total,
  );
}

final guidePlaybackProvider = NotifierProvider<GuidePlayback, GuidePlaybackState>(
  GuidePlayback.new,
);

/// Aynı anda tek mekânın anlatımı çalar. Sahte veride kayıt olmadığından
/// yalnızca süre ilerler.
class GuidePlayback extends Notifier<GuidePlaybackState> {
  Timer? _preview;
  final _subscriptions = <StreamSubscription<void>>[];
  int _request = 0;

  @override
  GuidePlaybackState build() {
    ref.onDispose(_release);
    return const GuidePlaybackState();
  }

  Future<void> toggle(Place place) =>
      state.placeId == place.id && state.active ? pause() : play(place);

  Future<void> play(Place place) async {
    final request = ++_request;
    final resuming = state.placeId == place.id && !state.failed;
    try {
      if (resuming && _subscriptions.isNotEmpty) {
        state = state.copyWith(playing: true);
        await ref.read(guideAudioProvider).play();
        return;
      }
      var source = await _offlineFile(place);
      if (!ref.mounted || request != _request) return;
      final narration = ref.read(guideNarrationProvider);
      if (source == null && narration != null) {
        _silence();
        state = GuidePlaybackState(placeId: place.id, preparing: true);
        source = await narration.prepare(place.id, language: ref.read(guideLanguageProvider));
        if (!ref.mounted || request != _request) return;
      }
      source ??= place.audioGuideUrl;
      if (source == null) {
        _playPreview(place, resuming: resuming);
        return;
      }
      final audio = ref.read(guideAudioProvider);
      _release();
      state = GuidePlaybackState(placeId: place.id, playing: true, total: place.audioGuide);
      final total = await audio.load(source);
      if (!ref.mounted || request != _request) return;
      state = GuidePlaybackState(
        placeId: place.id,
        playing: true,
        total: total ?? place.audioGuide,
      );
      _subscriptions
        ..add(audio.positions.listen((position) => state = state.copyWith(position: position)))
        ..add(audio.completed.listen((_) => _complete(audio)));
      await audio.play();
    } catch (_) {
      if (!ref.mounted || request != _request) return;
      _release();
      state = GuidePlaybackState(placeId: place.id, failed: true);
    }
  }

  Future<void> pause() async {
    _request++;
    _preview?.cancel();
    if (state.preparing) {
      state = const GuidePlaybackState();
      return;
    }
    if (!state.playing) return;
    state = state.copyWith(playing: false);
    if (_subscriptions.isNotEmpty) await ref.read(guideAudioProvider).pause();
  }

  /// [placeId] çalıyorsa durdurur ve başa alır.
  Future<void> stop(String placeId) async {
    if (!ref.mounted || state.placeId != placeId) return;
    await pause();
    _release();
    if (ref.mounted) state = const GuidePlaybackState();
  }

  Future<Uri?> _offlineFile(Place place) async {
    try {
      final offline = await ref.read(offlineProvider.future);
      final file = offline.audioFile(place.id);
      if (file != null) return Uri.file(file);
    } catch (_) {
      // Yerel depo okunamazsa internetten çalınır.
    }
    return null;
  }

  Future<void> _complete(GuideAudio audio) async {
    await audio.pause();
    await audio.seekToStart();
    if (ref.mounted) state = state.copyWith(playing: false, position: Duration.zero);
  }

  void _playPreview(Place place, {required bool resuming}) {
    final total = place.audioGuide;
    if (total == null) return;
    _silence();
    final start = resuming && state.position < total ? state.position : Duration.zero;
    state = GuidePlaybackState(placeId: place.id, playing: true, position: start, total: total);
    _preview = Timer.periodic(const Duration(seconds: 1), (timer) {
      final position = state.position + const Duration(seconds: 1);
      if (position >= total) timer.cancel();
      state = state.copyWith(position: position, playing: position < total);
    });
  }

  /// Çalan başka bir anlatım varsa susturur.
  void _silence() {
    if (_subscriptions.isNotEmpty) unawaited(ref.read(guideAudioProvider).pause());
    _release();
  }

  void _release() {
    _preview?.cancel();
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    _subscriptions.clear();
  }
}

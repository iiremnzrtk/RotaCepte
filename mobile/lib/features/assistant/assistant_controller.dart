import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_controller.dart';
import '../guide/guide_playback.dart';
import '../location/location_controller.dart';
import 'data/assistant_service.dart';
import 'data/voice.dart';

enum AssistantMode { chat, translate }

enum VoicePhase { idle, recording, transcribing }

/// Sohbetin altında gösterilen, iletiye bağlı olmayan uyarılar.
enum VoiceProblem { microphoneDenied, nothingHeard, noVoiceForLanguage }

class AssistantMessage {
  const AssistantMessage({
    required this.id,
    required this.mode,
    required this.fromUser,
    required this.text,
    required this.language,
    this.sources = const [],
  });

  final int id;
  final AssistantMode mode;
  final bool fromUser;
  final String text;
  final String language;
  final List<ChatSource> sources;
}

class AssistantState {
  const AssistantState({
    this.mode = AssistantMode.chat,
    this.from = 'tr',
    this.to = 'en',
    this.messages = const [],
    this.sending = false,
    this.error,
    this.voice = VoicePhase.idle,
    this.recorded = Duration.zero,
    this.problem,
    this.speakingId,
  });

  final AssistantMode mode;

  /// Çeviri yönü.
  final String from;
  final String to;
  final List<AssistantMessage> messages;
  final bool sending;

  /// Son iletinin yanıtı alınamadıysa nedeni; ileti yeniden gönderilebilir.
  final Object? error;
  final VoicePhase voice;
  final Duration recorded;

  /// [VoiceProblem] veya sesin yazıya çevrilmesindeki hata.
  final Object? problem;

  /// Seslendirilen ileti.
  final int? speakingId;

  bool get busy => sending || voice != VoicePhase.idle;

  AssistantState copyWith({
    AssistantMode? mode,
    String? from,
    String? to,
    List<AssistantMessage>? messages,
    bool? sending,
    Object? Function()? error,
    VoicePhase? voice,
    Duration? recorded,
    Object? Function()? problem,
    int? Function()? speakingId,
  }) => AssistantState(
    mode: mode ?? this.mode,
    from: from ?? this.from,
    to: to ?? this.to,
    messages: messages ?? this.messages,
    sending: sending ?? this.sending,
    error: error == null ? this.error : error(),
    voice: voice ?? this.voice,
    recorded: recorded ?? this.recorded,
    problem: problem == null ? this.problem : problem(),
    speakingId: speakingId == null ? this.speakingId : speakingId(),
  );
}

final assistantProvider = NotifierProvider<AssistantController, AssistantState>(
  AssistantController.new,
);

/// Konuşma yalnızca bellekte tutulur; hesap değişince silinir.
class AssistantController extends Notifier<AssistantState> {
  static const maxRecording = Duration(seconds: 60);

  /// API'nin ileti uzunluğu sınırları.
  static int maxLength(AssistantMode mode) => mode == AssistantMode.chat ? 1000 : 2000;

  Timer? _clock;
  int _nextId = 0;
  int _speech = 0;

  /// Yanıtı beklenen iletinin sesle sorulup sorulmadığı ve yanıt dili.
  ({bool spoken, String language})? _pending;

  @override
  AssistantState build() {
    ref.watch(signedInEmailProvider);
    final recorder = ref.watch(voiceRecorderProvider);
    final speech = ref.watch(speechOutputProvider);
    ref.onDispose(() {
      if (_clock != null) unawaited(_quietly(recorder.cancel));
      _clock?.cancel();
      _clock = null;
      if (_speech > 0) unawaited(_quietly(speech.stop));
    });
    return const AssistantState();
  }

  void setMode(AssistantMode mode) {
    if (state.busy) return;
    state = state.copyWith(mode: mode, error: () => null, problem: () => null);
  }

  /// Aynı dil iki tarafta seçilirse yön ters çevrilir.
  void setFrom(String language) =>
      state = state.copyWith(from: language, to: language == state.to ? state.from : state.to);

  void setTo(String language) =>
      state = state.copyWith(to: language, from: language == state.from ? state.to : state.from);

  void swapLanguages() => state = state.copyWith(from: state.to, to: state.from);

  /// [language] sohbette yanıt dilidir; çeviride seçili yön geçerlidir.
  Future<void> send(String text, {required String language, bool spoken = false}) async {
    var trimmed = text.trim();
    if (trimmed.isEmpty || state.busy) return;
    final limit = maxLength(state.mode);
    if (trimmed.length > limit) trimmed = trimmed.substring(0, limit);
    final chat = state.mode == AssistantMode.chat;
    _add(
      AssistantMessage(
        id: _nextId++,
        mode: state.mode,
        fromUser: true,
        text: trimmed,
        language: chat ? language : state.from,
      ),
    );
    _pending = (spoken: spoken, language: chat ? language : state.to);
    await _answer();
  }

  /// Yanıtı alınamayan son iletiyi yeniden gönderir.
  Future<void> retry() async {
    if (state.busy || state.error == null) return;
    await _answer();
  }

  Future<void> _answer() async {
    final question = state.messages.last;
    final (:spoken, :language) = _pending!;
    final service = ref.read(assistantServiceProvider);
    state = state.copyWith(sending: true, error: () => null, problem: () => null);
    try {
      final ChatAnswer answer;
      if (question.mode == AssistantMode.chat) {
        answer = await service.chat(
          message: question.text,
          history: _history(question),
          language: language,
          // Konum yalnızca kullanıcı haritada açtıysa bilinir, burada istenmez.
          location: ref.read(locationProvider).fix?.point,
        );
      } else {
        answer = (
          text: await service.translate(question.text, from: question.language, to: language),
          sources: const [],
        );
      }
      if (!ref.mounted) return;
      final message = AssistantMessage(
        id: _nextId++,
        mode: question.mode,
        fromUser: false,
        text: answer.text,
        language: language,
        sources: answer.sources,
      );
      state = state.copyWith(sending: false);
      _add(message);
      if (spoken) await speak(message);
    } catch (error) {
      debugPrint('Asistan yanıtı alınamadı: $error');
      if (ref.mounted) state = state.copyWith(sending: false, error: () => error);
    }
  }

  /// Yanıtsız kalan sorular geçmişe girmez.
  List<ChatTurn> _history(AssistantMessage question) {
    final chat = [
      for (final message in state.messages)
        if (message.mode == AssistantMode.chat && message.id != question.id) message,
    ];
    return [
      for (final (i, message) in chat.indexed)
        if (!message.fromUser || (i + 1 < chat.length && !chat[i + 1].fromUser))
          (fromUser: message.fromUser, text: message.text),
    ];
  }

  Future<void> startRecording({required String language}) async {
    if (state.busy) return;
    // İzin penceresi açıkken ikinci dokunuş yeni kayıt başlatmasın.
    state = state.copyWith(
      voice: VoicePhase.recording,
      recorded: Duration.zero,
      problem: () => null,
    );
    await stopSpeaking();
    await _quietly(ref.read(guidePlaybackProvider.notifier).pause);
    final recorder = ref.read(voiceRecorderProvider);
    var granted = false;
    try {
      granted = await recorder.start();
    } catch (error) {
      debugPrint('Mikrofon açılamadı: $error');
    }
    if (!ref.mounted || state.voice != VoicePhase.recording) {
      if (granted) await _quietly(recorder.cancel);
      return;
    }
    if (!granted) {
      state = state.copyWith(voice: VoicePhase.idle, problem: () => VoiceProblem.microphoneDenied);
      return;
    }
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      state = state.copyWith(recorded: state.recorded + const Duration(seconds: 1));
      if (state.recorded >= maxRecording) unawaited(finishRecording(language: language));
    });
  }

  Future<void> cancelRecording() async {
    if (state.voice != VoicePhase.recording) return;
    _stopClock();
    state = state.copyWith(voice: VoicePhase.idle);
    await _quietly(ref.read(voiceRecorderProvider).cancel);
  }

  /// Kaydı yazıya çevirir ve gönderir. [language] sohbette konuşulan dildir.
  Future<void> finishRecording({required String language}) async {
    // Saat yoksa mikrofon henüz açılmamıştır.
    if (state.voice != VoicePhase.recording || _clock == null) return;
    _stopClock();
    state = state.copyWith(voice: VoicePhase.transcribing);
    final spokenLanguage = state.mode == AssistantMode.chat ? language : state.from;
    try {
      final Uint8List wav = await ref.read(voiceRecorderProvider).stop();
      if (!ref.mounted) return;
      final text = await ref
          .read(assistantServiceProvider)
          .transcribe(wav, language: spokenLanguage);
      if (!ref.mounted) return;
      state = state.copyWith(
        voice: VoicePhase.idle,
        problem: () => text.trim().isEmpty ? VoiceProblem.nothingHeard : null,
      );
      await send(text, language: language, spoken: true);
    } catch (error) {
      debugPrint('Ses yazıya çevrilemedi: $error');
      if (ref.mounted) state = state.copyWith(voice: VoicePhase.idle, problem: () => error);
    }
  }

  Future<void> toggleSpeech(AssistantMessage message) =>
      state.speakingId == message.id ? stopSpeaking() : speak(message);

  Future<void> speak(AssistantMessage message) async {
    final request = ++_speech;
    final speech = ref.read(speechOutputProvider);
    state = state.copyWith(speakingId: () => message.id, problem: () => null);
    Object? problem;
    try {
      await ref.read(guidePlaybackProvider.notifier).pause();
      await speech.stop();
      if (!ref.mounted || request != _speech) return;
      await speech.speak(message.text, language: message.language);
    } catch (error) {
      debugPrint('Yanıt seslendirilemedi: $error');
      problem = VoiceProblem.noVoiceForLanguage;
    }
    if (!ref.mounted || request != _speech) return;
    state = state.copyWith(speakingId: () => null, problem: () => problem);
  }

  Future<void> stopSpeaking() async {
    if (state.speakingId == null) return;
    _speech++;
    state = state.copyWith(speakingId: () => null);
    await _quietly(ref.read(speechOutputProvider).stop);
  }

  void _add(AssistantMessage message) =>
      state = state.copyWith(messages: [...state.messages, message]);

  void _stopClock() {
    _clock?.cancel();
    _clock = null;
  }

  static Future<void> _quietly(Future<void> Function() action) async {
    try {
      await action();
    } catch (error) {
      debugPrint('Ses denetimi başarısız: $error');
    }
  }
}

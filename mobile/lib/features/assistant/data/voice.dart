import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:record/record.dart';

/// Mikrofon. Testlerde sahtesiyle değiştirilir.
abstract interface class VoiceRecorder {
  /// Gerekirse izin ister; izin yoksa `false`.
  Future<bool> start();

  /// Kaydı bitirir ve WAV olarak döndürür.
  Future<Uint8List> stop();

  /// Kaydı atar.
  Future<void> cancel();

  Future<void> dispose();
}

/// Ses yalnızca bellekte tutulur, cihaza dosya yazılmaz.
class MicrophoneRecorder implements VoiceRecorder {
  static const _sampleRate = 16000;

  final _recorder = AudioRecorder();
  BytesBuilder _samples = BytesBuilder();
  StreamSubscription<Uint8List>? _subscription;
  Completer<void>? _closed;

  @override
  Future<bool> start() async {
    if (!await _recorder.hasPermission()) return false;
    final samples = _samples = BytesBuilder();
    final closed = _closed = Completer<void>();
    final stream = await _recorder.startStream(
      const RecordConfig(encoder: AudioEncoder.pcm16bits, sampleRate: _sampleRate, numChannels: 1),
    );
    _subscription = stream.listen(
      samples.add,
      onDone: () {
        if (!closed.isCompleted) closed.complete();
      },
    );
    return true;
  }

  @override
  Future<Uint8List> stop() async {
    await _recorder.stop();
    // Son parçalar akış kapanırken gelir.
    await _closed?.future.timeout(const Duration(seconds: 1), onTimeout: () {});
    await _subscription?.cancel();
    return wavFromPcm16(_samples.takeBytes(), sampleRate: _sampleRate);
  }

  @override
  Future<void> cancel() async {
    await _subscription?.cancel();
    _samples.clear();
    await _recorder.cancel();
  }

  @override
  Future<void> dispose() => _recorder.dispose();
}

/// Tek kanallı 16 bit örneklerin başına WAV başlığı ekler.
Uint8List wavFromPcm16(Uint8List samples, {required int sampleRate}) {
  final header = ByteData(44);
  void tag(int offset, String text) {
    for (final (i, unit) in text.codeUnits.indexed) {
      header.setUint8(offset + i, unit);
    }
  }

  tag(0, 'RIFF');
  header.setUint32(4, 36 + samples.length, Endian.little);
  tag(8, 'WAVE');
  tag(12, 'fmt ');
  header
    ..setUint32(16, 16, Endian.little)
    ..setUint16(20, 1, Endian.little)
    ..setUint16(22, 1, Endian.little)
    ..setUint32(24, sampleRate, Endian.little)
    ..setUint32(28, sampleRate * 2, Endian.little)
    ..setUint16(32, 2, Endian.little)
    ..setUint16(34, 16, Endian.little);
  tag(36, 'data');
  header.setUint32(40, samples.length, Endian.little);
  return (BytesBuilder()
        ..add(header.buffer.asUint8List())
        ..add(samples))
      .takeBytes();
}

final voiceRecorderProvider = Provider<VoiceRecorder>((ref) {
  final recorder = MicrophoneRecorder();
  ref.onDispose(recorder.dispose);
  return recorder;
});

/// Metni seslendirir. Testlerde sahtesiyle değiştirilir.
abstract interface class SpeechOutput {
  /// Sesleri önceden yükletir; okumayı başlatmaz.
  Future<void> prepare();

  /// Okuma bitince tamamlanır. Cihazda dilin sesi yoksa hata verir.
  Future<void> speak(String text, {required String language});

  Future<void> stop();
}

/// API'de serbest metin seslendirme ucu olmadığından cihazın kendi sesi kullanılır.
class DeviceSpeech implements SpeechOutput {
  static const _locales = {
    'tr': 'tr-TR',
    'en': 'en-US',
    'de': 'de-DE',
    'fr': 'fr-FR',
    'es': 'es-ES',
    'ar': 'ar-SA',
    'ru': 'ru-RU',
  };

  final _tts = FlutterTts();

  @override
  Future<void> speak(String text, {required String language}) async {
    final locale = await _available(_locales[language] ?? language);
    await _tts.awaitSpeakCompletion(true);
    await _tts.setLanguage(locale);
    await _tts.speak(text, focus: true);
  }

  @override
  Future<void> prepare() async {
    if (kIsWeb) await _tts.getLanguages;
  }

  /// Tarayıcı sesleri ilk istekten sonra, bazen saniyeler içinde yükler ve dili
  /// `tr_TR` diye de yazabilir.
  Future<String> _available(String locale) async {
    if (await _tts.isLanguageAvailable(locale) == true) return locale;
    for (var wait = 0; kIsWeb && wait < 16; wait++) {
      final names = (await _tts.getLanguages as List<Object?>? ?? const []).cast<String>();
      for (final name in names) {
        if (name.replaceAll('_', '-').toLowerCase() == locale.toLowerCase()) return name;
      }
      if (names.isNotEmpty) break;
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
    throw UnsupportedError('Cihazda $locale sesi yok');
  }

  @override
  Future<void> stop() async => _tts.stop();
}

final speechOutputProvider = Provider<SpeechOutput>((ref) {
  final speech = DeviceSpeech();
  ref.onDispose(speech.stop);
  return speech;
});

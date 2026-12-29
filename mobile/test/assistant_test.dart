import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rotacepte/core/geo/geo_point.dart';
import 'package:rotacepte/core/network/api_client.dart';
import 'package:rotacepte/features/assistant/data/assistant_service.dart';

import 'support.dart';

class FakeAssistant implements AssistantService {
  Object? error;
  Object? voiceError;
  String heard = 'Müze açık mı?';
  final questions = <({String text, List<ChatTurn> history, String language})>[];
  final translations = <({String text, String from, String to})>[];
  final voiceLanguages = <String>[];

  @override
  Future<ChatAnswer> chat({
    required String message,
    required List<ChatTurn> history,
    required String language,
    GeoPoint? location,
  }) async {
    questions.add((text: message, history: history, language: language));
    if (error case final error?) throw error;
    return (text: 'Yanıt: $message', sources: const [(id: 'kent-muzesi', name: 'Kaynak Müze')]);
  }

  @override
  Future<String> translate(String text, {required String from, required String to}) async {
    translations.add((text: text, from: from, to: to));
    return 'Çevrildi: $text';
  }

  @override
  Future<String> transcribe(Uint8List wav, {required String language}) async {
    voiceLanguages.add(language);
    if (voiceError case final error?) throw error;
    return heard;
  }
}

void main() {
  late FakeAssistant assistant;
  late FakeRecorder recorder;
  late FakeSpeech speech;

  setUp(() {
    assistant = FakeAssistant();
    recorder = FakeRecorder();
    speech = FakeSpeech();
  });

  Future<void> open(WidgetTester tester) async {
    await pumpApp(
      tester,
      token: sessionToken,
      assistant: assistant,
      recorder: recorder,
      speech: speech,
    );
    await tapText(tester, 'AI Asistan');
  }

  Future<void> ask(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField), text);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Gönder'));
    await tester.pumpAndSettle();
  }

  testWidgets('soru, yanıt, geçmiş ve kaynak mekân', (tester) async {
    await open(tester);
    await ask(tester, 'Merhaba');
    expect(find.text('Yanıt: Merhaba'), findsOneWidget);
    await ask(tester, 'Peki müze?');
    expect(assistant.questions.last.history, [
      (fromUser: true, text: 'Merhaba'),
      (fromUser: false, text: 'Yanıt: Merhaba'),
    ]);
    await tester.tap(find.text('Kaynak Müze').last);
    await tester.pumpAndSettle();
    expect(find.text('Çalışma saatleri'), findsOneWidget);
  });

  testWidgets('hata açıklanır, yeniden denenince soru iki kez yazılmaz', (tester) async {
    await open(tester);
    assistant.error = const ApiException(429);
    await ask(tester, 'Merhaba');
    expect(find.textContaining('çok fazla istek'), findsOneWidget);
    assistant.error = null;
    await tapText(tester, 'Yeniden dene');
    expect(find.text('Merhaba'), findsOneWidget);
    expect(find.text('Yanıt: Merhaba'), findsOneWidget);
    expect(find.textContaining('çok fazla istek'), findsNothing);
  });

  testWidgets('yanıtsız kalan soru geçmişe girmez', (tester) async {
    await open(tester);
    assistant.error = const ApiException(503);
    await ask(tester, 'Birinci');
    assistant.error = null;
    await ask(tester, 'İkinci');
    expect(assistant.questions.last.history, isEmpty);
  });

  testWidgets('çeviri yönü değişir ve sohbet geçmişine karışmaz', (tester) async {
    await open(tester);
    await tapText(tester, 'Çeviri');
    await ask(tester, 'Merhaba');
    expect(find.text('Çevrildi: Merhaba'), findsOneWidget);
    await tester.tap(find.byTooltip('Dillerin yerini değiştir'));
    await tester.pumpAndSettle();
    await ask(tester, 'Hello');
    expect(assistant.translations, [
      (text: 'Merhaba', from: 'tr', to: 'en'),
      (text: 'Hello', from: 'en', to: 'tr'),
    ]);
    await tester.tap(find.text('English').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Deutsch').last);
    await tester.pumpAndSettle();
    await ask(tester, 'Hallo');
    expect(assistant.translations.last, (text: 'Hallo', from: 'de', to: 'tr'));
    await tapText(tester, 'Soru sor');
    await ask(tester, 'Soru');
    expect(assistant.questions.single.history, isEmpty);
  });

  testWidgets('sesle sorulan soru gönderilir, yanıt seslendirilir', (tester) async {
    await open(tester);
    await tester.tap(find.byTooltip('Sesle sor'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Dinleniyor, 0:02'), findsOneWidget);
    await tester.tap(find.byTooltip('Kaydı bitir ve gönder'));
    await tester.pumpAndSettle();
    expect(assistant.voiceLanguages, ['tr']);
    expect(find.text('Müze açık mı?'), findsOneWidget);
    expect(speech.spoken.single, (text: 'Yanıt: Müze açık mı?', language: 'tr'));
    expect(find.text('Durdur'), findsOneWidget);
    speech.finish();
    await tester.pumpAndSettle();
    expect(find.text('Dinle'), findsOneWidget);
  });

  testWidgets('yazılı sorunun yanıtı yalnızca istenince okunur', (tester) async {
    await open(tester);
    await ask(tester, 'Merhaba');
    expect(speech.spoken, isEmpty);
    await tapText(tester, 'Dinle');
    expect(speech.spoken, hasLength(1));
    await tapText(tester, 'Durdur');
    speech.available = false;
    await tapText(tester, 'Dinle');
    expect(find.textContaining('seslendirilemedi'), findsOneWidget);
  });

  testWidgets('kayıt silinir, 60 saniyede kendiliğinden biter', (tester) async {
    await open(tester);
    await tester.tap(find.byTooltip('Sesle sor'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.byTooltip('Kaydı sil'));
    await tester.pumpAndSettle();
    expect(recorder.cancelled, 1);
    expect(assistant.voiceLanguages, isEmpty);

    await tester.tap(find.byTooltip('Sesle sor'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 60));
    await tester.pumpAndSettle();
    expect(assistant.voiceLanguages, hasLength(1));
  });

  testWidgets('mikrofon izni, sessizlik ve STT hatası açıklanır', (tester) async {
    await open(tester);
    Future<void> record() async {
      await tester.tap(find.byTooltip('Sesle sor'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.byTooltip('Kaydı bitir ve gönder'));
      await tester.pumpAndSettle();
    }

    recorder.granted = false;
    await tester.tap(find.byTooltip('Sesle sor'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Mikrofon açılamadı'), findsOneWidget);
    recorder.granted = true;
    assistant.heard = '';
    await record();
    expect(find.textContaining('Konuşma algılanmadı'), findsOneWidget);
    assistant.voiceError = const ApiException(503);
    await record();
    expect(find.textContaining('servisi şu an yanıt vermiyor'), findsOneWidget);
    expect(assistant.questions, isEmpty);
  });

  testWidgets('çıkış konuşmayı siler', (tester) async {
    await open(tester);
    await ask(tester, 'Gizli soru');
    await tapText(tester, 'Profil');
    await tapText(tester, 'Çıkış yap');
    await tester.enterText(find.byType(TextFormField).at(0), 'baska@ornek.com');
    await tester.enterText(find.byType(TextFormField).at(1), 'parola123');
    await tester.tap(find.widgetWithText(FilledButton, 'Giriş yap'));
    await tester.pumpAndSettle();
    await tapText(tester, 'AI Asistan');
    expect(find.text('Gizli soru'), findsNothing);
  });
}

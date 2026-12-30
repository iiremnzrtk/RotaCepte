import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:rotacepte/app.dart';
import 'package:rotacepte/core/geo/geo_point.dart';
import 'package:rotacepte/core/settings/locale_controller.dart';
import 'package:rotacepte/core/storage/token_storage.dart';
import 'package:rotacepte/features/assistant/data/assistant_service.dart';
import 'package:rotacepte/features/assistant/data/voice.dart';
import 'package:rotacepte/features/auth/auth_controller.dart';
import 'package:rotacepte/features/auth/data/auth_repository.dart';
import 'package:rotacepte/features/discover/data/place.dart';
import 'package:rotacepte/features/discover/data/place_repository.dart';
import 'package:rotacepte/features/guide/guide_narration.dart';
import 'package:rotacepte/features/guide/guide_notifier.dart';
import 'package:rotacepte/features/guide/guide_playback.dart';
import 'package:rotacepte/features/location/location_service.dart';
import 'package:rotacepte/features/manage/data/admin_repository.dart';
import 'package:rotacepte/features/manage/data/business_repository.dart';
import 'package:rotacepte/features/map/city_map.dart';
import 'package:rotacepte/features/offline/data/map_region_downloader.dart';
import 'package:rotacepte/features/offline/data/offline_pack.dart';
import 'package:rotacepte/features/offline/data/pack_store.dart';
import 'package:rotacepte/features/planner/data/route_repository.dart';
import 'package:rotacepte/features/reviews/data/review_photo.dart';
import 'package:rotacepte/features/reviews/data/review_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MemoryTokenStorage implements TokenStorage {
  String? token;

  @override
  Future<String?> read() async => token;

  @override
  Future<void> write(String value) async => token = value;

  @override
  Future<void> clear() async => token = null;
}

Future<MemoryTokenStorage> pumpApp(
  WidgetTester tester, {
  String? locale = 'tr',
  String? token,
  double textScale = 1,
  FakeLocationService? location,
  FakeGuideNotifier? notifier,
  PackStore? packStore,
  AssistantService? assistant,
  FakeRecorder? recorder,
  FakeSpeech? speech,
  RouteRepository? routes,
  MockPlaceRepository? places,
  MockReviewRepository? reviews,
  FakePhotoPicker? photos,
  FakeNarration? narration,
  FakeAudio? audio,
}) async {
  tester.view.physicalSize = const Size(360, 780);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  SharedPreferences.setMockInitialValues({'locale': ?locale});
  final preferences = await SharedPreferences.getInstance();
  final storage = MemoryTokenStorage()..token = token;
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(preferences),
        tokenStorageProvider.overrideWithValue(storage),
        authRepositoryProvider.overrideWithValue(MockAuthRepository(delay: Duration.zero)),
        placeRepositoryProvider.overrideWithValue(
          places ?? MockPlaceRepository(delay: Duration.zero),
        ),
        reviewRepositoryProvider.overrideWith(
          (ref) =>
              reviews ??
              MockReviewRepository(() => ref.read(signedInUserProvider)?.id, delay: Duration.zero),
        ),
        businessRepositoryProvider.overrideWith(
          (ref) => MockBusinessRepository(
            ref.watch(placeRepositoryProvider) as MockPlaceRepository,
            ref.watch(reviewRepositoryProvider) as MockReviewRepository,
            delay: Duration.zero,
          ),
        ),
        adminRepositoryProvider.overrideWith(
          (ref) => MockAdminRepository(
            ref.watch(placeRepositoryProvider) as MockPlaceRepository,
            ref.watch(reviewRepositoryProvider) as MockReviewRepository,
            delay: Duration.zero,
          ),
        ),
        photoPickerProvider.overrideWithValue(photos ?? FakePhotoPicker()),
        routeRepositoryProvider.overrideWithValue(
          routes ?? MockRouteRepository(delay: Duration.zero),
        ),
        assistantServiceProvider.overrideWithValue(
          assistant ?? const MockAssistantService(delay: Duration.zero),
        ),
        voiceRecorderProvider.overrideWithValue(recorder ?? FakeRecorder()),
        speechOutputProvider.overrideWithValue(speech ?? FakeSpeech()),
        locationServiceProvider.overrideWithValue(location ?? FakeLocationService()),
        guideNotifierProvider.overrideWithValue(notifier ?? FakeGuideNotifier()),
        guideNarrationProvider.overrideWithValue(narration),
        guideAudioProvider.overrideWithValue(audio ?? FakeAudio()),
        packStoreProvider.overrideWithValue(packStore),
        mapRegionDownloaderProvider.overrideWithValue(FakeMapRegions()),
        cityMapBuilderProvider.overrideWithValue(
          ({required places, required selected, required user, required onPlaceTap}) =>
              FakeMap(places: places, selected: selected, user: user, onPlaceTap: onPlaceTap),
        ),
      ],
      child: const RotaCepteApp(),
    ),
  );
  await tester.pumpAndSettle();
  return storage;
}

Future<void> tapText(WidgetTester tester, String text) async {
  if (find.text(text).evaluate().isEmpty) {
    final list = find.byWidgetPredicate(
      (widget) => widget is Scrollable && widget.axisDirection == AxisDirection.down,
    );
    await tester.scrollUntilVisible(find.text(text), 200, scrollable: list.first);
  }
  final finder = find.text(text).last;
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

String tokenFor(String email) =>
    'mock.${base64Url.encode(utf8.encode(jsonEncode({'sub': email, 'name': 'Deniz Kaya'})))}.unsigned';

final sessionToken = tokenFor('deniz@ornek.com');

/// 1x1 saydam PNG.
final tinyPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
);

class FakePhotoPicker implements PhotoPicker {
  Uint8List? photo = tinyPng;

  @override
  Future<Uint8List?> pick() async => photo;
}

class FakeLocationService implements LocationService {
  LocationAccess access = LocationAccess.granted;
  final fixes = StreamController<LocationFix>.broadcast();
  final notices = <ForegroundNotice?>[];

  void emit(double latitude, double longitude, {double accuracy = 10}) =>
      fixes.add(LocationFix(GeoPoint(latitude, longitude), accuracyMeters: accuracy));

  @override
  Future<LocationAccess> requestAccess() async => access;

  @override
  Stream<LocationFix> watch({ForegroundNotice? notice}) {
    notices.add(notice);
    return fixes.stream;
  }

  @override
  Future<void> openSettings() async {}
}

class FakeGuideNotifier implements GuideNotifier {
  final shown = <String>[];
  final tapped = StreamController<String>.broadcast();

  @override
  Stream<String> get taps => tapped.stream;

  @override
  Future<void> prepare() async {}

  @override
  Future<void> show({
    required String placeId,
    required String title,
    required String body,
    required String channel,
  }) async => shown.add(placeId);
}

class FakeMapRegions implements MapRegionDownloader {
  Object? error;
  GeoBounds? bounds;
  final deleted = <String>[];

  @override
  Future<({int id, int bytes})> download(
    String routeId,
    GeoBounds bounds, {
    required void Function(double fraction) onProgress,
  }) async {
    this.bounds = bounds;
    onProgress(0.5);
    if (error case final error?) throw error;
    return (id: 7, bytes: 2000000);
  }

  @override
  Future<void> deleteFor(String routeId) async => deleted.add(routeId);
}

class FakeAudio implements GuideAudio {
  final loaded = <Uri>[];
  final position = StreamController<Duration>.broadcast(sync: true);
  final done = StreamController<void>.broadcast(sync: true);
  bool playing = false;
  bool fail = false;

  @override
  Future<Duration?> load(Uri source) async {
    if (fail) throw StateError('bozuk kayıt');
    loaded.add(source);
    return const Duration(seconds: 90);
  }

  @override
  Future<void> play() async => playing = true;
  @override
  Future<void> pause() async => playing = false;
  @override
  Future<void> seekToStart() async {}
  @override
  Stream<Duration> get positions => position.stream;
  @override
  Stream<void> get completed => done.stream;
  @override
  Future<void> dispose() async {}
}

/// Anlatım, [ready] tamamlanınca hazır olur.
class FakeNarration implements GuideNarration {
  final asked = <({String placeId, String language})>[];
  Completer<void>? ready;
  Object? error;

  @override
  Future<Uri> prepare(String placeId, {required String language}) async {
    asked.add((placeId: placeId, language: language));
    await ready?.future;
    if (error case final error?) throw error;
    return Uri.parse('https://api.example/$placeId-$language');
  }
}

class FakeRecorder implements VoiceRecorder {
  bool granted = true;
  int cancelled = 0;

  @override
  Future<bool> start() async => granted;

  @override
  Future<Uint8List> stop() async => wavFromPcm16(Uint8List(4), sampleRate: 16000);

  @override
  Future<void> cancel() async => cancelled++;

  @override
  Future<void> dispose() async {}
}

/// Okuma, [finish] çağrılana kadar sürer.
class FakeSpeech implements SpeechOutput {
  final spoken = <({String text, String language})>[];
  bool available = true;
  Completer<void>? _current;

  void finish() => _current?.complete();

  @override
  Future<void> speak(String text, {required String language}) {
    if (!available) throw UnsupportedError('ses yok');
    spoken.add((text: text, language: language));
    return (_current = Completer<void>()).future;
  }

  @override
  Future<void> prepare() async {}

  int stopped = 0;

  @override
  Future<void> stop() async => stopped++;
}

/// Dosya sistemi olmadan çalışan depo.
class MemoryPackStore extends PackStore {
  MemoryPackStore([List<OfflinePack> initial = const []])
    : packs = {for (final pack in initial) pack.route.id: pack},
      super(root: () => throw UnimplementedError(), client: http.Client());

  final Map<String, OfflinePack> packs;

  @override
  Future<String> directoryOf(String routeId) async => '/$routeId';

  @override
  Future<List<OfflinePack>> load() async => packs.values.toList();

  @override
  Future<void> prepare(String routeId) async {}

  @override
  Future<void> commit(OfflinePack pack) async => packs[pack.route.id] = pack;

  @override
  Future<void> delete(String routeId) async => packs.remove(routeId);
}

class FakeMap extends StatelessWidget {
  const FakeMap({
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
  Widget build(BuildContext context) => const SizedBox.expand();
}

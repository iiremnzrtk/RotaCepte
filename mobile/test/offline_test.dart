import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rotacepte/features/assistant/data/voice.dart';
import 'package:rotacepte/features/discover/data/mock_places.dart';
import 'package:rotacepte/features/discover/data/place.dart';
import 'package:rotacepte/features/discover/data/place_repository.dart';
import 'package:rotacepte/features/discover/discover_providers.dart';
import 'package:rotacepte/core/network/api_client.dart';
import 'package:rotacepte/features/guide/guide_narration.dart';
import 'package:rotacepte/features/guide/guide_playback.dart';
import 'package:rotacepte/features/offline/data/map_region_downloader.dart';
import 'package:rotacepte/features/offline/data/offline_pack.dart';
import 'package:rotacepte/features/offline/data/pack_store.dart';
import 'package:rotacepte/features/offline/offline_controller.dart';
import 'package:rotacepte/features/profile/saved_routes.dart';

import 'support.dart';

Place withAudio(Place place) => Place.fromJson({
  ...place.toJson(),
  'audioGuideUrl': 'https://api.example/media/${place.id}.mp3',
});

class FakePlaces implements PlaceRepository {
  bool online = true;

  void _check() {
    if (!online) throw const SocketException('bağlantı yok');
  }

  @override
  Future<List<Place>> fetchPlaces() async {
    _check();
    return mockPlaces;
  }

  @override
  Future<Place?> fetchPlace(String id) async {
    _check();
    final place = mockPlaces.where((place) => place.id == id).firstOrNull;
    return place != null && place.category == PlaceCategory.sights ? withAudio(place) : place;
  }
}

const route = SavedRoute(
  id: 'liman-kale',
  name: LocalizedText(tr: 'Tur', en: 'Tour'),
  days: 1,
  placeIds: ['kale-terasi', 'liman-sofrasi'],
);

void main() {
  late Directory root;
  late FakePlaces places;
  late FakeMapRegions regions;
  late FakeAudio audio;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('rotacepte_test');
    places = FakePlaces();
    regions = FakeMapRegions();
    audio = FakeAudio();
  });
  tearDown(() => root.delete(recursive: true));

  PackStore store({int audioStatus = 200}) => PackStore(
    root: () async => Directory('${root.path}/packs'),
    client: MockClient((_) async => http.Response.bytes([1, 2, 3], audioStatus)),
  );

  /// Her çağrı uygulamanın yeniden açılması gibidir.
  ProviderContainer open({int audioStatus = 200, GuideNarration? narration}) =>
      ProviderContainer.test(
        retry: (_, _) => null,
        overrides: [
          packStoreProvider.overrideWithValue(store(audioStatus: audioStatus)),
          placeRepositoryProvider.overrideWithValue(places),
          mapRegionDownloaderProvider.overrideWithValue(regions),
          guideAudioProvider.overrideWithValue(audio),
          speechOutputProvider.overrideWithValue(FakeSpeech()..available = false),
          guideNarrationProvider.overrideWithValue(narration),
          guideLanguageProvider.overrideWithValue('en'),
        ],
      );

  test('indirilen paket yeniden açılışta bağlantısız okunur', () async {
    await open().read(offlineProvider.notifier).download(route);
    places.online = false;

    final container = open();
    final state = await container.read(offlineProvider.future);
    expect(state.packs.keys, ['liman-kale']);
    expect(state.packs.values.single.bytes, 2000003);
    expect(File(state.audioFile('kale-terasi')!).readAsBytesSync(), [1, 2, 3]);
    expect(state.audioFile('liman-sofrasi'), isNull);

    final list = await container.read(placesProvider.future);
    expect(list.map((place) => place.id), route.placeIds);
    final detail = await container.read(placeDetailProvider('kale-terasi').future);
    expect(detail!.transit, hasLength(2));
  });

  test('bölge, mekânların duraklarını da kapsar', () async {
    await open().read(offlineProvider.notifier).download(route);
    final bounds = regions.bounds!;
    for (final id in route.placeIds) {
      final place = mockPlaces.singleWhere((place) => place.id == id);
      for (final point in [place.location, ...place.transit.map((stop) => stop.location)]) {
        expect(
          point.latitude,
          inInclusiveRange(bounds.southWest.latitude, bounds.northEast.latitude),
        );
        expect(
          point.longitude,
          inInclusiveRange(bounds.southWest.longitude, bounds.northEast.longitude),
        );
      }
    }
  });

  test('harita indirilemezse yarım dosya kalmaz ve yeniden denenebilir', () async {
    regions.error = const MapRegionException('Bağlantı kesildi');
    final container = open();
    final controller = container.read(offlineProvider.notifier);
    await expectLater(controller.download(route), throwsA(isA<MapRegionException>()));
    expect(Directory('${root.path}/packs').listSync(), isEmpty);
    expect(regions.deleted, contains('liman-kale'));
    expect(container.read(offlineProvider).requireValue.progress, isEmpty);

    regions.error = null;
    await controller.download(route);
    expect(container.read(offlineProvider).requireValue.packs, hasLength(1));
  });

  test('ses kaydı alınamazsa paket tamamlanmış sayılmaz', () async {
    final container = open(audioStatus: 404);
    await expectLater(
      container.read(offlineProvider.notifier).download(route),
      throwsA(isA<http.ClientException>()),
    );
    expect((await open().read(offlineProvider.future)).packs, isEmpty);
  });

  test('yapay zekânın uydurduğu mekân atlanır, hiç mekân kalmazsa hata verir', () async {
    SavedRoute withPlaces(String id, List<String> ids) =>
        SavedRoute(id: id, name: route.name, days: 1, placeIds: ids);
    final container = open();
    final controller = container.read(offlineProvider.notifier);
    await controller.download(withPlaces('a', ['kale-terasi', '999']));
    final pack = container.read(offlineProvider).requireValue.packs['a']!;
    expect(pack.places.map((place) => place.id), ['kale-terasi']);
    await expectLater(controller.download(withPlaces('b', ['999'])), throwsStateError);
  });

  test('açılışta yarım klasör silinir, bozuk paket ötekini engellemez', () async {
    await open().read(offlineProvider.notifier).download(route);
    final half = Directory('${root.path}/packs/yarim')..createSync();
    File('${half.path}/ses.mp3').writeAsStringSync('x');
    final broken = Directory('${root.path}/packs/bozuk')..createSync();
    File('${broken.path}/pack.json').writeAsStringSync('{');
    final state = await open().read(offlineProvider.future);
    expect(state.packs.keys, ['liman-kale']);
    expect(half.existsSync(), isFalse);
  });

  test('silinen paketin dosyaları ve bölgesi gider', () async {
    final container = open();
    final controller = container.read(offlineProvider.notifier);
    await controller.download(route);
    await controller.deleteAll();
    expect(container.read(offlineProvider).requireValue.packs, isEmpty);
    expect(Directory('${root.path}/packs').listSync(), isEmpty);
    expect(regions.deleted.last, 'liman-kale');
  });

  test('10 büyük paket 1 saniyenin altında açılır', () async {
    final source = store();
    final many = [
      for (var i = 0; i < 50; i++) Place.fromJson({...mockPlaces[i % 6].toJson(), 'id': '$i'}),
    ];
    for (var i = 0; i < 10; i++) {
      await source.prepare('rota-$i');
      await source.commit(
        OfflinePack(
          route: SavedRoute(
            id: 'rota-$i',
            name: route.name,
            days: 3,
            placeIds: [for (final place in many) place.id],
          ),
          places: many,
          audioFiles: const {},
          mapRegionId: i,
          bytes: 0,
        ),
      );
    }
    final watch = Stopwatch()..start();
    final state = await open().read(offlineProvider.future);
    watch.stop();
    expect(state.packs, hasLength(10));
    printOnFailure('${watch.elapsedMilliseconds} ms');
    expect(watch.elapsed, lessThan(const Duration(seconds: 1)));
  });

  group('sunucunun hazırladığı anlatım', () {
    final museum = mockPlaces[1];

    test('pakete uygulamanın dilinde girer, yeme içme mekânı istenmez', () async {
      final narration = FakeNarration();
      final container = open(narration: narration);
      await container.read(offlineProvider.notifier).download(route);
      expect(narration.asked, [(placeId: 'kale-terasi', language: 'en')]);
      expect(container.read(offlineProvider).requireValue.audioFile('kale-terasi'), isNotNull);

      await container.read(guidePlaybackProvider.notifier).play(museum);
      expect(audio.loaded.single.scheme, 'file');
      expect(narration.asked, hasLength(1));
    });

    test('sunucu hazırlayamazsa paket kayıtsız iner, bağlantı koparsa inmez', () async {
      final narration = FakeNarration()..error = const ApiException(503);
      final container = open(narration: narration);
      final controller = container.read(offlineProvider.notifier);
      await controller.download(route);
      final pack = container.read(offlineProvider).requireValue.packs['liman-kale']!;
      expect(pack.places, hasLength(2));
      expect(pack.audioFiles, isEmpty);

      await controller.delete('liman-kale');
      narration.error = const SocketException('bağlantı yok');
      await expectLater(controller.download(route), throwsA(isA<SocketException>()));
      expect(container.read(offlineProvider).requireValue.packs, isEmpty);
    });

    test('hazırlanırken durum gösterir, sürdürmede yeniden istenmez', () async {
      final narration = FakeNarration()..ready = Completer();
      final container = open(narration: narration);
      await container.read(offlineProvider.future);
      final playback = container.read(guidePlaybackProvider.notifier);
      final playing = playback.play(museum);
      await pumpEventQueue();
      expect(container.read(guidePlaybackProvider).preparing, isTrue);
      expect(audio.loaded, isEmpty);
      narration.ready!.complete();
      await playing;
      expect(audio.loaded.single, Uri.parse('https://api.example/${museum.id}-en'));
      expect(container.read(guidePlaybackProvider).preparing, isFalse);
      expect(audio.playing, isTrue);

      await playback.toggle(museum);
      await playback.toggle(museum);
      expect(audio.playing, isTrue);
      expect(narration.asked, hasLength(1));
    });

    test('hazırlanırken vazgeçilirse ses sonradan başlamaz', () async {
      final narration = FakeNarration()..ready = Completer();
      final container = open(narration: narration);
      await container.read(offlineProvider.future);
      final playback = container.read(guidePlaybackProvider.notifier);
      final playing = playback.play(museum);
      await pumpEventQueue();
      expect(container.read(guidePlaybackProvider).preparing, isTrue);
      await playback.toggle(museum);
      narration.ready!.complete();
      await playing;
      expect(audio.loaded, isEmpty);
      expect(container.read(guidePlaybackProvider).active, isFalse);
    });

    test('hazırlanamazsa hata gösterir ve yeniden denenir', () async {
      final narration = FakeNarration()..error = const ApiException(503);
      final container = open(narration: narration);
      final playback = container.read(guidePlaybackProvider.notifier);
      await playback.play(museum);
      expect(container.read(guidePlaybackProvider).failed, isTrue);
      narration.error = null;
      await playback.toggle(museum);
      expect(audio.playing, isTrue);
    });
  });

  group('oynatma', () {
    final place = withAudio(mockPlaces[1]);

    test('paket yoksa adresten, varsa dosyadan çalar', () async {
      final container = open();
      final playback = container.read(guidePlaybackProvider.notifier);
      await playback.play(place);
      expect(audio.loaded.single, place.audioGuideUrl);
      expect(container.read(guidePlaybackProvider).total, const Duration(seconds: 90));

      await playback.stop(place.id);
      expect(audio.playing, isFalse);
      await container.read(offlineProvider.notifier).download(route);
      await playback.play(place);
      expect(audio.loaded.last.scheme, 'file');
      expect(File.fromUri(audio.loaded.last).existsSync(), isTrue);
    });

    test('duraklatınca kaldığı yerden sürer, bitince başa döner', () async {
      final container = open();
      final playback = container.read(guidePlaybackProvider.notifier);
      await playback.toggle(place);
      audio.position.add(const Duration(seconds: 12));
      await playback.toggle(place);
      expect(audio.playing, isFalse);
      await playback.toggle(place);
      expect(audio.loaded, hasLength(1));
      expect(container.read(guidePlaybackProvider).position, const Duration(seconds: 12));
      audio.done.add(null);
      await pumpEventQueue();
      expect(container.read(guidePlaybackProvider).playing, isFalse);
      expect(container.read(guidePlaybackProvider).position, Duration.zero);
    });

    test('çalınamayan kayıt hata gösterir ve yeniden denenir', () async {
      final container = open();
      final playback = container.read(guidePlaybackProvider.notifier);
      audio.fail = true;
      await playback.play(place);
      expect(container.read(guidePlaybackProvider).failed, isTrue);
      expect(container.read(guidePlaybackProvider).playing, isFalse);
      audio.fail = false;
      await playback.toggle(place);
      expect(container.read(guidePlaybackProvider).playing, isTrue);
    });
  });
}

import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../../discover/data/place_repository.dart';
import 'offline_pack.dart';

/// Tarayıcıda dosya sistemi olmadığından `null`.
final packStoreProvider = Provider<PackStore?>(
  (ref) => kIsWeb
      ? null
      : PackStore(
          root: () async => Directory('${(await getApplicationSupportDirectory()).path}/packs'),
          client: ref.watch(httpClientProvider),
        ),
);

/// Her paket kendi klasöründedir. `pack.json` en son yazılır; bulunmayan
/// klasör yarım kalmış indirmedir.
class PackStore {
  PackStore({required this.root, required this.client});

  static const _manifest = 'pack.json';

  final Future<Directory> Function() root;
  final http.Client client;

  Future<String> directoryOf(String routeId) async => '${(await root()).path}/${_safe(routeId)}';

  /// Paketleri okur, yarım kalmış klasörleri siler.
  Future<List<OfflinePack>> load() async {
    final directory = await root();
    if (!await directory.exists()) return const [];
    final packs = <OfflinePack>[];
    await for (final entry in directory.list()) {
      if (entry is! Directory) continue;
      final manifest = File('${entry.path}/$_manifest');
      if (!await manifest.exists()) {
        await entry.delete(recursive: true);
        continue;
      }
      try {
        packs.add(
          OfflinePack.fromJson(jsonDecode(await manifest.readAsString()) as Map<String, dynamic>),
        );
      } catch (error) {
        // Bozuk paket ötekilerin açılmasını engellemez; yeniden indirilebilir.
        debugPrint('Paket okunamadı: $error');
      }
    }
    return packs;
  }

  /// Boş bir paket klasörü açar.
  Future<void> prepare(String routeId) async {
    await delete(routeId);
    await Directory(await directoryOf(routeId)).create(recursive: true);
  }

  /// Ses kaydını indirir; dosya adını ve boyutunu döndürür.
  Future<({String name, int bytes})> saveAudio(String routeId, String placeId, Uri url) async {
    final response = await client.get(url).timeout(const Duration(minutes: 2));
    if (response.statusCode != 200) {
      throw http.ClientException('HTTP ${response.statusCode}', url);
    }
    // Sesli rehber ucunun adresinde uzantı yok; iOS türü uzantıdan anlar.
    final isWav = response.headers['content-type']?.contains('wav') ?? false;
    final extension =
        RegExp(r'\.[A-Za-z0-9]{1,5}$').stringMatch(url.path) ?? (isWav ? '.wav' : '.mp3');
    final name = '${_safe(placeId)}$extension';
    await File('${await directoryOf(routeId)}/$name').writeAsBytes(response.bodyBytes, flush: true);
    return (name: name, bytes: response.bodyBytes.length);
  }

  Future<void> commit(OfflinePack pack) async {
    final directory = await directoryOf(pack.route.id);
    final temporary = File('$directory/$_manifest.tmp');
    await temporary.writeAsString(jsonEncode(pack.toJson()), flush: true);
    await temporary.rename('$directory/$_manifest');
  }

  Future<void> delete(String routeId) async {
    final directory = Directory(await directoryOf(routeId));
    if (await directory.exists()) await directory.delete(recursive: true);
  }

  static String _safe(String id) => id.replaceAll(RegExp('[^A-Za-z0-9_-]'), '_');
}

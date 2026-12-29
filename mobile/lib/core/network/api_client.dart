import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../features/discover/data/place_repository.dart';
import '../config/app_config.dart';
import '../storage/token_storage.dart';

/// Sunucunun 2xx dışındaki yanıtı. Bağlantı hataları olduğu gibi iletilir.
class ApiException implements Exception {
  const ApiException(this.statusCode);

  final int statusCode;

  @override
  String toString() => 'HTTP $statusCode';
}

/// Oturum jetonuyla JSON isteği gönderir. [token] verilmezse saklanan jeton kullanılır.
class ApiClient {
  const ApiClient(this._baseUrl, this._client, this._storage);

  static const _timeout = Duration(seconds: 10);

  final Uri _baseUrl;
  final http.Client _client;
  final TokenStorage _storage;

  Uri _uri(String path) =>
      Uri.parse('${_baseUrl.toString().replaceFirst(RegExp(r'/+$'), '')}/$path');

  /// Sunucunun göreli verdiği dosya adresini tamamlar.
  Uri resolve(String reference) => _baseUrl.resolve(reference);

  /// [body] JSON'a çevrilir. Gövdesiz yanıtta `null` döner.
  Future<Object?> send(
    String method,
    String path, {
    Object? body,
    String? token,
    Duration timeout = _timeout,
  }) {
    final request = http.Request(method, _uri(path));
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    return _send(request, token, timeout);
  }

  Future<Object?> upload(
    String path, {
    required http.MultipartFile file,
    Map<String, String> fields = const {},
    Duration timeout = _timeout,
  }) {
    final request = http.MultipartRequest('POST', _uri(path))
      ..files.add(file)
      ..fields.addAll(fields);
    return _send(request, null, timeout);
  }

  Future<Object?> _send(http.BaseRequest request, String? token, Duration timeout) async {
    if (token ?? await _storage.read() case final token?) {
      request.headers['Authorization'] = 'Bearer $token';
    }
    final response = await _client.send(request).then(http.Response.fromStream).timeout(timeout);
    if (response.statusCode < 200 || response.statusCode > 299) {
      throw ApiException(response.statusCode);
    }
    return response.bodyBytes.isEmpty ? null : jsonDecode(utf8.decode(response.bodyBytes));
  }
}

/// Sahte veri kullanılırken `null`.
final apiClientProvider = Provider<ApiClient?>(
  (ref) => apiBaseUrl.isEmpty
      ? null
      : ApiClient(
          Uri.parse(apiBaseUrl),
          ref.watch(httpClientProvider),
          ref.watch(tokenStorageProvider),
        ),
);

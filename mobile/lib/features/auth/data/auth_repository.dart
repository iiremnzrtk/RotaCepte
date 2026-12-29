import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import 'api_auth_repository.dart';

enum UserRole {
  tourist('turist'),
  business('mod'),
  admin('admin');

  const UserRole(this.code);

  factory UserRole.fromCode(Object? code) =>
      values.firstWhere((role) => role.code == code, orElse: () => tourist);

  /// API'deki `rol` değeri.
  final String code;
}

class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    this.role = UserRole.tourist,
  });

  final String id;
  final String name;
  final String email;
  final UserRole role;
}

typedef AuthResult = ({String token, AppUser user});

enum AuthError { emailTaken, invalidCredentials, invalidToken }

class AuthException implements Exception {
  const AuthException(this.error);

  final AuthError error;
}

/// Faz 2 API'sinin mobil karşılığı.
abstract interface class AuthRepository {
  Future<AuthResult> login({required String email, required String password});

  Future<AuthResult> register({
    required String name,
    required String email,
    required String password,
    required String languageCode,
    required DateTime kvkkAcceptedAt,
  });

  Future<AppUser> me(String token);

  Future<void> deleteAccount(String token);
}

/// Sahte veri: parola denetlenmez, imzasız örnek jeton üretilir. `isletme@` ile
/// başlayan e-posta işletme sahibi, `admin@` ile başlayan yönetici olur.
class MockAuthRepository implements AuthRepository {
  MockAuthRepository({this.delay = const Duration(milliseconds: 400)});

  final Duration delay;
  final _users = <String, AppUser>{};

  @override
  Future<AuthResult> login({required String email, required String password}) async {
    await Future<void>.delayed(delay);
    final key = email.toLowerCase();
    final user = _users[key] ?? _user(key.split('@').first, key);
    return (token: _token(user), user: user);
  }

  @override
  Future<AuthResult> register({
    required String name,
    required String email,
    required String password,
    required String languageCode,
    required DateTime kvkkAcceptedAt,
  }) async {
    await Future<void>.delayed(delay);
    final key = email.toLowerCase();
    if (_users.containsKey(key)) throw const AuthException(AuthError.emailTaken);
    final user = _users[key] = _user(name, key);
    return (token: _token(user), user: user);
  }

  @override
  Future<AppUser> me(String token) async {
    try {
      final payload = token.split('.')[1];
      final data = jsonDecode(utf8.decode(base64Url.decode(payload))) as Map<String, dynamic>;
      return _user(data['name'] as String, data['sub'] as String);
    } catch (_) {
      throw const AuthException(AuthError.invalidToken);
    }
  }

  @override
  Future<void> deleteAccount(String token) async {
    final user = await me(token);
    await Future<void>.delayed(delay);
    _users.remove(user.email);
  }

  static AppUser _user(String name, String email) => AppUser(
    id: email,
    name: name,
    email: email,
    role: switch (email.split('@').first) {
      'isletme' => UserRole.business,
      'admin' => UserRole.admin,
      _ => UserRole.tourist,
    },
  );

  String _token(AppUser user) {
    final payload = base64Url.encode(
      utf8.encode(jsonEncode({'sub': user.email, 'name': user.name})),
    );
    return 'mock.$payload.unsigned';
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final api = ref.watch(apiClientProvider);
  return api == null ? MockAuthRepository() : ApiAuthRepository(api);
});

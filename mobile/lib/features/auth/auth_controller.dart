import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/storage/token_storage.dart';
import '../offline/offline_fallback.dart';
import 'data/auth_repository.dart';

sealed class Session {
  const Session();
}

class SignedOut extends Session {
  const SignedOut();
}

class GuestSession extends Session {
  const GuestSession();
}

class SignedIn extends Session {
  const SignedIn(this.user);

  final AppUser user;
}

final authControllerProvider = AsyncNotifierProvider<AuthController, Session>(AuthController.new);

/// Giriş yapan hesap; çıkışta ve misafirde `null`.
final signedInUserProvider = Provider<AppUser?>(
  (ref) => switch (ref.watch(authControllerProvider).value) {
    SignedIn(:final user) => user,
    _ => null,
  },
);

/// Giriş yapan hesabın e-postası; çıkışta ve misafirde `null`. Hesaba bağlı
/// durumlar bunu izler, hesap değişince sıfırlanır.
final signedInEmailProvider = Provider<String?>((ref) => ref.watch(signedInUserProvider)?.email);

/// Hatalar [AuthException] olarak ekrana iletilir, oturum durumu değişmez.
class AuthController extends AsyncNotifier<Session> {
  TokenStorage get _storage => ref.read(tokenStorageProvider);
  AuthRepository get _repository => ref.read(authRepositoryProvider);

  @override
  Future<Session> build() async {
    final token = await _storage.read();
    if (token == null) return const SignedOut();
    try {
      return SignedIn(await preferOfflineWhenSlow(ref, () => _repository.me(token)));
    } on AuthException {
      await _storage.clear();
      return const SignedOut();
    } catch (_) {
      // Sunucuya ulaşılamadı: jeton durur, indirilmiş paketler misafir olarak açılır.
      return const GuestSession();
    }
  }

  Future<void> login({required String email, required String password}) async {
    await _start(await _repository.login(email: email, password: password));
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
    required String languageCode,
  }) async {
    await _start(
      await _repository.register(
        name: name,
        email: email,
        password: password,
        languageCode: languageCode,
        kvkkAcceptedAt: DateTime.now().toUtc(),
      ),
    );
  }

  void continueAsGuest() => state = const AsyncData(GuestSession());

  Future<void> logout() async {
    await _storage.clear();
    state = const AsyncData(SignedOut());
  }

  Future<void> deleteAccount() async {
    final token = await _storage.read();
    if (token != null) await _repository.deleteAccount(token);
    await logout();
  }

  Future<void> _start(AuthResult result) async {
    await _storage.write(result.token);
    state = AsyncData(SignedIn(result.user));
  }
}

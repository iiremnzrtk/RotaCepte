import '../../../core/network/api_client.dart';
import 'auth_repository.dart';

/// `docs/api/openapi.json` içindeki `/auth` ve `/users/me` uçları.
class ApiAuthRepository implements AuthRepository {
  const ApiAuthRepository(this._api);

  final ApiClient _api;

  @override
  Future<AuthResult> login({required String email, required String password}) async {
    final json = await _guard(
      () => _api.send('POST', 'auth/login', body: {'eposta': email, 'parola': password}),
      {401: AuthError.invalidCredentials},
    );
    final token = (json! as Map<String, dynamic>)['access_token'] as String;
    return (token: token, user: await me(token));
  }

  @override
  Future<AuthResult> register({
    required String name,
    required String email,
    required String password,
    required String languageCode,
    // Onay zamanını sunucu kendisi yazar.
    required DateTime kvkkAcceptedAt,
  }) async {
    await _guard(
      () => _api.send(
        'POST',
        'auth/register',
        body: {
          'ad_soyad': name,
          'eposta': email,
          'parola': password,
          'tercih_dili': languageCode,
          'kvkk_onay': true,
        },
      ),
      {409: AuthError.emailTaken},
    );
    return login(email: email, password: password);
  }

  @override
  Future<AppUser> me(String token) async {
    final json = await _guard(() => _api.send('GET', 'users/me', token: token), {
      401: AuthError.invalidToken,
    });
    final user = json! as Map<String, dynamic>;
    return AppUser(
      id: '${user['kullanici_id']}',
      name: user['ad_soyad'] as String,
      email: user['eposta'] as String,
      role: UserRole.fromCode(user['rol']),
    );
  }

  @override
  Future<void> deleteAccount(String token) =>
      _guard(() => _api.send('DELETE', 'users/me', token: token), {401: AuthError.invalidToken});

  static Future<Object?> _guard(
    Future<Object?> Function() request,
    Map<int, AuthError> errors,
  ) async {
    try {
      return await request();
    } on ApiException catch (error) {
      if (errors[error.statusCode] case final known?) throw AuthException(known);
      rethrow;
    }
  }
}

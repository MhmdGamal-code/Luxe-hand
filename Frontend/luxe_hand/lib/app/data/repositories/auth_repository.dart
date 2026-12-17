import '../models/user.dart';
import '../services/api_client.dart';
import '../services/session_store.dart';

class AuthRepository {
  AuthRepository(this._api, this._sessionStore);

  final ApiClient _api;
  final SessionStore _sessionStore;

  Future<void> register({required String name, required String email, required String phone, required String password}) async {
    await _api.post('/auth/register', body: {
      'name': name.trim(),
      'email': email.trim().toLowerCase(),
      'phone': phone.trim(),
      'password': password,
    });
  }

  Future<void> verifyEmail({required String email, required String code}) async {
    await _api.post('/auth/verify-email', body: {'email': email.trim().toLowerCase(), 'code': code.trim()});
  }

  Future<void> resendCode({required String email}) async {
    await _api.post('/auth/resend-otp', body: {'email': email.trim().toLowerCase()});
  }

  Future<void> requestPasswordReset(String email) async {
    await _api.post('/auth/forgot-password', body: {'email': email.trim().toLowerCase()});
  }

  Future<void> resetPassword({required String email, required String code, required String newPassword}) async {
    await _api.post('/auth/reset-password', body: {'email': email.trim().toLowerCase(), 'code': code.trim(), 'newPassword': newPassword});
  }

  Future<AppUser> login({required String email, required String password}) async {
    final payload = await _api.post('/auth/login', body: {'email': email.trim().toLowerCase(), 'password': password});
    final data = payload['data'];
    if (data is! Map<String, dynamic>) throw const ApiException('INVALID_RESPONSE', 'Unexpected response from service.');
    final accessToken = data['accessToken'];
    final refreshToken = data['refreshToken'];
    final user = data['user'];
    if (accessToken is! String || refreshToken is! String || user is! Map<String, dynamic>) {
      throw const ApiException('INVALID_RESPONSE', 'Unexpected response from service.');
    }
    await _sessionStore.saveTokens(accessToken: accessToken, refreshToken: refreshToken);
    return AppUser.fromJson(user);
  }

  Future<AppUser> currentUser() async {
    final payload = await _api.get('/users/me', authenticated: true);
    final data = payload['data'];
    if (data is! Map<String, dynamic>) throw const ApiException('INVALID_RESPONSE', 'Unexpected response from service.');
    return AppUser.fromJson(data);
  }

  Future<void> logout() async {
    final refreshToken = await _sessionStore.readRefreshToken();
    try {
      if (refreshToken != null) {
        await _api.post('/auth/logout', body: {'refreshToken': refreshToken}, authenticated: true);
      }
    } finally {
      await _sessionStore.clear();
    }
  }
}

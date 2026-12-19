import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/app_config.dart';
import 'session_store.dart';

class ApiException implements Exception {
  const ApiException(this.code, this.message, {this.statusCode});

  final String code;
  final String message;
  final int? statusCode;

  @override
  String toString() => 'ApiException($code, $statusCode)';
}

class ApiClient {
  ApiClient(this._sessionStore, {http.Client? client}) : _client = client ?? http.Client();

  final SessionStore _sessionStore;
  final http.Client _client;
  Future<bool>? _refreshRequest;

  Future<Map<String, dynamic>> get(String path, {bool authenticated = false}) =>
      _send('GET', path, authenticated: authenticated);

  Future<Map<String, dynamic>> post(
    String path, {
    Object? body,
    bool authenticated = false,
  }) =>
      _send('POST', path, body: body, authenticated: authenticated);

  Future<Map<String, dynamic>> patch(
    String path, {
    Object? body,
    bool authenticated = false,
  }) =>
      _send('PATCH', path, body: body, authenticated: authenticated);

  Future<Map<String, dynamic>> delete(String path, {bool authenticated = false}) =>
      _send('DELETE', path, authenticated: authenticated);

  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Object? body,
    bool authenticated = false,
    bool retryAfterRefresh = true,
  }) async {
    final configurationError = AppConfig.apiConfigurationError;
    if (configurationError != null) throw ApiException('API_NOT_CONFIGURED', configurationError);
    final uri = Uri.parse('${AppConfig.apiBaseUrl}$path');
    final headers = <String, String>{'Accept': 'application/json'};
    if (body != null) headers['Content-Type'] = 'application/json';
    if (authenticated) {
      final token = await _accessToken();
      if (token == null) {
        throw const ApiException('AUTH_REQUIRED', 'Sign in required.');
      }
      headers['Authorization'] = 'Bearer $token';
    }

    late final http.Response response;
    try {
      switch (method) {
        case 'POST':
          response = await _client.post(uri, headers: headers, body: body == null ? null : jsonEncode(body));
        case 'PATCH':
          response = await _client.patch(uri, headers: headers, body: body == null ? null : jsonEncode(body));
        case 'DELETE':
          response = await _client.delete(uri, headers: headers);
        default:
          response = await _client.get(uri, headers: headers);
      }
    } on Exception {
      throw const ApiException('NETWORK_ERROR', 'Could not reach the Lux Hand service.');
    }

    final payload = _decode(response.body);
    if (response.statusCode == 401 && authenticated && retryAfterRefresh) {
      final refreshed = await _refreshSession();
      if (refreshed) {
        return _send(method, path, body: body, authenticated: true, retryAfterRefresh: false);
      }
      await _sessionStore.clear();
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final error = payload['error'];
      if (error is Map<String, dynamic>) {
        throw ApiException(
          error['code']?.toString() ?? 'REQUEST_FAILED',
          error['message']?.toString() ?? 'The request could not be completed.',
          statusCode: response.statusCode,
        );
      }
      throw ApiException('REQUEST_FAILED', 'The request could not be completed.', statusCode: response.statusCode);
    }
    return payload;
  }

  Future<String?> _accessToken() async {
    final token = await _sessionStore.readAccessToken();
    if (token == null) return null;
    final expiresAt = _expiryOf(token);
    if (expiresAt != null && expiresAt.isBefore(DateTime.now().add(const Duration(seconds: 30)))) {
      if (!await _refreshSession()) return null;
      return _sessionStore.readAccessToken();
    }
    return token;
  }

  DateTime? _expiryOf(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return null;
      final payload = jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(parts[1])))) as Map<String, dynamic>;
      final expiry = payload['exp'];
      if (expiry is! num) return null;
      return DateTime.fromMillisecondsSinceEpoch(expiry.toInt() * 1000);
    } on Object {
      return null;
    }
  }

  Future<bool> _refreshSession() {
    final activeRefresh = _refreshRequest;
    if (activeRefresh != null) return activeRefresh;
    final request = _performRefresh();
    _refreshRequest = request;
    return request.whenComplete(() => _refreshRequest = null);
  }

  Future<bool> _performRefresh() async {
    final refreshToken = await _sessionStore.readRefreshToken();
    if (refreshToken == null) return false;
    try {
      final response = await _client.post(
        Uri.parse('${AppConfig.apiBaseUrl}/auth/refresh'),
        headers: const {'Accept': 'application/json', 'Content-Type': 'application/json'},
        body: jsonEncode({'refreshToken': refreshToken}),
      );
      if (response.statusCode < 200 || response.statusCode >= 300) return false;
      final data = _decode(response.body)['data'];
      if (data is! Map<String, dynamic>) return false;
      final access = data['accessToken'];
      final refresh = data['refreshToken'];
      if (access is! String || refresh is! String) return false;
      await _sessionStore.saveTokens(accessToken: access, refreshToken: refresh);
      return true;
    } on Exception {
      return false;
    }
  }

  Map<String, dynamic> _decode(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) return decoded;
    } on FormatException {
      return const {};
    }
    return const {};
  }
}

import 'package:flutter/foundation.dart';

class AppConfig {
  AppConfig._();

  static const _configuredApiUrl = String.fromEnvironment('LUX_HAND_API_URL');
  static const whatsappPhone = '967770030074';

  static String? get apiConfigurationError {
    if (!kReleaseMode) return null;
    if (_configuredApiUrl.isEmpty) return 'Set the production API URL before building a release.';
    final uri = Uri.tryParse(_configuredApiUrl);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      return 'The production API URL must use HTTPS.';
    }
    return null;
  }

  static String get apiBaseUrl {
    if (_configuredApiUrl.isNotEmpty) {
      return _configuredApiUrl.replaceFirst(RegExp(r'/$'), '');
    }
    if (kIsWeb) return 'http://localhost:4000/v1';
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:4000/v1';
    }
    return 'http://127.0.0.1:4000/v1';
  }
}

import 'package:flutter/foundation.dart';

class ApiConfig {
  ApiConfig._();

  // Chinh API backend mac dinh o day.
  // Android emulator: http://10.0.2.2:5171/api/
  // Android device that: http://<IP-may-tinh-cua-ban>:5171/api/
  // Windows/Linux/macOS/Web: http://localhost:5171/api/
  static String get defaultBaseUrl {
    if (kIsWeb) return 'http://localhost:5171/api/';
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'http://10.0.2.2:5171/api/';
      case TargetPlatform.iOS:
        return 'http://localhost:5171/api/';
      case TargetPlatform.linux:
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
        return 'http://localhost:5171/api/';
      default:
        return 'http://localhost:5171/api/';
    }
  }

  static final String baseUrl =
      const String.fromEnvironment(
        'DIADANH_API_BASE_URL',
        defaultValue: '',
      ).isNotEmpty
      ? const String.fromEnvironment('DIADANH_API_BASE_URL')
      : defaultBaseUrl;
}

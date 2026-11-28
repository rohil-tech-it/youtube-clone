import 'package:flutter/foundation.dart' show kIsWeb;

class ApiConfig {
  static const String _env = String.fromEnvironment('API_URL');

  // Web: localhost | Real phone: unga PC-oda Wi-Fi IP
  static const String baseUrl = _env != ''
      ? _env
      : (kIsWeb ? 'http://localhost:8000' : 'http://192.168.29.126:8000');

  static String fix(String url) => url.replaceFirst(
        RegExp(
          r'^https?://(localhost|127\.0\.0\.1|10\.0\.2\.2|192\.168\.\d+\.\d+):8000',
        ),
        baseUrl,
      );
}
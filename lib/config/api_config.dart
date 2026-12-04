import 'package:flutter/foundation.dart' show kIsWeb;

class ApiConfig {
  static const String _pwsUrl =
      'https://khanyfatul-muflikhat-pinjemaja.pws.cs.ui.ac.id';

  // Aktifkan saat develop dengan Django lokal:
  //   flutter run --dart-define=LOCAL=true
  // Build APK tanpa flag ini otomatis memakai PWS.
  static const bool _useLocal = bool.fromEnvironment('LOCAL');

  static String get baseUrl {
    if (!_useLocal) return _pwsUrl;
    return kIsWeb ? 'http://localhost:8000' : 'http://10.0.2.2:8000';
  }
}
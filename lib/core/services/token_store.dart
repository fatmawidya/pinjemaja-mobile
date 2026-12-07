import 'package:shared_preferences/shared_preferences.dart';

/// Token API di memori + penyimpanan lokal.
class TokenStore {
  static const _key = 'api_token';
  String? _token;
  bool _loaded = false;

  bool get hasToken => _token != null && _token!.isNotEmpty;

  Map<String, String> get authHeaders =>
      hasToken ? {'Authorization': 'Token $_token'} : const {};

  /// Memuat token dari penyimpanan sekali saja.
  Future<void> ensureLoaded() async {
    if (_loaded) return;
    final prefs = await SharedPreferences.getInstance();
    if (_loaded) return; // save/clear sempat berjalan saat menunggu
    _token = prefs.getString(_key);
    _loaded = true;
  }

  Future<void> save(String token) async {
    _token = token;
    _loaded = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, token);
  }

  Future<void> clear() async {
    _token = null;
    _loaded = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
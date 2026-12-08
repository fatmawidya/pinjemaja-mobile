import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:pinjem_aja_mobile/config/api_config.dart';
import 'package:pinjem_aja_mobile/core/services/api_exception.dart';
import 'package:pinjem_aja_mobile/core/services/token_store.dart';

class AuthService {
  // ignore: prefer_initializing_formals
  AuthService(this._tokens, {http.Client? client}) : _client = client;

  final TokenStore _tokens;
  final http.Client? _client;

  String get _base => '${ApiConfig.baseUrl}/api/auth';

  Future<Map<String, dynamic>> login(String username, String password) async {
    final res = await _post('login/', {
      'username': username,
      'password': password,
    });
    return _okWithToken(res);
  }

  Future<Map<String, dynamic>> register({
    required String username,
    required String email,
    required String password1,
    required String password2,
  }) async {
    final res = await _post('register/', {
      'username': username,
      'email': email,
      'password1': password1,
      'password2': password2,
    });
    return _okWithToken(res);
  }

  /// Gagal koneksi atau 5xx: token lokal dipertahankan supaya logout bisa
  /// diulang, karena token hanya bisa dicabut oleh request yang sampai ke server.
  Future<void> logout() async {
    await _tokens.ensureLoaded();
    final res = await _send((c) => c.post(
          Uri.parse('$_base/logout/'),
          headers: _tokens.authHeaders,
        ));
    if (res.statusCode >= 500) {
      throw ApiException('Server sedang bermasalah.',
          statusCode: res.statusCode);
    }
    await _tokens.clear(); // 401 = token sudah tidak berlaku, tetap dihapus
  }

  /// Mengembalikan data user jika token masih berlaku, atau null.
  Future<Map<String, dynamic>?> status() async {
    await _tokens.ensureLoaded();
    if (!_tokens.hasToken) return null;
    final res = await _send((c) => c.get(
          Uri.parse('$_base/status/'),
          headers: _tokens.authHeaders,
        ));
    if (res.statusCode == 401) {
      await _tokens.clear();
      return null;
    }
    if (res.statusCode >= 500) {
      throw ApiException('Server sedang bermasalah.',
          statusCode: res.statusCode);
    }
    final body = _decode(res);
    if (body['is_authenticated'] == true && body['user'] is Map) {
      return Map<String, dynamic>.from(body['user'] as Map);
    }
    await _tokens.clear();
    return null;
  }

  Future<Map<String, dynamic>> _post(
      String path, Map<String, String> body) async {
    final res = await _send((c) => c.post(
          Uri.parse('$_base/$path'),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode(body),
        ));
    return _decode(res);
  }

  Future<http.Response> _send(
      Future<http.Response> Function(http.Client client) call) async {
    final client = _client ?? http.Client();
    try {
      return await call(client);
    } catch (_) {
      throw ApiException(
          'Tidak dapat terhubung ke server. Periksa koneksi internetmu.');
    } finally {
      if (_client == null) client.close();
    }
  }

  Map<String, dynamic> _decode(http.Response res) {
    try {
      final body = jsonDecode(utf8.decode(res.bodyBytes));
      if (body is Map) return Map<String, dynamic>.from(body);
    } on FormatException {
      // jatuh ke ApiException di bawah
    }
    throw ApiException('Respons server tidak dapat dibaca.', statusCode: 502);
  }

  Future<Map<String, dynamic>> _okWithToken(Map<String, dynamic> res) async {
    final data = _ok(res);
    final token = data['token'];
    if (token is! String || token.isEmpty) {
      throw ApiException('Respons login tidak memuat token.', statusCode: 502);
    }
    await _tokens.save(token);
    return data;
  }

  Map<String, dynamic> _ok(Map<String, dynamic> res) {
    if (res['status'] == true) return res;
    final errors = <String, List<String>>{};
    final raw = res['errors'];
    if (raw is Map) {
      raw.forEach((k, v) {
        errors['$k'] = v is List ? v.map((e) => '$e').toList() : ['$v'];
      });
    }
    throw ApiException(
      (res['message'] ?? 'Terjadi kesalahan.').toString(),
      fieldErrors: errors,
    );
  }
}
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:pinjem_aja_mobile/config/api_config.dart';
import 'package:pinjem_aja_mobile/core/services/api_exception.dart';
import 'package:pinjem_aja_mobile/core/services/token_store.dart';

class AuthService {
  AuthService(this._request, this._tokens);

  final CookieRequest _request;
  final TokenStore _tokens;

  String get _base => '${ApiConfig.baseUrl}/api/auth';

  Future<Map<String, dynamic>> login(String username, String password) async {
    final res = await _guard(() => _request.login('$_base/login/', {
          'username': username,
          'password': password,
        }));
    return _okWithToken(res);
  }

  Future<Map<String, dynamic>> register({
    required String username,
    required String email,
    required String password1,
    required String password2,
  }) async {
    final res = await _guard(() => _request.post('$_base/register/', {
          'username': username,
          'email': email,
          'password1': password1,
          'password2': password2,
        }));
    return _okWithToken(res);
  }

  Future<void> logout() async {
    await _guard(() => _request.logout('$_base/logout/'));
    await _tokens.clear();
  }

  /// Mengembalikan data user jika token masih berlaku, atau null.
  Future<Map<String, dynamic>?> status() async {
    await _tokens.ensureLoaded();
    await _request.init(); // muat cookie tersimpan, dipakai modul teman
    if (!_tokens.hasToken) return null;
    final res = await _guard(() => http.get(
          Uri.parse('$_base/status/'),
          headers: _tokens.authHeaders,
        )) as http.Response;
    if (res.statusCode == 401) {
      await _tokens.clear();
      return null;
    }
    if (res.statusCode >= 500) {
      throw ApiException('Server sedang bermasalah.',
          statusCode: res.statusCode);
    }
    Object? body;
    try {
      body = jsonDecode(utf8.decode(res.bodyBytes));
    } on FormatException {
      throw ApiException('Respons server tidak dapat dibaca.',
          statusCode: 502);
    }
    if (body is Map && body['is_authenticated'] == true) {
      return Map<String, dynamic>.from(body['user'] as Map);
    }
    await _tokens.clear();
    return null;
  }

  Future<dynamic> _guard(Future<dynamic> Function() call) async {
    try {
      return await call();
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException(
          'Tidak dapat terhubung ke server. Periksa koneksi internetmu.');
    }
  }

  Future<Map<String, dynamic>> _okWithToken(dynamic res) async {
    final data = _ok(res);
    final token = data['token'];
    if (token is! String || token.isEmpty) {
      throw ApiException('Respons login tidak memuat token.',
          statusCode: 502);
    }
    await _tokens.save(token);
    return data;
  }

  Map<String, dynamic> _ok(dynamic res) {
    if (res is Map && res['status'] == true) {
      return Map<String, dynamic>.from(res);
    }
    final map = res is Map ? res : const {};
    final errors = <String, List<String>>{};
    final raw = map['errors'];
    if (raw is Map) {
      raw.forEach((k, v) {
        errors['$k'] = (v as List).map((e) => '$e').toList();
      });
    }
    throw ApiException(
      (map['message'] ?? 'Terjadi kesalahan.').toString(),
      fieldErrors: errors,
    );
  }
}
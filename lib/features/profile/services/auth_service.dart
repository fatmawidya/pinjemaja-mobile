import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:pinjem_aja_mobile/config/api_config.dart';
import 'package:pinjem_aja_mobile/core/services/api_exception.dart';

class AuthService {
  AuthService(this._request);

  final CookieRequest _request;

  String get _base => '${ApiConfig.baseUrl}/api/auth';

  Future<Map<String, dynamic>> login(String username, String password) async {
    final res = await _guard(() => _request.login('$_base/login/', {
          'username': username,
          'password': password,
        }));
    return _ok(res);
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
    return _ok(res);
  }

  Future<void> logout() async {
    await _guard(() => _request.logout('$_base/logout/'));
  }

  /// Mengembalikan data user jika sesi masih aktif, atau null.
  Future<Map<String, dynamic>?> status() async {
    final res = await _guard(() => _request.get('$_base/status/'));
    if (res is Map && res['is_authenticated'] == true) {
      return Map<String, dynamic>.from(res['user'] as Map);
    }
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
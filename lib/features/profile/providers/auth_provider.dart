import 'package:flutter/foundation.dart';
import 'package:pinjem_aja_mobile/core/services/api_exception.dart';
import 'package:pinjem_aja_mobile/features/profile/services/auth_service.dart';
import 'package:pinjem_aja_mobile/features/profile/services/profile_cache.dart';

enum AuthStatus { unknown, loggedOut, loggedIn }

class AuthProvider extends ChangeNotifier {
  AuthProvider(this._service, {ProfileCache? cache})
      : _cache = cache ?? ProfileCache();

  final AuthService _service;
  final ProfileCache _cache;

  AuthStatus status = AuthStatus.unknown;
  bool isLoading = false;
  String? error;
  Map<String, List<String>> fieldErrors = {};
  Map<String, dynamic>? user;

  bool get isLoggedIn => status == AuthStatus.loggedIn;

  Future<void> checkSession() async {
    try {
      user = await _service.status();
      status = user == null ? AuthStatus.loggedOut : AuthStatus.loggedIn;
      if (user == null) await _cache.clearAll(); // server: tidak login
    } on ApiException catch (e) {
      error = e.message;
      // Hanya saat startup (status belum diketahui): pakai akun dari cache.
      // Jika sudah loggedIn/loggedOut, pertahankan status sekarang.
      if (status == AuthStatus.unknown) {
        final cached = await _cache.readAny();
        if (cached != null) {
          user = {
            'id': cached.profile.userId,
            'username': cached.profile.username,
            'email': cached.profile.email,
          };
          status = AuthStatus.loggedIn;
        } else {
          status = AuthStatus.loggedOut;
        }
      }
    }
    notifyListeners();
  }

  Future<bool> login(String username, String password) => _run(() async {
        final res = await _service.login(username, password);
        user = res['user'] as Map<String, dynamic>;
        status = AuthStatus.loggedIn;
      });

  Future<bool> register({
    required String username,
    required String email,
    required String password1,
    required String password2,
  }) =>
      _run(() async {
        await _service.register(
          username: username,
          email: email,
          password1: password1,
          password2: password2,
        );
        try {
          final res = await _service.login(username, password1);
          user = res['user'] as Map<String, dynamic>;
        } on ApiException {
          // Akun sudah dibuat dan token sudah disimpan oleh register.
          // Login ulang hanya menyinkronkan cookie modul lain, jadi ambil
          // data user dari token.
          final u = await _service.status();
          if (u == null) rethrow;
          user = u;
        }
        status = AuthStatus.loggedIn;
      });

  Future<bool> logout() => _run(() async {
        await _service.logout();
        user = null;
        status = AuthStatus.loggedOut;
      });

  Future<bool> _run(Future<void> Function() action) async {
    isLoading = true;
    error = null;
    fieldErrors = {};
    notifyListeners();
    try {
      await action();
      return true;
    } on ApiException catch (e) {
      error = e.message;
      fieldErrors = e.fieldErrors;
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}
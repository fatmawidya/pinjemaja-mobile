import 'package:flutter/foundation.dart';
import 'package:pinjem_aja_mobile/core/services/api_exception.dart';
import 'package:pinjem_aja_mobile/features/profile/services/auth_service.dart';

enum AuthStatus { unknown, loggedOut, loggedIn }

class AuthProvider extends ChangeNotifier {
  AuthProvider(this._service);

  final AuthService _service;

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
    } on ApiException catch (e) {
      error = e.message;
      status = AuthStatus.loggedOut;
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
        // Login ulang agar status sesi di CookieRequest ikut tersinkron
        final res = await _service.login(username, password1);
        user = res['user'] as Map<String, dynamic>;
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
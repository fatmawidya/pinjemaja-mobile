import 'package:flutter/foundation.dart';
import 'package:pinjem_aja_mobile/core/services/api_exception.dart';
import 'package:pinjem_aja_mobile/features/profile/models/profile.dart';
import 'package:pinjem_aja_mobile/features/profile/services/profile_service.dart';

class ProfileProvider extends ChangeNotifier {
  ProfileProvider(this._service);

  final ProfileService _service;

  Profile? profile;
  bool isLoading = false;
  bool isSaving = false;
  String? error;
  String? refreshError; // gagal refresh, tapi data lama masih ditampilkan
  Map<String, List<String>> fieldErrors = {};
  bool sessionExpired = false;
  int _epoch = 0; // naik setiap akun berganti / clear(); hasil request lama dibuang
  int? _userId; // akun yang datanya sedang dipegang provider ini

  Future<void> load() async {
    final epoch = _epoch;
    isLoading = true;
    error = null;
    refreshError = null;
    notifyListeners();
    try {
      final fresh = await _service.getMe();
      if (epoch != _epoch) return; // akun berganti saat request jalan
      if (_userId != null && fresh.userId != _userId) {
        _reset(); // data milik akun lain: jangan tampilkan
        notifyListeners(); // finally di bawah dilewati karena epoch sudah naik
        return;
      }
      profile = fresh;
      sessionExpired = false;
    } on ApiException catch (e) {
      if (epoch != _epoch) return;
      if (profile != null && e.statusCode != 401) {
        refreshError = e.message; // data lama tetap tampil + banner
      } else {
        _handle(e);
      }
    } finally {
      if (epoch == _epoch) {
        isLoading = false;
        notifyListeners();
      }
    }
  }

  Future<bool> update(Map<String, String> fields, {AvatarUpload? avatar}) async {
    final epoch = _epoch;
    isSaving = true;
    error = null;
    fieldErrors = {};
    notifyListeners();
    try {
      final saved = await _service.updateMe(fields, avatar: avatar);
      if (epoch != _epoch) return false;
      profile = saved;
      return true;
    } on ApiException catch (e) {
      if (epoch != _epoch) return false;
      _handle(e);
      return false;
    } finally {
      if (epoch == _epoch) {
        isSaving = false;
        notifyListeners();
      }
    }
  }

  Future<bool> deleteAvatar() async {
    final previous = profile;
    final epoch = _epoch;
    if (previous == null) return false;
    profile = previous.copyWith(clearAvatar: true);
    error = null;
    notifyListeners();
    try {
      final saved = await _service.deleteAvatar();
      if (epoch != _epoch) return false;
      profile = saved;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      if (epoch != _epoch) return false;
      profile = previous;
      _handle(e);
      notifyListeners();
      return false;
    }
  }

  /// Mengembalikan pesan sukses, atau null jika gagal (lihat [error]).
  /// Juga null (tanpa menyentuh state) bila akun berganti selagi request
  /// berjalan: pemanggil harus menganggapnya dibatalkan, bukan gagal.
  Future<String?> deleteAccount({
    required String password,
    required bool permanent,
  }) async {
    final epoch = _epoch;
    isSaving = true;
    error = null;
    notifyListeners();
    try {
      final message =
          await _service.deleteAccount(password: password, permanent: permanent);
      if (epoch != _epoch) return null;
      clear(); // menaikkan epoch + notify; finally di bawah dilewati
      return message;
    } on ApiException catch (e) {
      if (epoch != _epoch) return null;
      _handle(e);
      return null;
    } finally {
      if (epoch == _epoch) {
        isSaving = false;
        notifyListeners();
      }
    }
  }

  /// Dipanggil saat identitas auth berubah (login, logout, ganti akun).
  void syncUser(int? userId) {
    if (userId == _userId) return;
    _userId = userId;
    _reset();
    // dipanggil dari fase build (ProxyProvider), jadi notify ditunda
    Future.microtask(notifyListeners);
  }

  void clear() {
    _reset();
    notifyListeners();
  }

  void _reset() {
    _epoch++;
    profile = null;
    error = null;
    refreshError = null;
    fieldErrors = {};
    sessionExpired = false;
    isLoading = false;
    isSaving = false;
  }

  void _handle(ApiException e) {
    error = e.message;
    fieldErrors = e.fieldErrors;
    sessionExpired = e.statusCode == 401;
  }
}
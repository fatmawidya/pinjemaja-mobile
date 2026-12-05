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
  Map<String, List<String>> fieldErrors = {};
  bool sessionExpired = false;

  Future<void> load() async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      profile = await _service.getMe();
      sessionExpired = false;
    } on ApiException catch (e) {
      _handle(e);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  /// [fields] hanya berisi field yang berubah.
  Future<bool> update(Map<String, String> fields, {AvatarUpload? avatar}) async {
    isSaving = true;
    error = null;
    fieldErrors = {};
    notifyListeners();
    try {
      profile = await _service.updateMe(fields, avatar: avatar);
      return true;
    } on ApiException catch (e) {
      _handle(e);
      return false;
    } finally {
      isSaving = false;
      notifyListeners();
    }
  }

  /// Optimistic update: avatar hilang dulu di layar, rollback jika gagal.
  Future<bool> deleteAvatar() async {
    final previous = profile;
    if (previous == null) return false;
    profile = previous.copyWith(clearAvatar: true);
    error = null;
    notifyListeners();
    try {
      profile = await _service.deleteAvatar();
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      profile = previous;
      _handle(e);
      notifyListeners();
      return false;
    }
  }

  /// Mengembalikan pesan sukses, atau null jika gagal (lihat [error]).
  Future<String?> deleteAccount({
    required String password,
    required bool permanent,
  }) async {
    isSaving = true;
    error = null;
    notifyListeners();
    try {
      final message =
          await _service.deleteAccount(password: password, permanent: permanent);
      clear();
      return message;
    } on ApiException catch (e) {
      _handle(e);
      return null;
    } finally {
      isSaving = false;
      notifyListeners();
    }
  }

  void clear() {
    profile = null;
    error = null;
    fieldErrors = {};
    sessionExpired = false;
    notifyListeners();
  }

  void _handle(ApiException e) {
    error = e.message;
    fieldErrors = e.fieldErrors;
    sessionExpired = e.statusCode == 401;
  }
}
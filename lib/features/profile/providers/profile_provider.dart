import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:pinjem_aja_mobile/core/services/api_exception.dart';
import 'package:pinjem_aja_mobile/features/profile/models/profile.dart';
import 'package:pinjem_aja_mobile/features/profile/services/profile_cache.dart';
import 'package:pinjem_aja_mobile/features/profile/services/profile_service.dart';

class ProfileProvider extends ChangeNotifier {
  ProfileProvider(this._service, {ProfileCache? cache})
      : _cache = cache ?? ProfileCache();

  final ProfileService _service;
  final ProfileCache _cache;

  Profile? profile;
  bool isLoading = false;
  bool isSaving = false;
  String? error;
  String? refreshError; // refresh gagal karena server (5xx), data lama tetap tampil
  Map<String, List<String>> fieldErrors = {};
  bool sessionExpired = false;

  /// true = data yang tampil belum dikonfirmasi server (dari cache,
  /// atau refresh terakhir gagal karena jaringan).
  bool isStale = false;
  DateTime? lastSynced;

  int _epoch = 0; // naik tiap akun berganti / clear(); hasil request lama dibuang
  int? _userId; // akun yang datanya sedang dipegang provider ini
  Future<void> _cacheOp = Future.value();

  /// Semua operasi cache berjalan berurutan agar tidak saling menimpa.
  void _queueCache(Future<void> Function() op) {
    _cacheOp = _cacheOp.then((_) => op()).catchError((_) {});
  }

  Future<void> load() async {
    final epoch = _epoch;
    final uid = _userId;
    isLoading = true;
    error = null;
    refreshError = null;
    notifyListeners();

    // 1) tampilkan cache dulu (hanya milik akun yang sedang login)
    if (profile == null && uid != null) {
      final cached = await _cache.read(uid);
      if (epoch != _epoch) return;
      if (cached != null && profile == null) {
        profile = cached.profile;
        lastSynced = cached.savedAt;
        isStale = true;
        notifyListeners();
      }
    }

    // 2) ambil data terbaru dari server
    try {
      final fresh = await _service.getMe();
      if (epoch != _epoch) return;
      if (uid != null && fresh.userId != uid) {
        _reset(wipeCacheOf: uid); // data milik akun lain: jangan tampilkan
        notifyListeners();
        return;
      }
      profile = fresh;
      sessionExpired = false;
      isStale = false;
      lastSynced = DateTime.now();
      _queueCache(() => _cache.save(fresh));
    } on ApiException catch (e) {
      if (epoch != _epoch) return;
      if (e.statusCode == 401) {
        profile = null;
        isStale = false;
        if (uid != null) _queueCache(() => _cache.clear(uid));
        _handle(e);
      } else if (profile != null) {
        if (e.statusCode == null) {
          isStale = true; // jaringan: tampilkan banner offline
        } else {
          refreshError = e.message; // server error: banner merah
        }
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

  Future<bool> update(Map<String, String> fields,
      {AvatarUpload? avatar}) async {
    if (isStale) {
      error = 'Tidak bisa menyimpan saat offline. Muat ulang profil dulu.';
      notifyListeners();
      return false;
    }
    final epoch = _epoch;
    isSaving = true;
    error = null;
    fieldErrors = {};
    notifyListeners();
    try {
      final saved = await _service.updateMe(fields, avatar: avatar);
      if (epoch != _epoch) return false;
      profile = saved;
      isStale = false;
      lastSynced = DateTime.now();
      _queueCache(() => _cache.save(saved));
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

  /// Optimistic update: avatar hilang dulu di layar, rollback jika gagal.
  Future<bool> deleteAvatar() async {
    final previous = profile;
    if (previous == null) return false;
    if (isStale) {
      error = 'Tidak bisa menghapus foto saat offline.';
      notifyListeners();
      return false;
    }
    final epoch = _epoch;
    profile = previous.copyWith(clearAvatar: true);
    error = null;
    notifyListeners();
    try {
      final saved = await _service.deleteAvatar();
      if (epoch != _epoch) return false;
      profile = saved;
      lastSynced = DateTime.now();
      _queueCache(() => _cache.save(saved));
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

  /// Pesan sukses, atau null bila gagal (lihat [error]) / dibatalkan karena
  /// akun berganti (error tetap null).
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
      clear(); // naikkan epoch, hapus cache, notify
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
    final old = _userId;
    _userId = userId;
    _reset(wipeCacheOf: old);
    // dipanggil dari fase build (ProxyProvider), jadi notify ditunda
    Future.microtask(notifyListeners);
  }

  void clear() {
    _reset(wipeCacheOf: _userId);
    notifyListeners();
  }

  void _reset({int? wipeCacheOf}) {
    _epoch++;
    profile = null;
    error = null;
    refreshError = null;
    fieldErrors = {};
    sessionExpired = false;
    isLoading = false;
    isSaving = false;
    isStale = false;
    lastSynced = null;
    if (wipeCacheOf != null) {
      final id = wipeCacheOf;
      _queueCache(() => _cache.clear(id));
    }
  }

  void _handle(ApiException e) {
    error = e.message;
    fieldErrors = e.fieldErrors;
    sessionExpired = e.statusCode == 401;
  }
}
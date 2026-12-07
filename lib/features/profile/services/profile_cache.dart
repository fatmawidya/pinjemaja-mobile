import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:pinjem_aja_mobile/features/profile/models/profile.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CachedProfile {
  const CachedProfile(this.profile, this.savedAt);
  final Profile profile;
  final DateTime savedAt;
}

class ProfileCache {
  static const _key = 'profile_cache_v3';
  // Format lama menyimpan telepon & alamat utuh; dibuang saat cache diakses.
  static const _legacyKeys = ['profile_cache_v2'];

  Future<void> _purgeLegacy(SharedPreferences prefs) async {
    for (final k in _legacyKeys) {
      if (prefs.containsKey(k)) await prefs.remove(k);
    }
  }

  Future<void> save(Profile p) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await _purgeLegacy(prefs);
      await prefs.setString(
        _key,
        jsonEncode({
          'saved_at': DateTime.now().toUtc().toIso8601String(),
          'profile': p.toCacheJson(),
        }),
      );
    } catch (e) {
      debugPrint('ProfileCache.save gagal: $e');
    }
  }

  Future<CachedProfile?> readAny() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await _purgeLegacy(prefs);
      final raw = prefs.getString(_key);
      if (raw == null) return null;
      try {
        final map = jsonDecode(raw) as Map<String, dynamic>;
        return CachedProfile(
          Profile.fromJson(Map<String, dynamic>.from(map['profile'] as Map)),
          DateTime.tryParse('${map['saved_at']}')?.toLocal() ?? DateTime.now(),
        );
      } catch (_) {
        await prefs.remove(_key); // cache rusak: buang
        return null;
      }
    } catch (e) {
      debugPrint('ProfileCache.read gagal: $e');
      return null;
    }
  }

  Future<CachedProfile?> read(int userId) async {
    final c = await readAny();
    return (c != null && c.profile.userId == userId) ? c : null;
  }

  /// Hapus hanya jika cache milik [userId].
  Future<void> clear(int userId) async {
    final c = await readAny();
    if (c == null || c.profile.userId != userId) return;
    await clearAll();
  }

  Future<void> clearAll() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await _purgeLegacy(prefs);
      await prefs.remove(_key);
    } catch (e) {
      debugPrint('ProfileCache.clear gagal: $e');
    }
    try {
      await DefaultCacheManager().emptyCache(); // hapus foto avatar di disk
    } catch (e) {
      debugPrint('Hapus cache gambar gagal: $e');
    }
  }
}
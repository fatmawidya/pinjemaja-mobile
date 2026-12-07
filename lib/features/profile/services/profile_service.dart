import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:pinjem_aja_mobile/config/api_config.dart';
import 'package:pinjem_aja_mobile/core/services/api_exception.dart';
import 'package:pinjem_aja_mobile/features/profile/models/profile.dart';
import 'package:pinjem_aja_mobile/features/profile/models/public_profile.dart';

/// File avatar yang dipilih pengguna (bytes dari image_picker nanti).
class AvatarUpload {
  const AvatarUpload({
    required this.bytes,
    required this.filename,
    required this.mimeType, // contoh: 'image/jpeg'
  });

  final Uint8List bytes;
  final String filename;
  final String mimeType;
}

class ProfileService {
  ProfileService(this._request);

  final CookieRequest _request;

  String get _base => '${ApiConfig.baseUrl}/api/profile';

  // ---------- READ ----------

  Future<Profile> getMe() async {
    final headers = await _headers();
    final response = await _guard(
        () => http.get(Uri.parse('$_base/me/'), headers: headers));
    final map = _ensureOk(_decode(response));
    return _toProfile(map);
  }

  Future<PublicProfile> getPublic(int userId) async {
    // endpoint publik: tidak perlu cookie
    final response =
        await _guard(() => http.get(Uri.parse('$_base/$userId/')));
    final map = _ensureOk(_decode(response));
    return _toPublicProfile(map);  
  }

  // ---------- UPDATE ----------

  /// [fields] hanya berisi field yang berubah, contoh:
  /// {'bio': 'Halo', 'city': 'Depok'}. Kirim string kosong untuk
  /// mengosongkan field pembayaran.
  Future<Profile> updateMe(
    Map<String, String> fields, {
    AvatarUpload? avatar,
  }) async {
    final jsonHeaders = await _headers(json: true);
    final baseHeaders = await _headers();
    final http.Response response = await _guard(() async {
      if (avatar == null) {
        return http.patch(
          Uri.parse('$_base/me/'),
          headers: jsonHeaders,
          body: jsonEncode(fields),
        );
      }
      final req = http.MultipartRequest('PATCH', Uri.parse('$_base/me/'))
        ..headers.addAll(baseHeaders)
        ..fields.addAll(fields)
        ..files.add(http.MultipartFile.fromBytes(
          'avatar',
          avatar.bytes,
          filename: avatar.filename,
          contentType: MediaType.parse(avatar.mimeType),
        ));
      return http.Response.fromStream(await req.send());
    });
    final map = _ensureOk(_decode(response));
    return _toProfile(map);
  }

  Future<Profile> deleteAvatar() async {
    final headers = await _headers();
    final response = await _guard(
        () => http.delete(Uri.parse('$_base/avatar/'), headers: headers));
    final map = _ensureOk(_decode(response));
    return _toProfile(map);
  }

  Future<String> deleteAccount({
    required String password,
    required bool permanent,
  }) async {
    final headers = await _headers(json: true);
    final response = await _guard(() => http.post(
          Uri.parse('$_base/delete/'),
          headers: headers,
          body: jsonEncode({'password': password, 'permanent': permanent}),
        ));
    final map = _ensureOk(_decode(response));
    return (map['message'] ?? 'Berhasil.').toString();
  }

  // ---------- helper ----------

  /// Cookie sesi dibawa dari CookieRequest. Content-Type diatur sendiri.
  Future<Map<String, String>> _headers({bool json = false}) async {
    await _request.init(); // muat cookie tersimpan (cold start)
    final h = Map<String, String>.from(_request.headers)
      ..removeWhere((k, _) => k.toLowerCase() == 'content-type');
    if (json) h['Content-Type'] = 'application/json';
    return h;
  }

  dynamic _decode(http.Response r) {
    try {
      final body = utf8.decode(r.bodyBytes);
      final decoded = body.isEmpty ? <String, dynamic>{} : jsonDecode(body);
      if (decoded is Map) {
        return {...decoded, '_statusCode': r.statusCode};
      }
    } catch (_) {}
    return {'status': false, '_statusCode': r.statusCode};
  }

  Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException(
          'Tidak dapat terhubung ke server. Periksa koneksi internetmu.');
    }
  }

  Map<String, dynamic> _ensureOk(dynamic res) {
    final map = res is Map ? Map<String, dynamic>.from(res) : <String, dynamic>{};
    if (map['status'] == true) return map;

    final code = map['_statusCode'] as int?;
    if (code == 401 || code == 403) {
      throw ApiException('Sesi berakhir. Silakan masuk lagi.', statusCode: 401);
    }
    if (code == 404) {
      throw ApiException('Data tidak ditemukan.', statusCode: 404);
    }

    final errors = <String, List<String>>{};
    final raw = map['errors'];
    if (raw is Map) {
      raw.forEach((k, v) {
        errors['$k'] = v is List ? v.map((e) => '$e').toList() : ['$v'];
      });
    }
    throw ApiException(
      (map['message'] ?? map['detail'] ?? 'Terjadi kesalahan.').toString(),
      fieldErrors: errors,
      statusCode: code,
    );
  }

  Map<String, dynamic> _profileMap(Map<String, dynamic> body) {
    final raw = body['profile'];
    if (raw is! Map) {
      throw ApiException(
        'Respons server tidak sesuai format yang diharapkan.',
        statusCode: 502,
      );
    }
    return Map<String, dynamic>.from(raw);
  }

  Profile _toProfile(Map<String, dynamic> body) {
    try {
      return Profile.fromJson(_profileMap(body));
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException('Data profil dari server tidak valid.', statusCode: 502);
    }
  }

  PublicProfile _toPublicProfile(Map<String, dynamic> body) {
    try {
      return PublicProfile.fromJson(_profileMap(body));
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException('Data profil dari server tidak valid.', statusCode: 502);
    }
  }
}
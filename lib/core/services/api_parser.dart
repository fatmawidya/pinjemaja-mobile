import 'dart:convert';
import 'package:http/http.dart' as http;
import 'api_exception.dart';

class ApiParser {
  static dynamic decode(http.Response r) {
    try {
      final body = utf8.decode(r.bodyBytes);
      final decoded = body.isEmpty ? <String, dynamic>{} : jsonDecode(body);
      if (decoded is Map) {
        return {...decoded, '_statusCode': r.statusCode};
      }
    } catch (_) {}
    return {'status': false, '_statusCode': r.statusCode};
  }

  static Map<String, dynamic> ensureOk(dynamic res) {
    final map = res is Map ? Map<String, dynamic>.from(res) : <String, dynamic>{};
    if (map['status'] == true) return map;

    final code = map['_statusCode'] as int?;
    if (code == 401) {
      throw ApiException('Sesi berakhir. Silakan masuk lagi.', statusCode: 401);
    }

    // 403 = Akses ditolak (sudah login, tapi tidak punya izin)
    if (code == 403) {
      throw ApiException('Akses ditolak. Kamu tidak memiliki izin untuk tindakan ini.', statusCode: 403);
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

  static List<T> parseList<T>(
    http.Response response,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    final map = ensureOk(decode(response));
    final data = map['data'] as List<dynamic>? ?? [];
    return data
        .map((e) => fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static T parseData<T>(
    http.Response response,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    final map = ensureOk(decode(response));
    final data = map['data'];
    if (data is! Map<String, dynamic>) {
      throw ApiException('Respons server tidak sesuai format.');
    }
    return fromJson(data);
  }
}
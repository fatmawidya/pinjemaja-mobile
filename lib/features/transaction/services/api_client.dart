import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:pinjem_aja_mobile/config/api_config.dart';
import 'package:pinjem_aja_mobile/core/services/api_exception.dart';
import 'package:pinjem_aja_mobile/features/transaction/models/transaction.dart';
import 'package:pinjem_aja_mobile/features/transaction/models/action.dart';
import 'package:pinjem_aja_mobile/features/transaction/models/transaction_request.dart';

class ApiClient {
  ApiClient(this._request, {String? baseUrl})
    : baseUrl = baseUrl ?? ApiConfig.baseUrl;

  final CookieRequest _request;
  final String baseUrl;

  String get _base => '$baseUrl/api/transactions';

  // HEADER
  Future<Map<String, String>> _headers({bool json = false}) async {
    await _request.init(); // muat cookie tersimpan (cold start)
    final h = Map<String, String>.from(_request.headers)
      ..removeWhere((k, _) => k.toLowerCase() == 'content-type');
    if (json) h['Content-Type'] = 'application/json';
    return h;
  }

  // READ
  //minjam
  Future<List<Transaction>> getBorrowed({String status = 'semua'}) async {
    final headers = await _headers();
    final response = await _guard(
      () => http
          .get(Uri.parse('$_base/borrowed/?status=$status'), headers: headers)
          .timeout(const Duration(seconds: 15)),
    );
    return _parseList(_decode(response));
  }

  // permintaan masuk
  Future<List<Transaction>> getIncoming({String status = 'semua'}) async {
    final headers = await _headers();
    final response = await _guard(
      () => http
          .get(Uri.parse('$_base/incoming/?status=$status'), headers: headers)
          .timeout(const Duration(seconds: 15)),
    );
    return _parseList(_decode(response));
  }

// detail
  Future<Transaction> getDetail(String id) async {
    final headers = await _headers();
    final response = await _guard(
      () => http
          .get(Uri.parse('$_base/$id/'), headers: headers)
          .timeout(const Duration(seconds: 15)),
    );
    return _parseData(_decode(response));
  }

  // create
  Future<Transaction> createTransaction(
    String itemId,
    TransactionCreateRequest request,
  ) async {
    final headers = await _headers(json: true);
    final response = await _guard(
      () => http
          .post(
            Uri.parse('$_base/create/$itemId/'),
            headers: headers,
            body: jsonEncode(request.toJson()),
          )
          .timeout(const Duration(seconds: 15)),
    );
    return _parseData(_decode(response));
  }

  // update
  Future<Transaction> updateTransaction(
    String id,
    TransactionUpdateRequest request,
  ) async {
    final headers = await _headers(json: true);
    final response = await _guard(
      () => http
          .patch(
            Uri.parse('$_base/$id/'),
            headers: headers,
            body: jsonEncode(request.toJson()),
          )
          .timeout(const Duration(seconds: 15)),
    );
    return _parseData(_decode(response));
  }

  // aksi
  Future<Transaction> kirimAksi(
    String id,
    TransactionAction action, {
    String? alasan,
  }) async {
    final headers = await _headers(json: true);
    final response = await _guard(
      () => http
          .post(
            Uri.parse('$_base/$id/action/'),
            headers: headers,
            body: jsonEncode(action.toJson(reason: alasan)),
          )
          .timeout(const Duration(seconds: 15)),
    );
    return _parseData(_decode(response));
  }

  // rating
  Future<Transaction> kirimRating(
    String id, {
    int? rating,
    bool skip = false,
  }) async {
    final headers = await _headers(json: true);
    final body = skip
        ? {'action': 'skip'}
        : {'action': 'rate', 'rating': rating};
    final response = await _guard(
      () => http
          .post(
            Uri.parse('$_base/$id/rating/'),
            headers: headers,
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 15)),
    );
    return _parseData(_decode(response));
  }

  //UPLOAD BUKTI (multi part + cookie)
  Future<Transaction> uploadBukti(
    String id,
    List<int> fileBytes,
    String filename, {
    String mimeType = 'image/jpeg',
  }) async {
    final baseHeaders = await _headers();
    final response = await _guard(() async {
      final req =
          http.MultipartRequest('POST', Uri.parse('$_base/$id/upload-proof/'))
            ..headers.addAll(baseHeaders)
            ..files.add(
              http.MultipartFile.fromBytes(
                'bukti_pembayaran',
                fileBytes,
                filename: filename,
                contentType: MediaType.parse(mimeType),
              ),
            );
      final streamed = await req.send().timeout(const Duration(seconds: 30));
      return http.Response.fromStream(streamed);
    });
    return _parseData(_decode(response));
  }

  // ==========
  // PARSER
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

  List<Transaction> _parseList(dynamic res) {
    final map = _ensureOk(res);
    final data = map['data'] as List<dynamic>? ?? [];
    return data
        .map((e) => Transaction.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Transaction _parseData(dynamic res) {
    final map = _ensureOk(res);
    final data = map['data'];
    if (data is! Map<String, dynamic>) {
      throw ApiException('Respons server tidak sesuai format.');
    }
    return Transaction.fromJson(data);
  }

  Map<String, dynamic> _ensureOk(dynamic res) {
    final map = res is Map
        ? Map<String, dynamic>.from(res)
        : <String, dynamic>{};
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

  Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException(
        'Tidak dapat terhubung ke server. Periksa koneksi internetmu.',
      );
    }
  }
}

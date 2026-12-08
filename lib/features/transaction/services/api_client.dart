import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:pinjem_aja_mobile/config/api_config.dart';
import 'package:pinjem_aja_mobile/core/services/api_guard.dart';
import 'package:pinjem_aja_mobile/core/services/api_parser.dart';
import 'package:pinjem_aja_mobile/features/transaction/models/transaction.dart';
import 'package:pinjem_aja_mobile/features/transaction/models/action.dart';
import 'package:pinjem_aja_mobile/features/transaction/models/transaction_request.dart';

class ApiClient {
  ApiClient(this._getToken, {String? baseUrl})
      : baseUrl = baseUrl ?? ApiConfig.baseUrl;

  final String? Function() _getToken;
  final String baseUrl;

  Map<String, String> get imageHeaders {
    final token = _getToken();
    return {
      if (token != null && token.isNotEmpty) 'Authorization': 'Token $token',
    };
  }

  String resolveMediaUrl(String url) {
    final uri = Uri.parse(url);
    return uri.hasScheme ? url : Uri.parse(baseUrl).resolve(url).toString();
  }

  String get _base => '$baseUrl/api/transactions';

  // HEADER (token auth)
  Future<Map<String, String>> _headers({bool json = false}) async {
    final h = <String, String>{
      'Accept': 'application/json',
      if (json) 'Content-Type': 'application/json',
    };
    final token = _getToken();
    if (token != null && token.isNotEmpty) {
      h['Authorization'] = 'Token $token';
    }
    return h;
  }

  // READ
  Future<List<Transaction>> getBorrowed({String status = 'semua'}) async {
    final headers = await _headers();
    final response = await ApiGuard.run(
      () => http
          .get(Uri.parse('$_base/borrowed/?status=$status'), headers: headers)
          .timeout(const Duration(seconds: 15)),
    );
    return ApiParser.parseList(response, Transaction.fromJson);   // ← pakai ApiParser
  }

  Future<List<Transaction>> getIncoming({String status = 'semua'}) async {
    final headers = await _headers();
    final response = await ApiGuard.run(
      () => http
          .get(Uri.parse('$_base/incoming/?status=$status'), headers: headers)
          .timeout(const Duration(seconds: 15)),
    );
    return ApiParser.parseList(response, Transaction.fromJson);
  }

  Future<Transaction> getDetail(String id) async {
    final headers = await _headers();
    final response = await ApiGuard.run(
      () => http
          .get(Uri.parse('$_base/$id/'), headers: headers)
          .timeout(const Duration(seconds: 15)),
    );
    return ApiParser.parseData(response, Transaction.fromJson);
  }

  // CREATE
  Future<Transaction> createTransaction(
    String itemId,
    TransactionCreateRequest request,
  ) async {
    final headers = await _headers(json: true);
    final response = await ApiGuard.run(
      () => http
          .post(
            Uri.parse('$_base/create/$itemId/'),
            headers: headers,
            body: jsonEncode(request.toJson()),
          )
          .timeout(const Duration(seconds: 15)),
    );
    return ApiParser.parseData(response, Transaction.fromJson);
  }

  // UPDATE
  Future<Transaction> updateTransaction(
    String id,
    TransactionUpdateRequest request,
  ) async {
    final headers = await _headers(json: true);
    final response = await ApiGuard.run(
      () => http
          .patch(
            Uri.parse('$_base/$id/'),
            headers: headers,
            body: jsonEncode(request.toJson()),
          )
          .timeout(const Duration(seconds: 15)),
    );
    return ApiParser.parseData(response, Transaction.fromJson);
  }


  // AKSI
  Future<Transaction> kirimAksi(
    String id,
    TransactionAction action, {
    String? alasan,
  }) async {
    final headers = await _headers(json: true);
    final response = await ApiGuard.run(
      () => http
          .post(
            Uri.parse('$_base/$id/action/'),
            headers: headers,
            body: jsonEncode(action.toJson(reason: alasan)),
          )
          .timeout(const Duration(seconds: 15)),
    );
    return ApiParser.parseData(response, Transaction.fromJson);
  }

  // RATING
  Future<Transaction> kirimRating(
    String id, {
    int? rating,
    bool skip = false,
  }) async {
    final headers = await _headers(json: true);
    final body = skip
        ? {'action': 'skip'}
        : {'action': 'rate', 'rating': rating};
    final response = await ApiGuard.run(
      () => http
          .post(
            Uri.parse('$_base/$id/rating/'),
            headers: headers,
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 15)),
    );
    return ApiParser.parseData(response, Transaction.fromJson);
  }

  // UPLOAD BUKTI
  Future<Transaction> uploadBukti(
    String id,
    List<int> fileBytes,
    String filename, {
    String mimeType = 'image/jpeg',
  }) async {
    final headers = await _headers();
    final response = await ApiGuard.run(() async {
      final req = http.MultipartRequest(
        'POST',
        Uri.parse('$_base/$id/upload-proof/'),
      )
        ..headers.addAll(headers)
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
    return ApiParser.parseData(response, Transaction.fromJson);
  }
}

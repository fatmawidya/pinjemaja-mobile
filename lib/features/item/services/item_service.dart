import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:pinjem_aja_mobile/config/api_config.dart';
import 'package:pinjem_aja_mobile/core/services/api_exception.dart';
import 'package:pinjem_aja_mobile/features/item/models/item.dart';

class ItemApiException extends ApiException {
  ItemApiException(
    super.message, {
    super.fieldErrors = const {},
    super.statusCode,
    this.code,
  });

  final String? code;
}

class ItemService {
  ItemService(
    this._request, {
    this.httpClient,
    String? baseUrl,
    this.authToken,
    this.tokenProvider,
  }) : _customBaseUrl = baseUrl;

  final CookieRequest? _request;
  final http.Client? httpClient;
  final String? _customBaseUrl;
  final String? authToken;
  final FutureOr<String?> Function()? tokenProvider;

  String get _baseUrl {
    final raw = (_customBaseUrl ?? ApiConfig.baseUrl).trim();
    return raw.endsWith('/') ? raw.substring(0, raw.length - 1) : raw;
  }

  String get _base => '$_baseUrl/api/items';

  // ---------- READ ----------

  Future<List<ItemSummary>> fetchItems({
    int? ownerId,
    String? category,
  }) async {
    final query = <String, String>{};
    if (ownerId != null) query['owner'] = ownerId.toString();
    if (category != null && category.trim().isNotEmpty) {
      query['category'] = category.trim();
    }
    final uri = Uri.parse('$_base/').replace(
      queryParameters: query.isEmpty ? null : query,
    );

    final response = await _send((client) => client.get(
          uri,
          headers: const {'Accept': 'application/json'},
        ));
    final map = _ensureOk(_decode(response));
    return _parseItems(map);
  }

  Future<List<ItemSummary>> fetchMyItems() async {
    final headers = await _headers();
    final response = await _send((client) => client.get(
          Uri.parse('$_base/my/'),
          headers: headers,
        ));
    final map = _ensureOk(_decode(response));
    return _parseItems(map);
  }

  Future<ItemDetail> fetchItemDetail(String itemId) async {
    final headers = await _headers();
    final response = await _send((client) => client.get(
          Uri.parse('$_base/$itemId/'),
          headers: headers,
        ));
    final map = _ensureOk(_decode(response));
    return _parseItemDetail(map);
  }

  // ---------- WRITE ----------

  Future<ItemDetail> createItem({
    required String name,
    required String description,
    required String category,
    required String price,
    required String condition,
    List<ItemImageUpload> images = const [],
  }) async {
    final fields = <String, String>{
      'name': name,
      'description': description,
      'category': category,
      'price': price,
      'condition': condition,
    };

    final response = await _sendWithOptionalImages(
      method: 'POST',
      uri: Uri.parse('$_base/'),
      fields: fields,
      images: images,
    );
    final map = _ensureOk(_decode(response));
    return _parseItemDetail(map);
  }

  Future<ItemDetail> updateItem(
    String itemId, {
    required String name,
    required String description,
    required String category,
    required String price,
    required String condition,
    List<ItemImageUpload> newImages = const [],
  }) async {
    final fields = <String, String>{
      'name': name,
      'description': description,
      'category': category,
      'price': price,
      'condition': condition,
    };

    final response = await _sendWithOptionalImages(
      method: 'PATCH',
      uri: Uri.parse('$_base/$itemId/'),
      fields: fields,
      images: newImages,
    );
    final map = _ensureOk(_decode(response));
    return _parseItemDetail(map);
  }

  Future<String> deleteItem(String itemId) async {
    final headers = await _headers();
    final response = await _send((client) => client.delete(
          Uri.parse('$_base/$itemId/'),
          headers: headers,
        ));
    final map = _ensureOk(_decode(response));
    return (map['message'] ?? 'Barang berhasil dihapus.').toString();
  }

  Future<String> deleteItemImage(String itemId, int imageId) async {
    final headers = await _headers();
    final response = await _send((client) => client.delete(
          Uri.parse('$_base/$itemId/images/$imageId/'),
          headers: headers,
        ));
    final map = _ensureOk(_decode(response));
    return (map['message'] ?? 'Foto berhasil dihapus.').toString();
  }

  // ---------- HELPERS ----------

  Future<http.Response> _sendWithOptionalImages({
    required String method,
    required Uri uri,
    required Map<String, String> fields,
    required List<ItemImageUpload> images,
  }) async {
    if (images.isEmpty) {
      final headers = await _headers(json: true);
      return _send((client) {
        if (method == 'POST') {
          return client.post(uri, headers: headers, body: jsonEncode(fields));
        }
        return client.patch(uri, headers: headers, body: jsonEncode(fields));
      });
    }

    final headers = await _headers();
    return _send((client) async {
      final req = http.MultipartRequest(method, uri)
        ..headers.addAll(headers)
        ..fields.addAll(fields);
      for (final img in images) {
        req.files.add(
          http.MultipartFile.fromBytes(
            'images',
            img.bytes,
            filename: img.filename,
            contentType: MediaType.parse(img.mimeType),
          ),
        );
      }
      final streamed = await client.send(req);
      return http.Response.fromStream(streamed);
    });
  }

  Future<Map<String, String>> _headers({bool json = false}) async {
    final h = <String, String>{'Accept': 'application/json'};

    final rawToken = (tokenProvider != null ? await tokenProvider!() : authToken)
        ?.trim();
    if (rawToken != null && rawToken.isNotEmpty) {
      h['Authorization'] =
          rawToken.contains(' ') ? rawToken : 'Token $rawToken';
    } else {
      final req = _request;
      if (req != null) {
        await req.init();
        h.addAll(req.headers);
        h.removeWhere((k, _) => k.toLowerCase() == 'content-type');
        if (kIsWeb) {
          h.removeWhere((k, _) => k.toLowerCase() == 'cookie');
        }
      }
    }

    if (json) h['Content-Type'] = 'application/json';
    return h;
  }

  Future<http.Response> _send(
    Future<http.Response> Function(http.Client client) action,
  ) async {
    final client = httpClient ?? http.Client();
    final shouldClose = httpClient == null;
    try {
      return await action(client);
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ItemApiException(
        'Tidak dapat terhubung ke server. Periksa koneksi internetmu.',
      );
    } finally {
      if (shouldClose) {
        client.close();
      }
    }
  }

  Map<String, dynamic> _decode(http.Response r) {
    try {
      final body = utf8.decode(r.bodyBytes);
      final decoded = body.isEmpty ? <String, dynamic>{} : jsonDecode(body);
      if (decoded is Map) {
        return {...Map<String, dynamic>.from(decoded), '_statusCode': r.statusCode};
      }
    } catch (_) {}
    return {'status': false, '_statusCode': r.statusCode};
  }

  Map<String, dynamic> _ensureOk(Map<String, dynamic> map) {
    if (map['status'] == true) return map;

    final statusCode = map['_statusCode'] as int?;
    final code = map['code']?.toString();
    final rawMessage = (map['message'] ?? map['detail'] ?? '').toString().trim();

    if (statusCode == 401) {
      throw ItemApiException(
        rawMessage.isNotEmpty ? rawMessage : 'Sesi berakhir. Silakan masuk lagi.',
        statusCode: 401,
        code: code,
      );
    }

    final errors = <String, List<String>>{};
    final rawErrors = map['errors'];
    if (rawErrors is Map) {
      rawErrors.forEach((k, v) {
        errors['$k'] = v is List ? v.map((e) => '$e').toList() : ['$v'];
      });
    }

    throw ItemApiException(
      rawMessage.isNotEmpty ? rawMessage : 'Terjadi kesalahan.',
      fieldErrors: errors,
      statusCode: statusCode,
      code: code,
    );
  }

  List<ItemSummary> _parseItems(Map<String, dynamic> body) {
    final rawItems = body['items'];
    if (rawItems is! List) {
      throw ItemApiException('Respons server tidak sesuai format yang diharapkan.');
    }
    try {
      return rawItems
          .whereType<Map>()
          .map((raw) {
            final map = Map<String, dynamic>.from(raw);
            map['image_url'] = _resolveUrl(map['image_url']?.toString());
            return ItemSummary.fromJson(map);
          })
          .toList();
    } catch (_) {
      throw ItemApiException('Data barang dari server tidak valid.');
    }
  }

  ItemDetail _parseItemDetail(Map<String, dynamic> body) {
    final rawItem = body['item'];
    if (rawItem is! Map) {
      throw ItemApiException('Respons server tidak sesuai format yang diharapkan.');
    }
    try {
      final map = Map<String, dynamic>.from(rawItem);
      map['image_url'] = _resolveUrl(map['image_url']?.toString());
      if (map['images'] is List) {
        map['images'] = (map['images'] as List)
            .whereType<Map>()
            .map((img) {
              final imgMap = Map<String, dynamic>.from(img);
              imgMap['url'] = _resolveUrl(imgMap['url']?.toString()) ?? '';
              return imgMap;
            })
            .toList();
      }
      if (map['owner'] is Map) {
        final ownerMap = Map<String, dynamic>.from(map['owner'] as Map);
        ownerMap['avatar_url'] = _resolveUrl(ownerMap['avatar_url']?.toString());
        map['owner'] = ownerMap;
      }
      return ItemDetail.fromJson(map);
    } catch (_) {
      throw ItemApiException('Data detail barang dari server tidak valid.');
    }
  }

  String? _resolveUrl(String? rawUrl) {
    if (rawUrl == null || rawUrl.trim().isEmpty) return null;
    final trimmed = rawUrl.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    final normalized = trimmed.startsWith('/') ? trimmed : '/$trimmed';
    return '$_baseUrl$normalized';
  }
}

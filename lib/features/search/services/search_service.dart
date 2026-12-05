import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:pinjem_aja_mobile/config/api_config.dart';

import '../models/search_filter.dart';
import '../models/search_history.dart';
import '../models/search_item.dart';

class SearchException implements Exception {
  final String message;
  final Map<String, List<String>>? fieldErrors;
  final int? statusCode;

  const SearchException(
    this.message, {
    this.fieldErrors,
    this.statusCode,
  });

  @override
  String toString() => message;
}

class SearchResult {
  final List<SearchItem> items;
  final int count;
  final List<SearchHistoryItem> history;
  final String? userCity;

  const SearchResult({
    required this.items,
    required this.count,
    required this.history,
    this.userCity,
  });
}

class SearchFilterOptions {
  final List<String> locations;
  final List<FilterOption> categories;
  final List<FilterOption> conditions;
  final String? userCity;

  const SearchFilterOptions({
    required this.locations,
    required this.categories,
    required this.conditions,
    this.userCity,
  });
}

class SearchService {
  final String? _customBaseUrl;
  final http.Client? httpClient;

  SearchService({
    String? baseUrl,
    this.httpClient,
  }) : _customBaseUrl = baseUrl;

  String get baseUrl {
    final raw = (_customBaseUrl ?? ApiConfig.baseUrl).trim();
    return raw.endsWith('/') ? raw.substring(0, raw.length - 1) : raw;
  }

  Uri _buildUri(String path, [Map<String, String>? queryParameters]) {
    final cleanPath = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$baseUrl$cleanPath');
    if (queryParameters == null || queryParameters.isEmpty) {
      return uri;
    }
    return uri.replace(queryParameters: queryParameters);
  }

  String? resolveImageUrl(String? rawUrl) {
    if (rawUrl == null || rawUrl.trim().isEmpty) return null;
    final trimmed = rawUrl.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    final normalizedPath = trimmed.startsWith('/') ? trimmed : '/$trimmed';
    return '$baseUrl$normalizedPath';
  }

  /// Muat cookie sesi yang tersimpan (cold start) sebelum mengirim request HTTP.
  Future<Map<String, String>> _buildHeaders(CookieRequest? request) async {
    final headers = <String, String>{'Accept': 'application/json'};
    if (request != null) {
      await request.init();
      headers.addAll(request.headers);
      headers.removeWhere((k, _) => k.toLowerCase() == 'content-type');
    }
    return headers;
  }

  Future<Map<String, dynamic>> _getJson(
    Uri uri, {
    CookieRequest? request,
  }) async {
    if (kIsWeb && request != null && httpClient == null) {
      try {
        await request.init();
        final dynamic data = await request.get(uri.toString());
        return _ensureMap(data);
      } on SearchException {
        rethrow;
      } catch (_) {
        throw const SearchException(
          'Tidak dapat terhubung ke server. Periksa koneksi internetmu.',
        );
      }
    }

    final headers = await _buildHeaders(request);
    return _sendHttp((client) => client.get(uri, headers: headers));
  }

  Future<Map<String, dynamic>> _deleteJson(
    Uri uri, {
    CookieRequest? request,
  }) async {
    if (kIsWeb && request != null && httpClient == null) {
      try {
        await request.init();
        // CookieRequest menyediakan post; endpoint Django menerima DELETE & POST.
        final dynamic data = await request.post(uri.toString(), const {});
        return _ensureMap(data);
      } on SearchException {
        rethrow;
      } catch (_) {
        throw const SearchException(
          'Tidak dapat terhubung ke server. Periksa koneksi internetmu.',
        );
      }
    }

    final headers = await _buildHeaders(request);
    return _sendHttp((client) => client.delete(uri, headers: headers));
  }

  Future<Map<String, dynamic>> _sendHttp(
    Future<http.Response> Function(http.Client client) action,
  ) async {
    final client = httpClient ?? http.Client();
    final shouldClose = httpClient == null;
    try {
      final response = await action(client);
      return _decodeHttpResponse(response);
    } on SearchException {
      rethrow;
    } catch (_) {
      throw const SearchException(
        'Tidak dapat terhubung ke server. Periksa koneksi internetmu.',
      );
    } finally {
      if (shouldClose) {
        client.close();
      }
    }
  }

  Map<String, dynamic> _decodeHttpResponse(http.Response response) {
    Map<String, dynamic> body = {};
    if (response.bodyBytes.isNotEmpty) {
      try {
        final decoded = jsonDecode(utf8.decode(response.bodyBytes));
        if (decoded is Map) {
          body = Map<String, dynamic>.from(decoded);
        }
      } catch (_) {
        // Biarkan body kosong agar jatuh ke error handling status HTTP di bawah.
      }
    }

    if (response.statusCode == 401 || response.statusCode == 403) {
      final rawMessage =
          (body['message'] ?? body['detail'] ?? '').toString().trim();
      throw SearchException(
        rawMessage.isNotEmpty
            ? rawMessage
            : 'Sesi berakhir. Silakan masuk kembali.',
        statusCode: response.statusCode,
      );
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (body.isEmpty) {
        throw const SearchException('Format respons server tidak valid.');
      }
      if (body['status'] == false) {
        throw SearchException(
          (body['message'] ?? 'Terjadi kesalahan saat memuat pencarian.')
              .toString(),
          fieldErrors: _parseFieldErrors(body['errors']),
          statusCode: response.statusCode,
        );
      }
      return body;
    }

    final message = (body['message'] ??
            body['detail'] ??
            'Permintaan gagal (${response.statusCode}). Coba lagi.')
        .toString();
    final errors = _parseFieldErrors(body['errors']);
    throw SearchException(
      message,
      fieldErrors: errors,
      statusCode: response.statusCode,
    );
  }

  Map<String, dynamic> _ensureMap(dynamic data) {
    if (data is Map) {
      final map = Map<String, dynamic>.from(data);
      if (map['status'] == false) {
        throw SearchException(
          (map['message'] ?? 'Terjadi kesalahan saat memuat pencarian.')
              .toString(),
          fieldErrors: _parseFieldErrors(map['errors']),
        );
      }
      if (map['detail'] != null && map['status'] != true) {
        throw SearchException(
          map['detail'].toString(),
          statusCode: 401,
        );
      }
      return map;
    }
    throw const SearchException('Format respons server tidak valid.');
  }

  Map<String, List<String>>? _parseFieldErrors(dynamic raw) {
    if (raw is! Map) return null;
    final result = <String, List<String>>{};
    raw.forEach((key, value) {
      if (value is List) {
        result[key.toString()] = value.map((e) => e.toString()).toList();
      } else if (value != null) {
        result[key.toString()] = [value.toString()];
      }
    });
    return result.isEmpty ? null : result;
  }

  Future<SearchResult> searchItems(
    SearchFilter filter, {
    CookieRequest? request,
  }) async {
    final uri = _buildUri('/api/search/', filter.toQueryParameters());
    final data = await _getJson(uri, request: request);

    final rawItems = (data['items'] as List?) ?? const [];
    final items = rawItems
        .whereType<Map>()
        .map((raw) {
          final map = Map<String, dynamic>.from(raw);
          map['image_url'] = resolveImageUrl(map['image_url']?.toString());
          return SearchItem.fromJson(map);
        })
        .toList();

    final rawHistory = (data['history'] as List?) ?? const [];
    final history = rawHistory
        .whereType<Map>()
        .map((raw) => SearchHistoryItem.fromJson(Map<String, dynamic>.from(raw)))
        .toList();

    final count = data['count'] is int ? data['count'] as int : items.length;
    final userCity = data['user_city']?.toString();

    return SearchResult(
      items: items,
      count: count,
      history: history,
      userCity: (userCity != null && userCity.trim().isNotEmpty)
          ? userCity.trim()
          : null,
    );
  }

  Future<SearchFilterOptions> fetchFilterOptions({
    CookieRequest? request,
  }) async {
    final uri = _buildUri('/api/search/locations/');
    final data = await _getJson(uri, request: request);

    final locations = ((data['locations'] as List?) ?? const [])
        .map((e) => e.toString())
        .where((e) => e.trim().isNotEmpty)
        .toList();

    final categories = ((data['categories'] as List?) ?? const [])
        .whereType<Map>()
        .map((raw) => FilterOption.fromJson(Map<String, dynamic>.from(raw)))
        .toList();

    final conditions = ((data['conditions'] as List?) ?? const [])
        .whereType<Map>()
        .map((raw) => FilterOption.fromJson(Map<String, dynamic>.from(raw)))
        .toList();

    final userCity = data['user_city']?.toString();

    return SearchFilterOptions(
      locations: locations.isNotEmpty ? locations : SearchFilter.defaultLocations,
      categories:
          categories.isNotEmpty ? categories : SearchFilter.defaultCategories,
      conditions:
          conditions.isNotEmpty ? conditions : SearchFilter.defaultConditions,
      userCity: (userCity != null && userCity.trim().isNotEmpty)
          ? userCity.trim()
          : null,
    );
  }

  Future<List<SearchHistoryItem>> fetchHistory({
    CookieRequest? request,
  }) async {
    final uri = _buildUri('/api/search/history/');
    final data = await _getJson(uri, request: request);
    final rawHistory = (data['history'] as List?) ?? const [];
    return rawHistory
        .whereType<Map>()
        .map((raw) => SearchHistoryItem.fromJson(Map<String, dynamic>.from(raw)))
        .toList();
  }

  Future<List<SearchHistoryItem>> deleteHistory(
    int historyId, {
    CookieRequest? request,
  }) async {
    final uri = _buildUri('/api/search/history/$historyId/');
    final data = await _deleteJson(uri, request: request);
    final rawHistory = (data['history'] as List?) ?? const [];
    return rawHistory
        .whereType<Map>()
        .map((raw) => SearchHistoryItem.fromJson(Map<String, dynamic>.from(raw)))
        .toList();
  }

  Future<void> clearHistory({
    CookieRequest? request,
  }) async {
    final uri = _buildUri('/api/search/history/clear/');
    await _deleteJson(uri, request: request);
  }
}

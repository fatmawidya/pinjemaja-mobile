import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:pinjem_aja_mobile/core/services/token_store.dart';
import 'package:pinjem_aja_mobile/config/api_config.dart';
import 'package:pinjem_aja_mobile/core/services/api_exception.dart';
import 'package:pinjem_aja_mobile/features/chat/models/chat_models.dart';

class ChatSessionExpired extends ApiException {
  ChatSessionExpired({super.statusCode})
    : super('Sesi berakhir. Masuk kembali untuk membuka chat.');
}

class ChatService {
  ChatService(this._tokens, {http.Client? client, String? baseUrl})
    : _client = client ?? http.Client(),
      _base = '${baseUrl ?? ApiConfig.baseUrl}/api/chat';

  final TokenStore _tokens;
  final http.Client _client;
  final String _base;

  void close() => _client.close();

  Future<List<ChatConversation>> inbox() async {
    final result = await _request('GET', 'conversations/');
    return _decode(
      () => _list(result['conversations'], ChatConversation.fromJson),
    );
  }

  Future<ChatConversation> start(String itemId) =>
      _start('start/${Uri.encodeComponent(itemId)}/');

  Future<ChatConversation> startForUser(int userId) =>
      _start('start/user/$userId/');

  Future<ChatConversation> _start(String path) async {
    final result = await _request('POST', path);
    return _decode(
      () => ChatConversation.fromJson(_object(result['conversation'])),
    );
  }

  Future<List<ChatMessage>> messages(int conversationId) async {
    final result = await _request(
      'GET',
      'conversations/$conversationId/messages/',
    );
    return _decode(() => _list(result['messages'], ChatMessage.fromJson));
  }

  Future<ChatMessage> send(int conversationId, String text, {String? itemId}) =>
      _write(
        'POST',
        'conversations/$conversationId/messages/',
        text,
        itemId: itemId,
      );

  Future<void> hide(int messageId) async {
    await _request('POST', 'messages/$messageId/hide/');
  }

  Future<ChatMessage> edit(int messageId, String text) =>
      _write('PATCH', 'messages/$messageId/', text);

  Future<ChatMessage> delete(int messageId) async {
    final result = await _request('DELETE', 'messages/$messageId/');
    return _decode(() => ChatMessage.fromJson(_object(result['chat_message'])));
  }

  Future<ChatMessage> _write(
    String method,
    String path,
    String text, {
    String? itemId,
  }) async {
    final result = await _request(
      method,
      path,
      body: {'text': text.trim(), 'item_id': ?itemId},
    );
    return _decode(() => ChatMessage.fromJson(_object(result['chat_message'])));
  }

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, String>? body,
  }) async {
    final request = http.Request(method, Uri.parse('$_base/$path'));
    await _tokens.ensureLoaded();
    final headers = _tokens.authHeaders;
    if (!headers.containsKey('Authorization')) {
      throw ChatSessionExpired(statusCode: 401);
    }
    final authorization = headers['Authorization'];
    late final http.Response response;
    try {
      request.headers.addAll(headers);
      request.headers['Accept'] = 'application/json';
      if (body != null) {
        request.headers['Content-Type'] = 'application/json; charset=UTF-8';
        request.body = jsonEncode(body);
      }
      response = await (() async {
        return http.Response.fromStream(await _client.send(request));
      })().timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw ApiException('Server terlalu lama merespons. Coba lagi.');
    } on Exception {
      throw ApiException('Koneksi ke server gagal. Coba lagi.');
    }

    final code = response.statusCode;
    if (code == 401) await _expireSession(code, authorization);
    if (code == 404 &&
        response.headers['content-type']?.contains('text/html') == true) {
      throw ApiException(
        'Endpoint chat belum tersedia di server.',
        statusCode: code,
      );
    }
    final result = _decode(
      () => _object(jsonDecode(utf8.decode(response.bodyBytes))),
      statusCode: code,
    );
    if (code < 200 || code >= 300 || result['status'] != true) {
      if (code == 403 && result['code'] == 'not_authenticated') {
        await _expireSession(code, authorization);
      }
      final errors = result['errors'];
      final textErrors = errors is Map ? errors['text'] : null;
      final message = result['message'] ?? result['detail'];
      throw ApiException(
        textErrors is List && textErrors.isNotEmpty
            ? textErrors.first.toString()
            : message is String
            ? message
            : 'Permintaan chat gagal. Coba lagi.',
        statusCode: code,
      );
    }
    return result;
  }

  Future<Never> _expireSession(int code, String? authorization) async {
    // A late response from the previous account must preserve the new account's token.
    if (_tokens.authHeaders['Authorization'] == authorization) {
      await _tokens.clear();
    }
    throw ChatSessionExpired(statusCode: code);
  }

  T _decode<T>(T Function() decode, {int? statusCode}) {
    try {
      return decode();
    } on FormatException {
      throw ApiException(
        'Respons server chat tidak valid.',
        statusCode: statusCode,
      );
    } on TypeError {
      throw ApiException(
        'Respons server chat tidak valid.',
        statusCode: statusCode,
      );
    }
  }

  static Map<String, dynamic> _object(Object? value) =>
      value as Map<String, dynamic>;

  static List<T> _list<T>(
    Object? value,
    T Function(Map<String, dynamic>) parse,
  ) => (value as List)
      .map((entry) => parse(_object(entry)))
      .toList(growable: false);
}

import 'package:flutter/foundation.dart';
import 'package:pinjem_aja_mobile/core/services/api_exception.dart';
import 'package:pinjem_aja_mobile/features/chat/models/chat_models.dart';
import 'package:pinjem_aja_mobile/features/chat/services/chat_service.dart';

class ChatInboxProvider extends ChangeNotifier {
  ChatInboxProvider(this._service);

  final ChatService _service;
  List<ChatConversation>? conversations;
  String? error;
  bool sessionExpired = false;
  bool loading = false;
  bool _disposed = false;

  Future<void> load() async {
    if (loading || _disposed) return;
    loading = true;
    error = null;
    notifyListeners();
    try {
      conversations = await _service.inbox();
      sessionExpired = false;
    } on ApiException catch (e) {
      error = e.message;
      sessionExpired = e is ChatSessionExpired;
    } finally {
      loading = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _service.close();
    super.dispose();
  }
}

class ChatThreadProvider extends ChangeNotifier {
  ChatThreadProvider(
    this._service, {
    this.conversation,
    this.itemId,
    this.targetUserId,
  }) : assert(conversation != null || itemId != null || targetUserId != null);

  final ChatService _service;
  final String? itemId;
  final int? targetUserId;
  ChatConversation? conversation;
  List<ChatMessage>? messages;
  String? error;
  bool sessionExpired = false;
  bool loading = false;
  bool saving = false;
  bool _disposed = false;
  int _revision = 0;

  Future<void> load({bool quiet = false}) async {
    if (loading || saving || _disposed || (quiet && sessionExpired)) return;
    final revision = _revision;
    loading = true;
    if (!quiet) notifyListeners();
    try {
      final target = targetUserId;
      final thread = conversation ??= await (target == null
          ? _service.start(itemId!)
          : _service.startForUser(target));
      if (_disposed) return;
      final result = await _service.messages(thread.id);
      if (revision != _revision) return;
      messages = result;
      error = null;
      sessionExpired = false;
    } on ApiException catch (e) {
      if (revision == _revision) {
        error = e.message;
        sessionExpired = e is ChatSessionExpired;
      }
    } finally {
      loading = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<void> send(String text) =>
      _save(() => _service.send(conversation!.id, text));

  Future<void> edit(int id, String text) =>
      _save(() => _service.edit(id, text));

  Future<void> delete(int id) => _save(() => _service.delete(id));

  Future<void> _save(Future<ChatMessage> Function() action) async {
    if (sessionExpired) throw ChatSessionExpired();
    if (saving || _disposed) {
      throw ApiException('Tunggu sampai permintaan sebelumnya selesai.');
    }
    saving = true;
    _revision++;
    notifyListeners();
    try {
      final updated = await action();
      final current = messages?.toList() ?? [];
      final index = current.indexWhere((message) => message.id == updated.id);
      if (index < 0) {
        current.add(updated);
      } else {
        current[index] = updated;
      }
      messages = current;
      error = null;
    } on ChatSessionExpired catch (e) {
      sessionExpired = true;
      error = e.message;
      rethrow;
    } finally {
      saving = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _service.close();
    super.dispose();
  }
}

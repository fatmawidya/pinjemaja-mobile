import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:pinjem_aja_mobile/core/services/api_exception.dart';
import 'package:pinjem_aja_mobile/features/chat/models/chat_models.dart';
import 'package:pinjem_aja_mobile/features/chat/services/chat_service.dart';

class ChatInboxProvider extends ChangeNotifier with WidgetsBindingObserver {
  ChatInboxProvider(this._service) {
    WidgetsBinding.instance.addObserver(this);
  }

  Timer? _refresh;
  int? _userId;
  int _revision = 0;
  bool unreadOnly = false;
  int get unreadPeopleCount => (conversations ?? [])
      .where((room) => room.unreadCount > 0)
      .map((room) => room.otherUserId?.toString() ?? room.otherUsername)
      .toSet()
      .length;
  List<ChatConversation> get visibleConversations => (conversations ?? [])
      .where((room) => !unreadOnly || room.unreadCount > 0)
      .toList();

  void filterUnread(bool value) {
    unreadOnly = value;
    notifyListeners();
  }

  void syncUser(int? id) {
    if (_userId == id) return;
    _userId = id;
    _refresh?.cancel();
    if (id != null) {
      _refresh = Timer.periodic(const Duration(seconds: 8), (_) {
        if (_userId != null &&
            !sessionExpired &&
            WidgetsBinding.instance.lifecycleState ==
                AppLifecycleState.resumed) {
          load(quiet: true);
        }
      });
    }
    _revision++;
    conversations = null;
    error = null;
    sessionExpired = false;
    loading = false;
    unreadOnly = false;
    scheduleMicrotask(() {
      if (_disposed) return;
      notifyListeners();
      if (_userId != null) load();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        _userId != null &&
        !sessionExpired) {
      load(quiet: true);
    }
  }

  final ChatService _service;
  List<ChatConversation>? conversations;
  String? error;
  bool sessionExpired = false;
  bool loading = false;
  bool _disposed = false;

  Future<void> load({bool quiet = false}) async {
    if (loading || _disposed || (quiet && sessionExpired)) return;
    final revision = _revision;
    loading = true;
    if (!quiet) error = null;
    if (!quiet) notifyListeners();
    try {
      final result = await _service.inbox();
      if (_disposed || revision != _revision) return;
      conversations = result;
      error = null;
      sessionExpired = false;
    } on ApiException catch (e) {
      if (_disposed || revision != _revision) return;
      error = e.message;
      sessionExpired = e is ChatSessionExpired;
    } finally {
      if (!_disposed && revision == _revision) {
        loading = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _refresh?.cancel();
    WidgetsBinding.instance.removeObserver(this);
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
  ChatItem? contextItem;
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
      if (messages == null && itemId != null) {
        contextItem ??= thread.contextItem;
      }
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

  Future<void> send(String text) async {
    await _save(
      () => _service.send(conversation!.id, text, itemId: contextItem?.id),
    );
    contextItem = null;
    if (!_disposed) notifyListeners();
  }

  void clearContext() {
    contextItem = null;
    notifyListeners();
  }

  Future<void> hide(int id) async {
    await _save(() async {
      await _service.hide(id);
      return null;
    }, hiddenId: id);
  }

  Future<void> edit(int id, String text) =>
      _save(() => _service.edit(id, text));

  Future<void> delete(int id) => _save(() => _service.delete(id));

  Future<void> _save(
    Future<ChatMessage?> Function() action, {
    int? hiddenId,
  }) async {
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
      if (hiddenId != null) {
        current.removeWhere((message) => message.id == hiddenId);
      }
      final index = current.indexWhere((message) => message.id == updated?.id);
      if (updated == null) {
        messages = current;
      } else if (index < 0) {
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

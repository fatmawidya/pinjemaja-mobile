import 'package:pinjem_aja_mobile/features/chat/widgets/message_bubble.dart';
import 'package:pinjem_aja_mobile/features/chat/widgets/chat_item_card.dart';
import 'package:pinjem_aja_mobile/features/profile/screens/public_profile_screen.dart';
import 'package:pinjem_aja_mobile/features/chat/widgets/message_delete_dialog.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:pinjem_aja_mobile/core/services/token_store.dart';
import 'package:pinjem_aja_mobile/core/services/api_exception.dart';
import 'package:pinjem_aja_mobile/features/chat/models/chat_models.dart';
import 'package:pinjem_aja_mobile/features/chat/providers/chat_provider.dart';
import 'package:pinjem_aja_mobile/features/chat/screens/chat_sign_in.dart';
import 'package:pinjem_aja_mobile/features/chat/services/chat_service.dart';
import 'package:pinjem_aja_mobile/features/chat/widgets/chat_status.dart';
import 'package:pinjem_aja_mobile/features/chat/widgets/message_composer.dart';
import 'package:pinjem_aja_mobile/features/profile/providers/auth_provider.dart';
import 'package:pinjem_aja_mobile/features/profile/screens/auth_screen.dart';
import 'package:provider/provider.dart';

class ChatThreadScreen extends StatelessWidget {
  const ChatThreadScreen({
    super.key,
    this.conversation,
    this.itemId,
    required int this.userId,
  }) : assert(conversation != null || itemId != null),
       targetUserId = null;

  const ChatThreadScreen._forUser({required int this.targetUserId})
    : conversation = null,
      itemId = null,
      userId = null;

  final ChatConversation? conversation;
  final String? itemId;
  final int? userId;
  final int? targetUserId;

  static Future<void> openForItem(BuildContext context, String itemId) async {
    final auth = context.read<AuthProvider?>();
    if (auth != null && (!auth.isLoggedIn || auth.user?['id'] is! int)) {
      if (!await signInForChat(context)) return;
    }
    if (!context.mounted) return;
    final viewerId = auth?.user?['id'];
    if (auth?.isLoggedIn != true || viewerId is! int) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masuk untuk membuka chat barang ini.')),
      );
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChatThreadScreen(itemId: itemId, userId: viewerId),
      ),
    );
  }

  static void openForUser(BuildContext context, int targetUserId) {
    final auth = context.read<AuthProvider>();
    if (auth.status == AuthStatus.unknown) auth.checkSession();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChatThreadScreen._forUser(targetUserId: targetUserId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final viewerId = auth.user?['id'];
    if (targetUserId != null && auth.status == AuthStatus.unknown) {
      return Scaffold(
        appBar: AppBar(title: const Text('Chat Pemilik')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (targetUserId != null && auth.status == AuthStatus.loggedOut) {
      return Scaffold(
        appBar: AppBar(title: const Text('Masuk untuk chat')),
        body: const AuthScreen(),
      );
    }
    if (!auth.isLoggedIn ||
        viewerId is! int ||
        (userId != null && viewerId != userId)) {
      return Scaffold(
        appBar: AppBar(title: const Text('Chat')),
        body: const ChatStatus(
          icon: Icons.lock_outline,
          title: 'Masuk kembali untuk membuka percakapan ini.',
        ),
      );
    }
    if (viewerId == targetUserId) {
      return Scaffold(
        appBar: AppBar(title: const Text('Chat')),
        body: const ChatStatus(
          icon: Icons.person_outline,
          title: 'Kamu tidak bisa chat dengan diri sendiri.',
        ),
      );
    }
    return ChangeNotifierProvider<ChatThreadProvider>(
      key: ValueKey(viewerId),
      create: (context) {
        final inbox = context.read<ChatInboxProvider?>();
        final provider = ChatThreadProvider(
          ChatService(context.read<TokenStore>()),
          conversation: conversation,
          itemId: itemId,
          targetUserId: targetUserId,
        );
        provider.load().then((_) => inbox?.load(quiet: true));
        return provider;
      },
      child: ChatSessionListener(child: _Thread(userId: viewerId)),
    );
  }
}

class _Thread extends StatefulWidget {
  const _Thread({required this.userId});

  final int userId;

  @override
  State<_Thread> createState() => _ThreadState();
}

class _ThreadState extends State<_Thread> {
  final _scroll = ScrollController();
  late final Timer _refresh;

  @override
  void initState() {
    super.initState();
    _refresh = Timer.periodic(const Duration(seconds: 8), (_) {
      if (ModalRoute.of(context)?.isCurrent != true ||
          WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
        return;
      }
      final provider = context.read<ChatThreadProvider>();
      if (provider.messages != null) _reload(provider);
    });
  }

  Future<void> _reload(ChatThreadProvider provider) async {
    await provider.load(quiet: true);
    if (mounted) context.read<ChatInboxProvider?>()?.load(quiet: true);
  }

  @override
  void dispose() {
    _refresh.cancel();
    _scroll.dispose();
    super.dispose();
  }

  Future<bool> _run(Future<void> Function() action, {String? success}) async {
    try {
      await action();
      if (mounted && success != null) _feedback(success);
      return true;
    } on ChatSessionExpired {
      return false;
    } on ApiException catch (error) {
      if (mounted) _feedback(error.message);
      return false;
    }
  }

  Future<void> _signIn() async {
    final provider = context.read<ChatThreadProvider>();
    if (!await signInForChat(context) || !mounted) return;
    final auth = context.read<AuthProvider>();
    if (auth.isLoggedIn && auth.user?['id'] == widget.userId) {
      await provider.load();
    }
  }

  void _feedback(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<bool> _send(String text) async {
    final provider = context.read<ChatThreadProvider>();
    final sent = await _run(() => provider.send(text));
    if (mounted) context.read<ChatInboxProvider?>()?.load(quiet: true);
    if (sent && mounted && _scroll.hasClients) {
      _scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    }
    return sent;
  }

  Future<void> _edit(ChatMessage message) async {
    final provider = context.read<ChatThreadProvider>();
    await showDialog<void>(
      context: context,
      builder: (_) => EditChatMessageDialog(
        initialText: message.text,
        save: (text) => provider.edit(message.id, text),
      ),
    );
  }

  Future<void> _delete(ChatMessage message) async {
    if (message.senderId != widget.userId || message.isDeleted) return;
    final deletion = await confirmChatDeletion(context);
    if (deletion == null || !mounted) return;
    final provider = context.read<ChatThreadProvider>();
    final onlyMe = deletion == ChatDeletion.forMe;
    await _run(
      () => onlyMe ? provider.hide(message.id) : provider.delete(message.id),
      success: onlyMe ? 'Pesan dihapus untuk saya.' : 'Pesan dihapus.',
    );
    if (mounted) context.read<ChatInboxProvider?>()?.load(quiet: true);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ChatThreadProvider>();
    final conversation = provider.conversation;
    final messages = provider.messages;
    final canModify = !provider.saving && !provider.sessionExpired;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          conversation == null
              ? 'Chat Pemilik'
              : '@${conversation.otherUsername}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (conversation?.otherUserId != null)
            IconButton(
              tooltip: 'Lihat profil pemilik',
              icon: const Icon(Icons.storefront_outlined),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      PublicProfileScreen(userId: conversation!.otherUserId!),
                ),
              ),
            ),
          IconButton(
            tooltip: 'Muat ulang pesan',
            onPressed: provider.loading || !canModify
                ? null
                : () => _reload(provider),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              children: [
                if (messages != null && provider.error != null)
                  Semantics(
                    liveRegion: true,
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Column(
                        children: [
                          Text(provider.error!, textAlign: TextAlign.center),
                          if (provider.sessionExpired)
                            OutlinedButton(
                              onPressed: provider.loading ? null : _signIn,
                              child: const Text('Masuk lagi'),
                            ),
                        ],
                      ),
                    ),
                  ),
                Expanded(
                  child: messages == null
                      ? _initialState(provider)
                      : messages.isEmpty
                      ? const ChatStatus(
                          icon: Icons.waving_hand_outlined,
                          title: 'Mulai percakapan',
                          detail: 'Tanyakan ketersediaan barang atau jadwal peminjaman.',
                        )
                      : ListView.builder(
                          controller: _scroll,
                          reverse: true,
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                          itemCount: messages.length,
                          itemBuilder: (context, index) {
                            final message =
                                messages[messages.length - 1 - index];
                            final mine = message.senderId == widget.userId;
                            return ChatMessageBubble(
                              key: ValueKey(message.id),
                              message: message,
                              mine: mine,
                              onEdit: mine && !message.isDeleted && canModify
                                  ? () => _edit(message)
                                  : null,
                              onDelete: mine && !message.isDeleted && canModify
                                  ? () => _delete(message)
                                  : null,
                            );
                          },
                        ),
                ),
                if (provider.contextItem case final item?)
                  ChatItemCard(
                    item: item,
                    onRemove: canModify ? provider.clearContext : null,
                  ),
                if (messages != null)
                  MessageComposer(
                    saving: provider.saving,
                    enabled: !provider.sessionExpired,
                    onSend: _send,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _initialState(ChatThreadProvider provider) {
    if (provider.loading) {
      return const Center(child: CircularProgressIndicator());
    }
    return ChatStatus(
      icon: provider.sessionExpired
          ? Icons.lock_outline
          : Icons.cloud_off_outlined,
      title: provider.error ?? 'Percakapan belum dapat dimuat.',
      action: OutlinedButton(
        onPressed: provider.sessionExpired ? _signIn : () => provider.load(),
        child: Text(provider.sessionExpired ? 'Masuk lagi' : 'Coba lagi'),
      ),
    );
  }
}

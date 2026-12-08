import 'dart:async';

import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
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
      create: (context) => ChatThreadProvider(
        ChatService.session(context.read<CookieRequest>()),
        conversation: conversation,
        itemId: itemId,
        targetUserId: targetUserId,
      )..load(),
      child: _Thread(userId: viewerId),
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
      if (provider.messages != null) provider.load(quiet: true);
    });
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
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus pesan?'),
        content: const Text('Pesan ini akan dihapus untuk semua peserta.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final provider = context.read<ChatThreadProvider>();
    await _run(() => provider.delete(message.id), success: 'Pesan dihapus.');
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
          IconButton(
            tooltip: 'Muat ulang pesan',
            onPressed: provider.loading || !canModify
                ? null
                : () => provider.load(),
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
                if (conversation != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Text(
                      conversation.itemName ?? 'Chat umum',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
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
                            return _MessageBubble(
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

enum _MessageAction { edit, delete }

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    super.key,
    required this.message,
    required this.mine,
    this.onEdit,
    this.onDelete,
  });

  final ChatMessage message;
  final bool mine;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final date = message.createdAt.toLocal();
    final localization = MaterialLocalizations.of(context);
    final clock = localization.formatTimeOfDay(TimeOfDay.fromDateTime(date));
    final label = DateUtils.isSameDay(date, DateTime.now())
        ? clock
        : '${localization.formatShortDate(date)} · $clock';
    return Padding(
      padding: EdgeInsets.only(
        left: mine ? 32 : 0,
        right: mine ? 0 : 32,
        bottom: 8,
      ),
      child: Align(
        alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 9, 12, 7),
          decoration: BoxDecoration(
            color: mine
                ? colors.primaryContainer
                : colors.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                message.isDeleted ? 'Pesan telah dihapus' : message.text,
                style: TextStyle(
                  color: mine ? colors.onPrimaryContainer : colors.onSurface,
                  fontStyle: message.isDeleted
                      ? FontStyle.italic
                      : FontStyle.normal,
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(label, style: theme.textTheme.labelSmall),
                  ),
                  if (onEdit != null)
                    PopupMenuButton<_MessageAction>(
                      tooltip: 'Opsi pesan',
                      icon: const Icon(Icons.more_horiz, size: 18),
                      constraints: const BoxConstraints(minWidth: 136),
                      onSelected: (value) => switch (value) {
                        _MessageAction.edit => onEdit?.call(),
                        _MessageAction.delete => onDelete?.call(),
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                          value: _MessageAction.edit,
                          child: Text('Edit pesan'),
                        ),
                        PopupMenuItem(
                          value: _MessageAction.delete,
                          child: Text('Hapus pesan'),
                        ),
                      ],
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

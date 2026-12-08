import 'package:flutter/material.dart';
import 'package:pinjem_aja_mobile/features/chat/models/chat_models.dart';
import 'package:pinjem_aja_mobile/features/chat/providers/chat_provider.dart';
import 'package:pinjem_aja_mobile/features/chat/screens/chat_sign_in.dart';
import 'package:pinjem_aja_mobile/features/chat/screens/chat_thread_screen.dart';
import 'package:pinjem_aja_mobile/features/chat/widgets/chat_status.dart';
import 'package:pinjem_aja_mobile/features/profile/providers/auth_provider.dart';
import 'package:provider/provider.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.title, required this.icon});

  final String title;
  final IconData icon;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final auth = context.read<AuthProvider>();
      if (auth.status == AuthStatus.unknown) auth.checkSession();
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final userId = auth.user?['id'];
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: switch (auth.status) {
        AuthStatus.unknown => const Center(child: CircularProgressIndicator()),
        AuthStatus.loggedOut => ChatStatus(
          icon: widget.icon,
          title: 'Masuk untuk membuka chat',
          detail: 'Diskusikan peminjaman dengan pemilik barang.',
          action: FilledButton(
            onPressed: () => signInForChat(context),
            child: const Text('Masuk'),
          ),
        ),
        AuthStatus.loggedIn when userId is int => _Inbox(userId: userId),
        _ => ChatStatus(
          icon: Icons.error_outline,
          title: 'Akun tidak dapat dimuat',
          action: OutlinedButton(
            onPressed: auth.checkSession,
            child: const Text('Coba lagi'),
          ),
        ),
      },
    );
  }
}

class _Inbox extends StatelessWidget {
  const _Inbox({required this.userId});

  final int userId;

  Future<void> _signIn(BuildContext context, ChatInboxProvider inbox) async {
    if (!await signInForChat(context) || !context.mounted) return;
    final auth = context.read<AuthProvider>();
    if (auth.isLoggedIn && auth.user?['id'] == userId) await inbox.load();
  }

  @override
  Widget build(BuildContext context) {
    final inbox = context.watch<ChatInboxProvider>();
    final conversations = inbox.visibleConversations;
    if (inbox.conversations == null && inbox.loading) {
      return const Center(child: CircularProgressIndicator());
    }
    return RefreshIndicator(
      onRefresh: inbox.load,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 12),
                child: Text(
                  'Percakapan',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('All'),
                      selected: !inbox.unreadOnly,
                      onSelected: (_) => inbox.filterUnread(false),
                    ),
                    ChoiceChip(
                      label: Text('Unread (${inbox.unreadPeopleCount})'),
                      selected: inbox.unreadOnly,
                      onSelected: (_) => inbox.filterUnread(true),
                    ),
                  ],
                ),
              ),
              if (inbox.error case final error?)
                ChatStatus(
                  icon: inbox.sessionExpired
                      ? Icons.lock_outline
                      : Icons.cloud_off_outlined,
                  title: error,
                  action: OutlinedButton(
                    onPressed: inbox.sessionExpired
                        ? () => _signIn(context, inbox)
                        : inbox.load,
                    child: Text(
                      inbox.sessionExpired ? 'Masuk lagi' : 'Coba lagi',
                    ),
                  ),
                ),
              if (inbox.conversations != null &&
                  conversations.isEmpty &&
                  inbox.error == null)
                ChatStatus(
                  icon: Icons.forum_outlined,
                  title: inbox.unreadOnly
                      ? 'Semua pesan sudah dibaca'
                      : 'Belum ada percakapan',
                  detail: inbox.unreadOnly
                      ? null
                      : 'Buka profil atau detail barang untuk mulai.',
                ),
              for (final conversation
                  in inbox.sessionExpired
                      ? const <ChatConversation>[]
                      : conversations)
                _ConversationTile(
                  conversation: conversation,
                  onTap: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ChatThreadScreen(
                          conversation: conversation,
                          userId: userId,
                        ),
                      ),
                    );
                    if (context.mounted) await inbox.load();
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ConversationTile extends StatelessWidget {
  const _ConversationTile({required this.conversation, required this.onTap});

  final ChatConversation conversation;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final activity = conversation.lastActivityAt.toLocal();
    final material = MaterialLocalizations.of(context);
    final time = DateUtils.isSameDay(activity, DateTime.now())
        ? material.formatTimeOfDay(TimeOfDay.fromDateTime(activity))
        : material.formatShortDate(activity);
    final unread = conversation.unreadCount;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: theme.colorScheme.primaryContainer,
          foregroundColor: theme.colorScheme.onPrimaryContainer,
          child: const Icon(Icons.person_outline),
        ),
        title: Text(
          '@${conversation.otherUsername}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              conversation.lastMessage ?? 'Belum ada pesan',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(time, style: theme.textTheme.labelSmall),
            if (unread > 0)
              Semantics(
                label: '$unread pesan belum dibaca',
                child: Badge(label: Text(unread > 99 ? '99+' : '$unread')),
              ),
          ],
        ),
      ),
    );
  }
}

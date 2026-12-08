import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pinjem_aja_mobile/core/services/token_store.dart';
import 'package:pinjem_aja_mobile/features/chat/providers/chat_provider.dart';
import 'package:pinjem_aja_mobile/features/profile/providers/auth_provider.dart';
import 'package:pinjem_aja_mobile/features/profile/screens/auth_screen.dart';

MaterialPageRoute<bool> _chatSignInRoute() => MaterialPageRoute<bool>(
  builder: (context) => Scaffold(
    appBar: AppBar(title: const Text('Masuk untuk chat')),
    body: AuthScreen(onAuthenticated: () => Navigator.of(context).pop(true)),
  ),
);

Future<bool> signInForChat(BuildContext context) async =>
    await Navigator.of(context).push<bool>(_chatSignInRoute()) ?? false;

bool _recoveringChatSession = false;

Future<void> recoverChatSession(BuildContext context, int userId) async {
  final auth = context.read<AuthProvider>();
  final tokens = context.read<TokenStore>();
  if (_recoveringChatSession || auth.user?['id'] != userId || tokens.hasToken) {
    return;
  }
  final navigator = Navigator.of(context);
  final messenger = ScaffoldMessenger.of(context);
  _recoveringChatSession = true;
  try {
    await auth.checkSession();
    if (!navigator.mounted || auth.isLoggedIn) return;
    if (messenger.mounted) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Sesi berakhir. Masuk kembali untuk membuka chat.'),
        ),
      );
    }
    await navigator.push<bool>(_chatSignInRoute());
  } finally {
    _recoveringChatSession = false;
  }
}

class ChatSessionListener extends StatelessWidget {
  const ChatSessionListener({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final inbox = context.watch<ChatInboxProvider>();
    final thread = context.watch<ChatThreadProvider?>();
    final auth = context.watch<AuthProvider>();
    final id = auth.user?['id'];
    if ((thread?.sessionExpired ?? inbox.sessionExpired) && id is int) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) recoverChatSession(context, id);
      });
    }
    return child;
  }
}

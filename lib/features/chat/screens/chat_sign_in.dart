import 'package:flutter/material.dart';
import 'package:pinjem_aja_mobile/features/profile/screens/auth_screen.dart';

Future<bool> signInForChat(BuildContext context) async {
  final signedIn = await Navigator.of(context).push<bool>(
    MaterialPageRoute(
      builder: (context) => Scaffold(
        appBar: AppBar(title: const Text('Masuk untuk chat')),
        body: AuthScreen(
          onAuthenticated: () => Navigator.of(context).pop(true),
        ),
      ),
    ),
  );
  return signedIn ?? false;
}

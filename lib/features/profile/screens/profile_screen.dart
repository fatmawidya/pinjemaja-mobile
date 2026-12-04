import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pinjem_aja_mobile/features/profile/providers/auth_provider.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.title, required this.icon});

  final String title;
  final IconData icon;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AuthProvider>().checkSession();
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    Widget body;
    if (auth.status == AuthStatus.unknown) {
      body = const CircularProgressIndicator();
    } else if (auth.isLoggedIn) {
      body = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Login sebagai ${auth.user?['username']}'),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () => auth.logout(),
            child: const Text('Keluar'),
          ),
        ],
      );
    } else {
      body = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Belum login'),
          if (auth.error != null) Text(auth.error!),
          const SizedBox(height: 12),
          // TEMP uji koneksi, JANGAN di-commit
          ElevatedButton(
            onPressed: () => auth.login('tes1', 'RahasiaKuat123'),
            child: const Text('Tes login'),
          ),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Profil Saya')),
      body: Center(child: body),
    );
  }
}
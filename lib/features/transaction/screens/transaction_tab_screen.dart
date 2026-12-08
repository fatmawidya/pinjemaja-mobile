import 'package:flutter/material.dart';

import 'transaction_list_screen.dart';

class TransactionTabScreen extends StatelessWidget {
  const TransactionTabScreen({super.key, required this.onLoginTap});

  final VoidCallback onLoginTap;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Transaksi'),
          bottom: const TabBar(
            indicatorSize: TabBarIndicatorSize.label,
            dividerColor: Colors.transparent,
            indicator: UnderlineTabIndicator(
              borderSide: BorderSide(color: Color(0xFF6D9773), width: 3),
              insets: EdgeInsets.symmetric(horizontal: 12),
            ),
            labelColor: Colors.white,
            unselectedLabelColor: Color(0xFFD5E3DA),
            tabs: [
              Tab(text: 'Riwayat Peminjaman'),
              Tab(text: 'Permintaan Masuk'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            TransactionListScreen(
              isPeminjamView: true,
              onLoginTap: onLoginTap,
            ),
            TransactionListScreen(
              isPeminjamView: false,
              onLoginTap: onLoginTap,
            ),
          ],
        ),
      ),
    );
  }
}

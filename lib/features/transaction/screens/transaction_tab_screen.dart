import 'package:flutter/material.dart';
import 'transaction_list_screen.dart';

class TransactionTabScreen extends StatelessWidget {
  const TransactionTabScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Transaksi'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Riwayat Peminjaman'),
              Tab(text: 'Permintaan Masuk'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            TransactionListScreen(isPeminjamView: true),
            TransactionListScreen(isPeminjamView: false),
          ],
        ),
      ),
    );
  }
}
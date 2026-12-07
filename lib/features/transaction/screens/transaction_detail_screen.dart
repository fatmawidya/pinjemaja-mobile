import 'package:flutter/material.dart';

class TransactionDetailScreen extends StatelessWidget {
  const TransactionDetailScreen({
    super.key,
    required this.transaksiId,
    required this.isPeminjamView,
  });

  final String transaksiId;
  final bool isPeminjamView;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Transaksi')),
      body: Center(
        child: Text('Detail: $transaksiId\n(Peminjam: $isPeminjamView)'),
      ),
    );
  }
}
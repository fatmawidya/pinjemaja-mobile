import 'package:flutter/material.dart';

class UploadProofScreen extends StatelessWidget {
  const UploadProofScreen({super.key, required this.transaksiId});
  final String transaksiId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Upload Bukti')),
      body: Center(child: Text('Upload untuk transaksi $transaksiId')),
    );
  }
}
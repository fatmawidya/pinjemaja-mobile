import 'package:flutter/material.dart';

class RatingDialog extends StatelessWidget {
  const RatingDialog({
    super.key,
    required this.transaksiId,
    required this.namaPemilik,
  });
  final String transaksiId;
  final String namaPemilik;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Beri Rating'),
      content: Text('Rating untuk $namaPemilik'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Batal'),
        ),
      ],
    );
  }
}
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:pinjem_aja_mobile/core/services/api_exception.dart';
import 'package:pinjem_aja_mobile/features/transaction/services/api_client.dart';

class RatingDialog extends StatefulWidget {
  const RatingDialog({
    super.key,
    required this.transaksiId,
    required this.namaPemilik,
  });

  final String transaksiId;
  final String namaPemilik;

  @override
  State<RatingDialog> createState() => _RatingDialogState();
}

class _RatingDialogState extends State<RatingDialog> {
  int _rating = 0;
  bool _isSubmitting = false;

  Future<void> _submit({bool skip = false}) async {
    if (!skip && (_rating < 1 || _rating > 5)) return;

    setState(() => _isSubmitting = true);
    try {
      final api = context.read<ApiClient>();
      await api.kirimRating(
        widget.transaksiId,
        rating: skip ? null : _rating,
        skip: skip,
      );

      if (!mounted) return;
      Navigator.pop(context, true);   // ← true = berhasil → detail refresh
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Beri Rating Pemilik'),
      contentPadding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Bagaimana pengalamanmu meminjam dari @${widget.namaPemilik}?',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[700]),
            ),
            const SizedBox(height: 16),

            // Bintang
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(5, (i) {
                final index = i + 1;
                final selected = index <= _rating;
                return IconButton(
                  onPressed: _isSubmitting
                      ? null
                      : () => setState(() => _rating = index),
                  icon: Icon(
                    selected ? Icons.star : Icons.star_border,
                    color: selected ? Colors.amber : Colors.grey[400],
                    size: 36,
                  ),
                );
              }),
            ),

            if (_rating > 0)
              Text(
                '${_rating} dari 5 bintang',
                style: TextStyle(
                  color: Colors.amber[800],
                  fontWeight: FontWeight.w600,
                ),
              ),
            const SizedBox(height: 12),

            Text(
              'Ulasan opsional untuk membantu pengguna lain memilih.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[500], fontSize: 12),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting ? null : () => _submit(skip: true),
          child: const Text('Nanti Saja'),
        ),
        FilledButton(
          onPressed: (_isSubmitting || _rating == 0) ? null : () => _submit(),
          child: _isSubmitting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Kirim Rating'),
        ),
      ],
    );
  }
}
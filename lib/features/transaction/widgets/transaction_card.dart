import 'package:flutter/material.dart';

import '../models/transaction.dart';
import 'status_badge.dart';

import 'package:pinjem_aja_mobile/main.dart';

class TransactionCard extends StatelessWidget {
  const TransactionCard({
    super.key,
    required this.transaction,
    required this.isPeminjamView,
    required this.onTap,
    this.onAction,
  });

  final Transaction transaction;
  final bool isPeminjamView;
  final VoidCallback onTap;
  final void Function(String action)? onAction;

  @override
  Widget build(BuildContext context) {
    final otherUsername = isPeminjamView
        ? transaction.pemilikUsername
        : transaction.peminjamUsername;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: transaction.barangImageUrl.isEmpty
                      ? _placeholder()
                      : Image.network(
                          transaction.barangImageUrl,
                          width: 68,
                          height: 68,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => _placeholder(),
                        ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: InkWell(
                    onTap: onTap,
                    borderRadius: BorderRadius.circular(6),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            transaction.barangNama,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '@$otherUsername \u00B7 ${_formatDate(transaction.tanggalMulai)} \u2013 ${_formatDate(transaction.tanggalSelesai)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 10,
                            ),
                          ),
                          const SizedBox(height: 7),
                          Row(
                            children: [
                              Text(
                                'Rp ${_formatHarga(transaction.totalHarga)}',
                                style: const TextStyle(
                                  color: AppColors.danger,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const Spacer(),
                              StatusBadge(
                                status: transaction.status,
                                label: transaction.statusDisplay,
                                compact: true,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (onAction != null) ...[
              const SizedBox(height: 9),
              _buildActions(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildActions() {
    final actions = <Widget>[];
    final status = transaction.status;

    if (isPeminjamView) {
      if (status == 'menunggu_verifikasi') {
        actions.add(_button('Batalkan', 'batal', filled: true, danger: true));
        actions.add(_button('Lihat Detail', 'detail'));
      } else if (status == 'menunggu_pembayaran') {
        actions.add(
          _button('Upload Bukti', 'upload', filled: true, accent: true),
        );
        actions.add(_button('Batalkan', 'batal', filled: true, danger: true));
        actions.add(_button('Lihat Detail', 'detail'));
      } else if (status == 'ditolak') {
        actions.add(
          _button('Upload Ulang', 'upload', filled: true, accent: true),
        );
        actions.add(_button('Lihat Detail', 'detail'));
      } else {
        actions.add(_button('Lihat Detail', 'detail'));
      }
    } else if (status == 'menunggu_verifikasi') {
      actions.add(
        _button('Tolak', 'tolak_permintaan', filled: true, danger: true),
      );
      actions.add(_button('Terima', 'terima', filled: true, accent: true));
      actions.add(_button('Lihat Detail', 'detail'));
    } else if (status == 'menunggu_konfirmasi') {
      actions.add(
        _button('Tolak Bukti', 'tolak_bukti', filled: true, danger: true),
      );
      actions.add(
        _button('Terima Bukti', 'terima', filled: true, accent: true),
      );
      actions.add(_button('Lihat Detail', 'detail'));
    } else {
      actions.add(_button('Lihat Detail', 'detail'));
    }

    return Wrap(spacing: 6, runSpacing: 5, children: actions);
  }

  Widget _button(
    String label,
    String action, {
    bool filled = false,
    bool danger = false,
    bool accent = false,
  }) {
    final color = danger
        ? AppColors.danger
        : accent
        ? AppColors.accent
        : AppColors.primary;
    return SizedBox(
      height: 31,
      child: OutlinedButton(
        onPressed: () => onAction?.call(action),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          foregroundColor: filled ? Colors.white : AppColors.primary,
          backgroundColor: filled ? color : Colors.white,
          side: BorderSide(color: color, width: 0.8),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          visualDensity: VisualDensity.compact,
        ),
        child: Text(
          label,
          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

  Widget _placeholder() => Container(
    width: 68,
    height: 68,
    color: AppColors.background,
    child: const Icon(Icons.image_outlined, size: 20, color: AppColors.muted),
  );

  String _formatDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  String _formatHarga(String raw) {
    final value = int.tryParse(raw.split('.').first) ?? 0;
    return value.toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (match) => '${match[1]}.',
    );
  }
}

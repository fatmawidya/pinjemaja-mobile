import 'package:flutter/material.dart';

import '../models/transaction.dart';
import 'status_badge.dart';
import 'package:pinjem_aja_mobile/main.dart';   // ← AppColors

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
  final void Function(String aksi)? onAction;

  @override
  Widget build(BuildContext context) {
    final lawan = isPeminjamView
        ? transaction.pemilikUsername
        : transaction.peminjamUsername;
    final lawanLabel = isPeminjamView ? 'Pemilik' : 'Peminjam';

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      clipBehavior: Clip.antiAlias,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),   // ← border tipis
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Gambar
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: transaction.barangImageUrl.isNotEmpty
                    ? Image.network(
                        transaction.barangImageUrl,
                        width: 72,
                        height: 72,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _placeholder(),
                      )
                    : _placeholder(),
              ),
              const SizedBox(width: 12),

              // Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Nama
                    Text(
                      transaction.barangNama,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: AppColors.text,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),

                    // Lawan
                    Text(
                      '$lawanLabel: @$lawan',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.muted,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),

                    // Tanggal
                    Text(
                      '${_formatDate(transaction.tanggalMulai)} – ${_formatDate(transaction.tanggalSelesai)}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.muted,
                      ),
                    ),
                    const SizedBox(height: 6),

                    // Harga & Status
                    Row(
                      children: [
                        Text(
                          'Rp ${_formatHarga(transaction.totalHarga)}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                            color: AppColors.text,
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

                    // Tombol aksi
                    if (onAction != null) ...[
                      const SizedBox(height: 8),
                      _buildActions(context),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _placeholder() => Container(
        width: 72,
        height: 72,
        color: Colors.grey[200],
        child: const Icon(Icons.image, color: Colors.grey),
      );

  // ─── TOMBOL AKSI ───
  Widget _buildActions(BuildContext context) {
    final actions = <Widget>[];

    if (isPeminjamView) {
      if (transaction.status == 'menunggu_verifikasi') {
        actions.add(_btn('Batalkan', AppColors.danger, () => onAction?.call('batal')));
      } else if (transaction.status == 'menunggu_pembayaran') {
        actions.add(_btn('Unggah Bukti', AppColors.primary, () => onAction?.call('upload')));
      } else if (transaction.status == 'ditolak') {
        actions.add(_btn('Kirim Ulang', AppColors.primary, () => onAction?.call('kirim_ulang')));
      }
    } else {
      if (transaction.status == 'menunggu_verifikasi') {
        actions.add(_btn('Tolak', AppColors.danger, () => onAction?.call('tolak')));
        actions.add(_btn('Terima', AppColors.primary, () => onAction?.call('terima')));
      } else if (transaction.status == 'menunggu_pengambilan') {
        actions.add(_btn('Konfirmasi Pengambilan', AppColors.primary, () => onAction?.call('konfirmasi_pengambilan')));
      }
    }

    if (actions.isEmpty) return const SizedBox.shrink();

    return Row(
      children: actions
          .map((b) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: b,
              ))
          .toList(),
    );
  }

  // ─── TOMBOL FILLED ───
  Widget _btn(String label, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: color,                          // ← solid
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: Colors.white,                 // ← teks putih
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    const bulan = ['Jan','Feb','Mar','Apr','Mei','Jun','Jul','Agu','Sep','Okt','Nov','Des'];
    return '${date.day} ${bulan[date.month - 1]} ${date.year}';
  }

  String _formatHarga(String raw) {
    final num = int.tryParse(raw.split('.').first) ?? 0;
    return num.toString().replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]}.',
        );
  }
}
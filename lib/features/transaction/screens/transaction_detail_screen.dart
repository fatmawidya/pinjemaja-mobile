import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:pinjem_aja_mobile/core/services/api_exception.dart';
import 'package:pinjem_aja_mobile/features/transaction/models/action.dart';
import 'package:pinjem_aja_mobile/features/transaction/models/transaction.dart';
import 'package:pinjem_aja_mobile/features/transaction/services/api_client.dart';
import 'package:pinjem_aja_mobile/features/transaction/widgets/status_badge.dart';
import 'package:pinjem_aja_mobile/features/transaction/screens/upload_proof_screen.dart';
import 'package:pinjem_aja_mobile/features/transaction/widgets/rating_dialog.dart';
import 'package:pinjem_aja_mobile/main.dart'; // AppColors

class TransactionDetailScreen extends StatefulWidget {
  const TransactionDetailScreen({
    super.key,
    required this.transaksiId,
    required this.isPeminjamView,
    this.infoMessage,
  });

  final String transaksiId;
  final bool isPeminjamView;
  final String? infoMessage;

  @override
  State<TransactionDetailScreen> createState() =>
      _TransactionDetailScreenState();
}

class _TransactionDetailScreenState extends State<TransactionDetailScreen> {
  late Future<Transaction> _future;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _future = context.read<ApiClient>().getDetail(widget.transaksiId);
  }

  Future<void> _refresh() async {
    setState(_load);
    await _future;
  }

  // =========================================================
  // AKSI
  // =========================================================

  Future<void> _handleAksi(String aksi, {String? alasan}) async {
    setState(() => _isProcessing = true);
    try {
      final api = context.read<ApiClient>();
      await api.kirimAksi(
        widget.transaksiId,
        TransactionAction(
          TransactionActionType.values.firstWhere((e) => e.value == aksi),
        ),
        alasan: alasan,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Transaksi berhasil diperbarui.')),
      );
      await _refresh();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _showTolakDialog({required bool isBukti}) async {
    final controller = TextEditingController();
    String? reason;
    try {
      reason = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(isBukti ? 'Tolak Bukti Pembayaran' : 'Tolak Permintaan'),
          content: TextField(
            controller: controller,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText: 'Alasan penolakan wajib diisi',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
              onPressed: () {
                final value = controller.text.trim();
                if (value.isNotEmpty) Navigator.pop(dialogContext, value);
              },
              child: const Text('Tolak'),
            ),
          ],
        ),
      );
    } finally {
      controller.dispose();
    }
    if (reason != null && reason.isNotEmpty) {
      await _handleAksi('tolak', alasan: reason);
    }
  }

  Future<void> _openUploadBukti() async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => UploadProofScreen(transaksiId: widget.transaksiId),
      ),
    );
    if (changed == true) await _refresh();
  }

  Future<void> _openRating(Transaction t) async {
    final done = await showDialog<bool>(
      context: context,
      builder: (_) => RatingDialog(
        transaksiId: t.id,
        namaPemilik: t.pemilikDetail?.namaLengkap ?? t.pemilikUsername,
      ),
    );
    if (done == true) await _refresh();
  }

  // =========================================================
  // BUILD
  // =========================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Transaksi')),
      body: FutureBuilder<Transaction>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _buildError(snapshot.error);
          }
          final t = snapshot.data!;
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (widget.infoMessage != null) ...[
                  _buildInfoMessage(widget.infoMessage!),
                  const SizedBox(height: 12),
                ],
                _buildHeader(t),
                const SizedBox(height: 16),
                _buildInfoTransaksi(t),
                if (t.pesanPeminjam != null && t.pesanPeminjam!.isNotEmpty)
                  _buildPesan(t),
                if (t.catatanPenolakan != null &&
                    t.catatanPenolakan!.isNotEmpty)
                  _buildCatatanPenolakan(t),
                if (t.buktiPembayaranUrl != null) _buildBuktiPembayaran(t),
                const SizedBox(height: 16),
                _buildAksiButtons(t),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildInfoMessage(String message) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.secondary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.secondary),
      ),
      child: Row(
        children: [
          const Icon(Icons.check_circle_outline, color: AppColors.secondary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: AppColors.text,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(Transaction t) {
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: t.barangImageUrl.isNotEmpty
              ? Image.network(
                  t.barangImageUrl,
                  width: 80,
                  height: 80,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => _placeholder(),
                )
              : _placeholder(),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                t.barangNama,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 4),
              StatusBadge(status: t.status, label: t.statusDisplay),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInfoTransaksi(Transaction t) {
    final lawan = widget.isPeminjamView
        ? t.pemilikDetail?.namaLengkap ?? t.pemilikUsername
        : t.peminjamDetail?.namaLengkap ?? t.peminjamUsername;
    final lawanLabel = widget.isPeminjamView ? 'Pemilik' : 'Peminjam';

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _row(lawanLabel, lawan),
            _row(
              'Tanggal',
              '${_fmt(t.tanggalMulai)} – ${_fmt(t.tanggalSelesai)}',
            ),
            _row('Durasi', '${t.durasiHari} hari'),
            _row('Metode', t.metodePengambilanDisplay),
            _row('Total Harga', 'Rp ${_fmtHarga(t.totalHarga)}', bold: true),
          ],
        ),
      ),
    );
  }

  Widget _buildPesan(Transaction t) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Card(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.border),
        ),
        elevation: 0,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Pesan Peminjam',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                t.pesanPeminjam!,
                style: const TextStyle(color: AppColors.text),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCatatanPenolakan(Transaction t) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Card(
        color: AppColors.danger.withValues(alpha: 0.1),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: AppColors.danger.withValues(alpha: 0.3)),
        ),
        elevation: 0,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Alasan Penolakan',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppColors.danger,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                t.catatanPenolakan!,
                style: const TextStyle(color: AppColors.text),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBuktiPembayaran(Transaction t) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Card(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.border),
        ),
        elevation: 0,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Bukti Pembayaran',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  context.read<ApiClient>().resolveMediaUrl(
                    t.buktiPembayaranUrl!,
                  ),
                  headers: context.read<ApiClient>().imageHeaders,
                  height: 200,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) =>
                      const Text('Gagal memuat gambar bukti pembayaran.'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAksiButtons(Transaction t) {
    final buttons = <Widget>[];

    if (widget.isPeminjamView) {
      if (t.status == 'menunggu_verifikasi') {
        buttons.add(
          _btn('Batalkan', AppColors.danger, () => _handleAksi('batal')),
        );
      } else if (t.status == 'menunggu_pembayaran') {
        buttons.add(_btn('Unggah Bukti', AppColors.primary, _openUploadBukti));
      } else if (t.status == 'ditolak') {
        buttons.add(
          _btn('Kirim Ulang Bukti', AppColors.primary, _openUploadBukti),
        );
      } else if (t.status == 'selesai' && t.bisaDiberiRating) {
        buttons.add(
          _btn(
            'Beri Rating',
            AppColors.accent,
            () => _openRating(t),
            textColor: AppColors.text,
          ),
        );
      }
    } else {
      if (t.status == 'menunggu_verifikasi') {
        buttons.add(
          _btn(
            'Tolak',
            AppColors.danger,
            () => _showTolakDialog(isBukti: false),
          ),
        );
        buttons.add(
          _btn('Terima', AppColors.primary, () => _handleAksi('terima')),
        );
      } else if (t.status == 'menunggu_pengambilan') {
        buttons.add(
          _btn(
            'Konfirmasi Pengambilan',
            AppColors.primary,
            () => _handleAksi('konfirmasi_pengambilan'),
          ),
        );
      } else if (t.status == 'menunggu_konfirmasi') {
        buttons.add(
          _btn(
            'Tolak Bukti',
            AppColors.danger,
            () => _showTolakDialog(isBukti: true),
          ),
        );
        buttons.add(
          _btn('Terima Bukti', AppColors.primary, () => _handleAksi('terima')),
        );
      }
    }

    if (buttons.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      children: buttons
          .map(
            (b) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: SizedBox(width: double.infinity, child: b),
            ),
          )
          .toList(),
    );
  }

  // =========================================================
  // HELPERS
  // =========================================================

  Widget _btn(
    String label,
    Color color,
    VoidCallback onTap, {
    Color textColor = Colors.white,
  }) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: textColor,
        padding: const EdgeInsets.symmetric(vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      onPressed: _isProcessing ? null : onTap,
      child: _isProcessing
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : Text(label),
    );
  }

  Widget _row(String label, String value, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(label, style: const TextStyle(color: AppColors.muted)),
          ),
          const Text(': ', style: TextStyle(color: AppColors.muted)),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontWeight: bold ? FontWeight.bold : FontWeight.w500,
                color: AppColors.text,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _placeholder() => Container(
    width: 80,
    height: 80,
    color: AppColors.border,
    child: const Icon(Icons.image, color: AppColors.muted),
  );

  Widget _buildError(Object? error) {
    final msg = error is ApiException ? error.message : 'Gagal memuat detail.';
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, color: AppColors.danger, size: 48),
          const SizedBox(height: 12),
          Text(msg, style: const TextStyle(color: AppColors.text)),
          const SizedBox(height: 12),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            onPressed: _refresh,
            child: const Text('Coba Lagi'),
          ),
        ],
      ),
    );
  }

  String _fmt(DateTime d) {
    const b = [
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
    return '${d.day} ${b[d.month - 1]} ${d.year}';
  }

  String _fmtHarga(String raw) {
    final n = int.tryParse(raw.split('.').first) ?? 0;
    return n.toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]}.',
    );
  }
}

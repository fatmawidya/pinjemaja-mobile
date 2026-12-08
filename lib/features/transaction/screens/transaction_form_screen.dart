import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:pinjem_aja_mobile/core/services/api_exception.dart';
import 'package:pinjem_aja_mobile/features/transaction/models/transaction.dart';
import 'package:pinjem_aja_mobile/features/transaction/models/transaction_request.dart';
import 'package:pinjem_aja_mobile/features/transaction/services/api_client.dart';
import 'package:pinjem_aja_mobile/main.dart'; // AppColors

class TransactionFormScreen extends StatefulWidget {
  const TransactionFormScreen({
    super.key,
    required this.itemId,
    required this.itemNama,
    required this.itemHarga,
    this.itemImageUrl,
    this.initialData,
  });

  final String itemId;
  final String itemNama;
  final String itemHarga;
  final String? itemImageUrl;
  final Transaction? initialData; // ← untuk edit (opsional)

  @override
  State<TransactionFormScreen> createState() => _TransactionFormScreenState();
}

class _TransactionFormScreenState extends State<TransactionFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late DateTime _tanggalMulai;
  late DateTime _tanggalSelesai;
  String _metode = 'ambil_sendiri';
  final _pesanController = TextEditingController();
  bool _isSubmitting = false;

  static const _metodeOptions = [
    ('ambil_sendiri', 'Ambil Sendiri'),
    ('dikirim', 'Dikirim'),
    ('cod', 'COD / Ketemuan'),
  ];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _tanggalMulai = widget.initialData?.tanggalMulai ?? now;
    _tanggalSelesai = widget.initialData?.tanggalSelesai ?? now.add(const Duration(days: 1));
    _metode = widget.initialData?.metodePengambilan ?? 'ambil_sendiri';
    _pesanController.text = widget.initialData?.pesanPeminjam ?? '';
  }

  @override
  void dispose() {
    _pesanController.dispose();
    super.dispose();
  }

  // =========================================================
  // SUBMIT
  // =========================================================

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);
    try {
      final api = context.read<ApiClient>();
      final isEdit = widget.initialData != null;

      if (isEdit) {
        await api.updateTransaction(
          widget.initialData!.id,
          TransactionUpdateRequest(
            tanggalMulai: _fmtDate(_tanggalMulai),
            tanggalSelesai: _fmtDate(_tanggalSelesai),
            metodePengambilan: _metode,
            pesanPeminjam: _pesanController.text.trim(),
          ),
        );
      } else {
        await api.createTransaction(
          widget.itemId,
          TransactionCreateRequest(
            tanggalMulai: _fmtDate(_tanggalMulai),
            tanggalSelesai: _fmtDate(_tanggalSelesai),
            metodePengambilan: _metode,
            pesanPeminjam: _pesanController.text.trim(),
          ),
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(isEdit ? 'Transaksi diperbarui.' : 'Permintaan diajukan.')),
      );
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  // =========================================================
  // DATE PICKER
  // =========================================================

  Future<void> _pickDate({required bool isMulai}) async {
    final today = DateUtils.dateOnly(DateTime.now());
    final firstDate = DateUtils.dateOnly(isMulai ? today : _tanggalMulai);
    final maxDate = DateUtils.dateOnly(
      DateTime.now().add(const Duration(days: 365)),
    );
    final lastDate = maxDate.isBefore(firstDate) ? firstDate : maxDate;
    final selectedDate = DateUtils.dateOnly(
      isMulai ? _tanggalMulai : _tanggalSelesai,
    );
    final initialDate = selectedDate.isBefore(firstDate)
        ? firstDate
        : selectedDate.isAfter(lastDate)
            ? lastDate
            : selectedDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
    );
    if (picked == null) return;

    setState(() {
      if (isMulai) {
        _tanggalMulai = picked;
        if (_tanggalSelesai.isBefore(picked)) {
          _tanggalSelesai = picked;
        }
      } else {
        _tanggalSelesai = picked;
      }
    });
  }

  // =========================================================
  // BUILD
  // =========================================================

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.initialData != null;
    final total = _hitungTotal();

    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? 'Edit Transaksi' : 'Form Pengajuan')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Header Barang (Kartu Hijau)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: widget.itemImageUrl != null && widget.itemImageUrl!.isNotEmpty
                        ? Image.network(
                            widget.itemImageUrl!,
                            width: 60,
                            height: 60,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => _placeholderImage(),
                          )
                        : _placeholderImage(),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.itemNama,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Rp ${_formatHarga(int.tryParse(widget.itemHarga.split('.').first) ?? 0)}/hari',
                          style: const TextStyle(color: Colors.white70, fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Tanggal
            _fieldLabel('Tanggal Pinjam'),
            _datePickerField(
              value: _tanggalMulai,
              onTap: () => _pickDate(isMulai: true),
            ),
            const SizedBox(height: 16),

            _fieldLabel('Tanggal Kembali'),
            _datePickerField(
              value: _tanggalSelesai,
              onTap: () => _pickDate(isMulai: false),
            ),
            const SizedBox(height: 16),

            // Metode
            _fieldLabel('Metode Pengambilan'),
            DropdownButtonFormField<String>(
              initialValue: _metode,
              items: _metodeOptions
                  .map((e) => DropdownMenuItem(value: e.$1, child: Text(e.$2)))
                  .toList(),
              onChanged: (v) => setState(() => _metode = v!),
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              ),
            ),
            const SizedBox(height: 16),

            // Pesan
            _fieldLabel('Pesan untuk Pemilik'),
            TextFormField(
              controller: _pesanController,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Tambahkan jika ada (opsional)',
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              ),
            ),
            const SizedBox(height: 24),

            // Total Harga
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.border.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Total Harga',
                    style: TextStyle(fontSize: 14, color: AppColors.muted),
                  ),
                  Text(
                    'Rp ${_formatHarga(total)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                      color: AppColors.text,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // Tombol Aksi
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _isSubmitting ? null : () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      side: const BorderSide(color: AppColors.border),
                      foregroundColor: AppColors.text,
                    ),
                    child: const Text('Batalkan'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isSubmitting ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.accent, // Kuning
                      foregroundColor: AppColors.text,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: _isSubmitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.text),
                          )
                        : Text(isEdit ? 'Simpan' : 'Kirim Pengajuan'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // HELPERS
  // =========================================================

  Widget _placeholderImage() => Container(
        width: 60,
        height: 60,
        color: Colors.white24,
        child: const Icon(Icons.image, color: Colors.white),
      );

  Widget _fieldLabel(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text, style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.text)),
      );

  Widget _datePickerField({required DateTime value, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      child: InputDecorator(
        decoration: const InputDecoration(
          border: OutlineInputBorder(),
          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        ),
        child: Row(
          children: [
            const Icon(Icons.calendar_today_outlined, size: 18, color: AppColors.muted),
            const SizedBox(width: 8),
            Text(_fmtDisplay(value), style: const TextStyle(color: AppColors.text)),
          ],
        ),
      ),
    );
  }

  int _hitungTotal() {
    final mulai = DateUtils.dateOnly(_tanggalMulai);
    final selesai = DateUtils.dateOnly(_tanggalSelesai);
    final hari = selesai.difference(mulai).inDays + 1;
    if (hari <= 0) return 0;
    final harga = int.tryParse(widget.itemHarga.split('.').first) ?? 0;
    return harga * hari;
  }

  String _fmtDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String _fmtDisplay(DateTime d) {
    const b = ['Jan','Feb','Mar','Apr','Mei','Jun','Jul','Agu','Sep','Okt','Nov','Des'];
    return '${d.day} ${b[d.month - 1]} ${d.year}';
  }

  String _formatHarga(int n) => n.toString().replaceAllMapped(
        RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
        (m) => '${m[1]}.',
      );
}

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import 'package:pinjem_aja_mobile/core/services/api_exception.dart';
import 'package:pinjem_aja_mobile/features/transaction/services/api_client.dart';

class UploadProofScreen extends StatefulWidget {
  const UploadProofScreen({super.key, required this.transaksiId});
  final String transaksiId;

  @override
  State<UploadProofScreen> createState() => _UploadProofScreenState();
}

class _UploadProofScreenState extends State<UploadProofScreen> {
  final _picker = ImagePicker();
  XFile? _pickedFile;
  Uint8List? _pickedBytes;
  bool _isUploading = false;

  static const _maxSize = 5 * 1024 * 1024; // 5MB

  // =========================================================
  // PILIH GAMBAR
  // =========================================================

  Future<void> _pickImage() async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1920,
      imageQuality: 85,
    );
    if (file == null) return;

    final extension = file.name.split('.').last.toLowerCase();
    if (!const {'jpg', 'jpeg', 'png'}.contains(extension)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Format bukti pembayaran harus JPG, JPEG, atau PNG.')),
      );
      return;
    }

    // Cek ukuran SEBELUM readAsBytes (hindari OOM)
    final size = await file.length();
    if (size > _maxSize) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ukuran foto maksimal 5MB.')),
      );
      return;
    }

    final bytes = await file.readAsBytes();
    if (!mounted) return;
    setState(() {
      _pickedFile = file;
      _pickedBytes = bytes;
    });
  }

  // =========================================================
  // UPLOAD
  // =========================================================

  Future<void> _upload() async {
    if (_pickedFile == null) return;

    final api = context.read<ApiClient>();
    setState(() => _isUploading = true);
    try {
      final bytes = _pickedBytes ?? await _pickedFile!.readAsBytes();
      final extension = _pickedFile!.name.split('.').last.toLowerCase();
      final mime = extension == 'png' ? 'image/png' : 'image/jpeg';

      await api.uploadBukti(
        widget.transaksiId,
        bytes,
        _pickedFile!.name,
        mimeType: mime,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bukti pembayaran berhasil diunggah.')),
      );
      Navigator.pop(context, true);   // ← return true → detail refresh
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal mengunggah. Coba lagi.')),
      );
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  // =========================================================
  // BUILD
  // =========================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Unggah Bukti Pembayaran')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: _pickedFile == null
                    ? _buildEmptyPick()
                    : _buildPreview(),
              ),
            ),
            const SizedBox(height: 16),
            _buildActions(),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyPick() {
    return GestureDetector(
      onTap: _pickImage,
      child: Container(
        width: double.infinity,
        height: 200,
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey[300]!, width: 2),
          borderRadius: BorderRadius.circular(12),
          color: Colors.grey[50],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.cloud_upload_outlined, size: 48, color: Colors.grey[500]),
            const SizedBox(height: 8),
            Text(
              'Pilih foto bukti transfer',
              style: TextStyle(color: Colors.grey[700], fontSize: 14),
            ),
            const SizedBox(height: 4),
            Text(
              'JPG/JPEG/PNG · Maksimal 5MB',
              style: TextStyle(color: Colors.grey[500], fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPreview() {
    return GestureDetector(
      onTap: _isUploading ? null : _pickImage,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.memory(
              _pickedBytes!,
              height: 300,
              fit: BoxFit.contain,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _pickedFile!.name,
            style: TextStyle(color: Colors.grey[700], fontSize: 12),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: _isUploading ? null : _pickImage,
            icon: const Icon(Icons.refresh),
            label: const Text('Ganti foto'),
          ),
        ],
      ),
    );
  }

  Widget _buildActions() {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: _isUploading ? null : () => Navigator.pop(context, false),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            child: const Text('Batal'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ElevatedButton(
            onPressed: (_isUploading || _pickedFile == null) ? null : _upload,
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            child: _isUploading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Unggah'),
          ),
        ),
      ],
    );
  }
}

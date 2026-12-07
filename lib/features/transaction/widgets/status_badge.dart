import 'package:flutter/material.dart';

class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.status,
    required this.label,
    this.compact = false,
  });

  final String status;
  final String label;
  final bool compact;

  Color get _color {
    switch (status) {
      case 'menunggu_verifikasi':
      case 'menunggu_pembayaran':
      case 'menunggu_pengambilan':
      case 'menunggu_konfirmasi':
        return const Color(0xFFF59E0B); // orange
      case 'disetujui':
        return const Color(0xFF3B82F6); // blue
      case 'selesai':
        return const Color(0xFF10B981); // green
      case 'ditolak':
      case 'dibatalkan':
        return const Color(0xFFEF4444); // red
      default:
        return const Color(0xFF6B7280); // grey
    }
  }

  Color get _bgColor => _color.withValues(alpha: 0.12);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 3 : 4,
      ),
      decoration: BoxDecoration(
        color: _bgColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _color.withValues(alpha: 0.4)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: _color,
          fontWeight: FontWeight.w600,
          fontSize: compact ? 10 : 12,
        ),
      ),
    );
  }
}
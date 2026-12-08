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

  IconData get _icon {
    switch (status) {
      case 'menunggu_verifikasi':
      case 'menunggu_pembayaran':
      case 'menunggu_pengambilan':
      case 'menunggu_konfirmasi':
        return Icons.schedule;
      case 'disetujui':
        return Icons.play_circle_outline;
      case 'selesai':
        return Icons.check_circle_outline;
      case 'ditolak':
        return Icons.cancel_outlined;
      case 'dibatalkan':
        return Icons.block;
      default:
        return Icons.info_outline;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(_icon, size: compact ? 12 : 14, color: _color),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            color: _color,
            fontWeight: FontWeight.w600,
            fontSize: compact ? 11 : 12,
          ),
        ),
      ],
    );
  }
}
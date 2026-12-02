import 'package:flutter/material.dart';
import 'package:pinjem_aja_mobile/main.dart';

class SearchEmptyState extends StatelessWidget {
  final String query;
  final bool hasActiveFilters;
  final VoidCallback onResetAll;

  const SearchEmptyState({
    super.key,
    required this.query,
    required this.hasActiveFilters,
    required this.onResetAll,
  });

  @override
  Widget build(BuildContext context) {
    final trimmed = query.trim();
    final subtitle = trimmed.isNotEmpty
        ? 'Tidak ada hasil untuk "$trimmed" dengan filter yang kamu pilih.'
        : 'Belum ada barang yang cocok dengan filter yang kamu pilih.';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: CustomPaint(
        painter: _DashedRoundedRectPainter(
          color: AppColors.border,
          radius: 18,
        ),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: const BoxDecoration(
                  color: AppColors.background,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.search_off_rounded,
                  size: 30,
                  color: AppColors.muted,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Barang Tidak Ditemukan',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.muted,
                  height: 1.45,
                ),
              ),
              if (hasActiveFilters) ...[
                const SizedBox(height: 20),
                SizedBox(
                  width: 210,
                  child: ElevatedButton(
                    onPressed: onResetAll,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      foregroundColor: AppColors.primary,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text(
                      'Reset Semua Filter',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _DashedRoundedRectPainter extends CustomPainter {
  final Color color;
  final double radius;

  const _DashedRoundedRectPainter({
    required this.color,
    required this.radius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);

    const dashLength = 7.0;
    const gapLength = 5.0;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = (distance + dashLength).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance += dashLength + gapLength;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRoundedRectPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.radius != radius;
  }
}

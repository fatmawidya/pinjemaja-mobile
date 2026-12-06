import 'package:flutter/material.dart';
import 'package:pinjem_aja_mobile/main.dart';

import '../models/search_item.dart';

const Color _pendingOverlayColor = Color(0xE89C7748);
const Color _borrowedOverlayColor = Color(0xE8545956);

class SearchItemCard extends StatelessWidget {
  final SearchItem item;
  final VoidCallback? onTap;

  const SearchItemCard({
    super.key,
    required this.item,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Foto barang + strip banner status di bawah foto bila tidak tersedia
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: double.infinity,
                  height: 108,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _buildThumbnail(),
                      if (!item.isAvailable)
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          child: _buildStatusOverlay(),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                item.categoryDisplay,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.accent,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                item.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                item.location,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.muted,
                ),
              ),
              const Spacer(),
              const SizedBox(height: 6),
              Text(
                '${item.formattedPrice} / hari',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.danger,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildThumbnail() {
    final url = item.imageUrl;
    if (url == null || url.isEmpty) {
      return _buildPlaceholder();
    }
    return Image.network(
      url,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) => _buildPlaceholder(),
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) return child;
        return Container(
          color: AppColors.primary,
          alignment: Alignment.center,
          child: const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.accent,
            ),
          ),
        );
      },
    );
  }

  Widget _buildPlaceholder() {
    return Container(
      color: AppColors.primary,
      alignment: Alignment.center,
      child: const Icon(
        Icons.image_outlined,
        color: AppColors.accent,
        size: 32,
      ),
    );
  }

  Widget _buildStatusOverlay() {
    final Color bgColor;
    final String label;

    if (item.status == 'pending') {
      bgColor = _pendingOverlayColor;
      label = 'Sedang diproses';
    } else if (item.status == 'dipinjam') {
      bgColor = _borrowedOverlayColor;
      label = 'Sedang dipinjam';
    } else {
      bgColor = _borrowedOverlayColor;
      label = item.statusDisplay.isNotEmpty
          ? item.statusDisplay
          : 'Tidak tersedia';
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 3.5, horizontal: 6),
      color: bgColor,
      alignment: Alignment.center,
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: AppColors.white,
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:pinjem_aja_mobile/main.dart';

import '../models/search_item.dart';

const Color _dangerColor = Color(0xFFC81414);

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
              // Foto barang (tinggi tetap agar proporsional di mobile maupun web lebar)
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: double.infinity,
                  height: 112,
                  child: _buildThumbnail(),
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
                  fontWeight: FontWeight.w600,
                  color: AppColors.text,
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
                  color: _dangerColor,
                ),
              ),
              const SizedBox(height: 8),
              _buildStatusPill(),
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

  Widget _buildStatusPill() {
    final Color bgColor;
    final Color textColor;

    if (item.isAvailable) {
      bgColor = AppColors.accent;
      textColor = AppColors.primary;
    } else if (item.status == 'dipinjam') {
      bgColor = _dangerColor;
      textColor = AppColors.white;
    } else {
      bgColor = AppColors.muted;
      textColor = AppColors.white;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
      ),
      alignment: Alignment.center,
      child: Text(
        item.statusDisplay,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:pinjem_aja_mobile/features/item/models/item.dart';
import 'package:pinjem_aja_mobile/main.dart';

const Color _pendingOverlayColor = Color(0xE89C7748);
const Color _borrowedOverlayColor = Color(0xE8545956);

class ItemStatusBadge extends StatelessWidget {
  const ItemStatusBadge({
    super.key,
    required this.displayStatus,
    required this.label,
    this.fullWidth = true,
  });

  final String displayStatus;
  final String label;
  final bool fullWidth;

  @override
  Widget build(BuildContext context) {
    final Color bgColor;
    final Color textColor;

    if (displayStatus == 'tersedia') {
      bgColor = AppColors.accent;
      textColor = AppColors.primary;
    } else if (displayStatus == 'dipinjam') {
      bgColor = const Color(0xFF545956);
      textColor = AppColors.white;
    } else if (displayStatus == 'pending') {
      bgColor = AppColors.warm;
      textColor = AppColors.white;
    } else {
      bgColor = AppColors.muted;
      textColor = AppColors.white;
    }

    return Container(
      width: fullWidth ? double.infinity : null,
      padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
      ),
      alignment: fullWidth ? Alignment.center : null,
      child: Text(
        label,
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

class ItemCard extends StatelessWidget {
  const ItemCard({
    super.key,
    required this.item,
    this.onTap,
    this.onEdit,
    this.onDelete,
    this.showActions = false,
  });

  final ItemSummary item;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final bool showActions;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
                item.city,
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
              if (showActions) ...[
                const SizedBox(height: 8),
                ItemStatusBadge(
                  displayStatus: item.displayStatus,
                  label: item.statusLabel,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: onEdit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.accent,
                          foregroundColor: AppColors.primary,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          minimumSize: const Size(0, 32),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text(
                          'Edit',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: onDelete,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.danger,
                          foregroundColor: AppColors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          minimumSize: const Size(0, 32),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text(
                          'Hapus',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusOverlay() {
    final Color bgColor;
    final String label;

    if (item.displayStatus == 'pending') {
      bgColor = _pendingOverlayColor;
      label = 'Sedang diproses';
    } else if (item.displayStatus == 'dipinjam') {
      bgColor = _borrowedOverlayColor;
      label = 'Sedang dipinjam';
    } else {
      bgColor = _borrowedOverlayColor;
      label = item.statusLabel;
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
}

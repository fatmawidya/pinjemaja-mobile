import 'package:flutter/material.dart';
import 'package:pinjem_aja_mobile/features/chat/models/chat_models.dart';
import 'package:pinjem_aja_mobile/features/item/models/item.dart';
import 'package:pinjem_aja_mobile/features/item/screens/item_detail_screen.dart';

class ChatItemCard extends StatelessWidget {
  const ChatItemCard({super.key, required this.item, this.onRemove});
  final ChatItem item;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: Card(
        elevation: 0,
        color: colors.surface,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => ItemDetailScreen(itemId: item.id),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                    width: 52,
                    height: 52,
                    child: item.imageUrl == null
                        ? const Icon(Icons.inventory_2_outlined)
                        : Image.network(
                            item.imageUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) =>
                                const Icon(Icons.inventory_2_outlined),
                          ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        '${formatRupiah(item.price)} / hari',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                if (onRemove != null)
                  IconButton(
                    tooltip: 'Lepas konteks barang',
                    onPressed: onRemove,
                    icon: const Icon(Icons.close, size: 18),
                  )
                else
                  const Icon(Icons.chevron_right, size: 18),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

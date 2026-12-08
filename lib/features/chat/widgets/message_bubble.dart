import 'package:flutter/material.dart';
import 'package:pinjem_aja_mobile/features/chat/models/chat_models.dart';

import 'chat_item_card.dart';

enum _MessageAction { edit, delete }

class ChatMessageBubble extends StatelessWidget {
  const ChatMessageBubble({
    super.key,
    required this.message,
    required this.mine,
    this.onEdit,
    this.onDelete,
  });

  final ChatMessage message;
  final bool mine;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final date = message.createdAt.toLocal();
    final localization = MaterialLocalizations.of(context);
    final clock = localization.formatTimeOfDay(TimeOfDay.fromDateTime(date));
    final label = DateUtils.isSameDay(date, DateTime.now())
        ? clock
        : '${localization.formatShortDate(date)} · $clock';
    return Padding(
      padding: EdgeInsets.only(
        left: mine ? 32 : 0,
        right: mine ? 0 : 32,
        bottom: 8,
      ),
      child: Align(
        alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 9, 12, 7),
          decoration: BoxDecoration(
            color: mine
                ? colors.primaryContainer
                : colors.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(14),
          ),
          child: IntrinsicWidth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!message.isDeleted && message.contextItem != null)
                  ChatItemCard(item: message.contextItem!),
                Text(
                  message.isDeleted ? 'Pesan telah dihapus' : message.text,
                  textAlign: TextAlign.left,
                  style: TextStyle(
                    color: mine ? colors.onPrimaryContainer : colors.onSurface,
                    fontStyle: message.isDeleted
                        ? FontStyle.italic
                        : FontStyle.normal,
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (message.editedAt != null && !message.isDeleted) ...[
                        Text(
                          'edited',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.onSurfaceVariant,
                            fontSize: 10,
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      Flexible(
                        child: Text(
                          label,
                          textAlign: TextAlign.right,
                          style: theme.textTheme.labelSmall,
                        ),
                      ),
                      if (mine &&
                          !message.isDeleted &&
                          (onEdit != null || onDelete != null))
                        PopupMenuButton<_MessageAction>(
                          tooltip: 'Opsi pesan',
                          icon: const Icon(Icons.more_horiz, size: 18),
                          padding: EdgeInsets.zero,
                          style: IconButton.styleFrom(
                            minimumSize: const Size(32, 32),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          constraints: const BoxConstraints(minWidth: 136),
                          onSelected: (value) => switch (value) {
                            _MessageAction.edit => onEdit?.call(),
                            _MessageAction.delete => onDelete?.call(),
                          },
                          itemBuilder: (_) => [
                            if (onEdit != null)
                              const PopupMenuItem(
                                value: _MessageAction.edit,
                                child: Text('Edit'),
                              ),
                            if (onDelete != null)
                              const PopupMenuItem(
                                value: _MessageAction.delete,
                                child: Text('Hapus'),
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

enum ChatDeletion { forMe, forEveryone }

Future<ChatDeletion?> confirmChatDeletion(BuildContext context) async {
  final deletion = await showDialog<ChatDeletion>(
    context: context,
    builder: (context) => AlertDialog(
      icon: Icon(
        Icons.delete_outline,
        color: Theme.of(context).colorScheme.primary,
      ),
      title: const Text('Hapus pesan'),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      content: const SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _DeletionOption(
              deletion: ChatDeletion.forMe,
              icon: Icons.person_outline,
              title: 'Hapus untuk saya',
              description: 'Hapus pesan dari riwayatmu saja.',
            ),
            SizedBox(height: 12),
            _DeletionOption(
              deletion: ChatDeletion.forEveryone,
              icon: Icons.group_outlined,
              title: 'Hapus untuk semua',
              description: 'Hapus pesan dari kedua sisi percakapan.',
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
      ],
    ),
  );
  if (deletion == null || !context.mounted) return null;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) {
      final colors = Theme.of(context).colorScheme;
      return AlertDialog(
        icon: Icon(
          deletion == ChatDeletion.forMe
              ? Icons.delete_outline
              : Icons.delete_forever_outlined,
          color: colors.error,
        ),
        title: const Text('Hapus pesan?'),
        content: Text(
          deletion == ChatDeletion.forMe
              ? 'Pesan ini akan dihapus dari riwayatmu saja.'
              : 'Pesan ini akan dihapus untuk semua peserta.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: colors.error,
              foregroundColor: colors.onError,
            ),
            onPressed: () => Navigator.pop(context, true),
            icon: const Icon(Icons.delete_outline, size: 18),
            label: const Text('Hapus'),
          ),
        ],
      );
    },
  );
  return confirmed == true ? deletion : null;
}

class _DeletionOption extends StatelessWidget {
  const _DeletionOption({
    required this.deletion,
    required this.icon,
    required this.title,
    required this.description,
  });
  final ChatDeletion deletion;
  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final color = deletion == ChatDeletion.forEveryone
        ? colors.error
        : colors.primary;
    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: color.withValues(alpha: 0.25)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.pop(context, deletion),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleSmall
                          ?.copyWith(color: color, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

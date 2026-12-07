import 'package:flutter/material.dart';

class ChatStatus extends StatelessWidget {
  const ChatStatus({
    super.key,
    required this.icon,
    required this.title,
    this.detail,
    this.action,
  });

  final IconData icon;
  final String title;
  final String? detail;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 36, color: theme.colorScheme.primary),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            if (detail case final text?)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(text, textAlign: TextAlign.center),
              ),
            if (action case final button?)
              Padding(padding: const EdgeInsets.only(top: 12), child: button),
          ],
        ),
      ),
    );
  }
}

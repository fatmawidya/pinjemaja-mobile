import 'package:flutter/material.dart';
import 'package:pinjem_aja_mobile/core/services/api_exception.dart';
import 'package:pinjem_aja_mobile/features/chat/models/chat_models.dart';
import 'package:pinjem_aja_mobile/features/chat/services/chat_service.dart';

class MessageComposer extends StatefulWidget {
  const MessageComposer({
    super.key,
    required this.saving,
    required this.onSend,
    this.enabled = true,
  });

  final bool saving;
  final bool enabled;
  final Future<bool> Function(String) onSend;

  @override
  State<MessageComposer> createState() => _MessageComposerState();
}

class _MessageComposerState extends State<MessageComposer> {
  final _form = GlobalKey<FormState>();
  final _text = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting ||
        widget.saving ||
        !widget.enabled ||
        !_form.currentState!.validate()) {
      return;
    }
    final draft = _text.text;
    _submitting = true;
    try {
      final sent = await widget.onSend(draft);
      if (sent && mounted && _text.text == draft) _text.clear();
    } finally {
      _submitting = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
        child: Form(
          key: _form,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextFormField(
                  controller: _text,
                  minLines: 1,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Tulis pesan',
                    border: OutlineInputBorder(),
                    isDense: true,
                    errorMaxLines: 2,
                  ),
                  validator: validateChatMessage,
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                tooltip: 'Kirim pesan',
                onPressed: widget.saving || !widget.enabled ? null : _submit,
                icon: widget.saving
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send_outlined),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class EditChatMessageDialog extends StatefulWidget {
  const EditChatMessageDialog({
    super.key,
    required this.initialText,
    required this.save,
  });

  final String initialText;
  final Future<void> Function(String) save;

  @override
  State<EditChatMessageDialog> createState() => _EditChatMessageDialogState();
}

class _EditChatMessageDialogState extends State<EditChatMessageDialog> {
  final _form = GlobalKey<FormState>();
  late final _text = TextEditingController(text: widget.initialText);
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.save(_text.text);
      if (mounted) Navigator.of(context).pop();
    } on ChatSessionExpired {
      // The thread shows the sign-in action when the dialog closes.
      if (mounted) Navigator.of(context).pop();
    } on ApiException catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = error.message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: const Text('Edit pesan'),
      content: Form(
        key: _form,
        child: TextFormField(
          controller: _text,
          autofocus: true,
          minLines: 1,
          maxLines: 4,
          readOnly: _saving,
          decoration: const InputDecoration(
            labelText: 'Isi pesan',
            errorMaxLines: 3,
          ),
          validator: validateChatMessage,
          forceErrorText: _error,
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _saving ? null : _submit,
          child: Text(_saving ? 'Menyimpan…' : 'Simpan'),
        ),
      ],
    );
  }
}

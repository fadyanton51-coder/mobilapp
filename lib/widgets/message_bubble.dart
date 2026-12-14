import 'package:flutter/material.dart';

import '../models/chat_message.dart';
import '../theme/devhub_theme.dart';

class MessageBubble extends StatelessWidget {
  final ChatMessage message;
  final bool isMine;
  final bool isGroup;
  final String currentUserId;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const MessageBubble({
    super.key,
    required this.message,
    required this.isMine,
    required this.currentUserId,
    this.isGroup = false,
    this.onEdit,
    this.onDelete,
  });

  String _time() {
    final date = message.createdAt;
    if (date == null) return '';
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final delivered = message.deliveredTo.any((id) => id != currentUserId);
    final read = message.readBy.any((id) => id != currentUserId);
    final receiptColor = read ? const Color(0xFF36B7F0) : theme.colorScheme.onSurfaceVariant;

    final bubble = Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .82),
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.fromLTRB(12, 9, 10, 7),
        decoration: BoxDecoration(
          color: isMine
              ? (theme.brightness == Brightness.dark
                  ? DevHubColors.burgundy.withValues(alpha: .36)
                  : const Color(0xFFE7F0FF))
              : theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(17),
            topRight: const Radius.circular(17),
            bottomLeft: Radius.circular(isMine ? 17 : 4),
            bottomRight: Radius.circular(isMine ? 4 : 17),
          ),
          border: Border.all(color: theme.colorScheme.outlineVariant.withValues(alpha: .35)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isGroup && !isMine)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(message.senderName,
                    style: TextStyle(color: theme.colorScheme.primary, fontSize: 11, fontWeight: FontWeight.w700)),
              ),
            if (message.type == 'image' && message.attachmentUrl != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.network(
                  message.attachmentUrl!,
                  width: 245,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const Icon(Icons.broken_image),
                ),
              )
            else
              Text(message.text, style: theme.textTheme.bodyMedium),
            if (message.type == 'link')
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('LINK', style: TextStyle(color: theme.colorScheme.primary, fontSize: 10)),
              ),
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (message.isEdited)
                  Padding(
                    padding: const EdgeInsets.only(right: 5),
                    child: Text('edited', style: TextStyle(fontSize: 9, color: theme.colorScheme.onSurfaceVariant)),
                  ),
                Text(_time(), style: TextStyle(fontSize: 10, color: theme.colorScheme.onSurfaceVariant)),
                if (isMine) ...[
                  const SizedBox(width: 5),
                  Icon(
                    delivered || read ? Icons.done_all : Icons.done,
                    size: 16,
                    color: read ? receiptColor : theme.colorScheme.onSurfaceVariant,
                  ),
                ],
                if (isGroup && isMine && message.readBy.length > 1) ...[
                  const SizedBox(width: 4),
                  Text('${message.readBy.length - 1} read',
                      style: TextStyle(fontSize: 9, color: theme.colorScheme.onSurfaceVariant)),
                ],
              ],
            ),
          ],
        ),
      ),
    );

    if (!isMine || (onEdit == null && onDelete == null)) return bubble;

    return GestureDetector(
      onLongPress: () async {
        await showModalBottomSheet<void>(
          context: context,
          showDragHandle: true,
          builder: (sheetContext) => SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (onEdit != null)
                  ListTile(
                    leading: const Icon(Icons.edit_outlined),
                    title: const Text('Edit message'),
                    onTap: () {
                      Navigator.pop(sheetContext);
                      onEdit!.call();
                    },
                  ),
                if (onDelete != null)
                  ListTile(
                    leading: const Icon(Icons.delete_outline, color: Colors.red),
                    title: const Text('Delete message'),
                    textColor: Colors.red,
                    onTap: () async {
                      Navigator.pop(sheetContext);
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (dialogContext) => AlertDialog(
                          title: const Text('Delete message?'),
                          content: const Text('This message will be removed from the conversation.'),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
                            FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Delete')),
                          ],
                        ),
                      );
                      if (confirm == true) onDelete!.call();
                    },
                  ),
              ],
            ),
          ),
        );
      },
      child: bubble,
    );
  }
}

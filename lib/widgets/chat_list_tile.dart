import 'package:flutter/material.dart';

import '../theme/devhub_theme.dart';

class ChatListTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool group;
  final String photoUrl;
  final VoidCallback onTap;

  const ChatListTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.group = false,
    this.photoUrl = '',
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: CircleAvatar(
        radius: 25,
        backgroundColor: DevHubColors.royalBlue.withValues(alpha: .2),
        backgroundImage: photoUrl.isNotEmpty ? NetworkImage(photoUrl) : null,
        child: photoUrl.isEmpty ? Icon(group ? Icons.groups : Icons.person, color: Theme.of(context).colorScheme.primary) : null,
      ),
      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: const Icon(Icons.chevron_right),
    );
  }
}

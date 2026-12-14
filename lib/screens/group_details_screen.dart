import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/chat_media_service.dart';
import '../services/messenger_service.dart';

class GroupDetailsScreen extends StatefulWidget {
  final String chatId;
  const GroupDetailsScreen({super.key, required this.chatId});

  @override
  State<GroupDetailsScreen> createState() => _GroupDetailsScreenState();
}

class _GroupDetailsScreenState extends State<GroupDetailsScreen> {
  final service = MessengerService();
  final media = ChatMediaService();
  bool saving = false;

  Future<void> _editGroup(Map<String, dynamic> data) async {
    final controller = TextEditingController(text: (data['title'] ?? 'Group').toString());
    final title = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Change group name'),
        content: TextField(controller: controller, autofocus: true, maxLength: 40),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, controller.text), child: const Text('Save')),
        ],
      ),
    );
    controller.dispose();
    if (title == null || title.trim().isEmpty) return;
    try {
      await service.updateGroupDetails(chatId: widget.chatId, title: title);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not update group: $e')));
    }
  }

  Future<void> _changePhoto() async {
    setState(() => saving = true);
    try {
      final url = await media.pickAndUploadGroupImage(widget.chatId);
      if (url != null) await service.updateGroupDetails(chatId: widget.chatId, photoUrl: url);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not update photo: $e')));
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUid = FirebaseAuth.instance.currentUser?.uid;
    return Scaffold(
      appBar: AppBar(title: const Text('Group details')),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('devhub_chats').doc(widget.chatId).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text('Could not load group: ${snapshot.error}'));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final data = snapshot.data?.data();
          if (data == null) return const Center(child: Text('Group not found.'));
          final members = List<String>.from(data['memberIds'] ?? []);
          final names = Map<String, dynamic>.from(data['memberNames'] ?? {});
          final photos = Map<String, dynamic>.from(data['memberPhotos'] ?? {});
          final title = (data['title'] ?? 'Group').toString();
          final photo = (data['photoUrl'] ?? '').toString();
          final isCreator = data['createdBy'] == currentUid;
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Center(
                child: Stack(
                  children: [
                    CircleAvatar(
                      radius: 52,
                      backgroundImage: photo.isNotEmpty ? NetworkImage(photo) : null,
                      child: photo.isEmpty ? const Icon(Icons.groups, size: 46) : null,
                    ),
                    if (isCreator)
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: IconButton.filled(
                          onPressed: saving ? null : _changePhoto,
                          icon: saving
                              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                              : const Icon(Icons.camera_alt, size: 18),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Center(child: Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold))),
              if (isCreator)
                Center(child: TextButton.icon(onPressed: () => _editGroup(data), icon: const Icon(Icons.edit), label: const Text('Edit group name'))),
              const SizedBox(height: 12),
              Text('Members (${members.length})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
              const Divider(),
              ...members.map((uid) {
                final name = (names[uid] ?? 'Developer').toString();
                final image = (photos[uid] ?? '').toString();
                return ListTile(
                  leading: CircleAvatar(backgroundImage: image.isNotEmpty ? NetworkImage(image) : null, child: image.isEmpty ? Text(name.isNotEmpty ? name[0].toUpperCase() : '?') : null),
                  title: Text(name),
                  subtitle: Text(uid, maxLines: 1, overflow: TextOverflow.ellipsis),
                  trailing: uid == data['createdBy'] ? const Chip(label: Text('Admin')) : null,
                );
              }),
            ],
          );
        },
      ),
    );
  }
}

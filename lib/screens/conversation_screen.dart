
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:zego_uikit_prebuilt_call/zego_uikit_prebuilt_call.dart';

import '../models/chat_message.dart';
import '../services/messenger_service.dart';
import '../services/chat_media_service.dart';
import '../services/call_service.dart';
import '../services/zego_call_service.dart';
import '../widgets/message_bubble.dart';
import '../widgets/chat_input_bar.dart';
import 'group_details_screen.dart';

class ConversationScreen extends StatefulWidget {
  final String chatId;
  final String title;
  final bool isGroup;

  const ConversationScreen({
    super.key,
    required this.chatId,
    required this.title,
    this.isGroup = false,
  });

  @override
  State<ConversationScreen> createState() => _ConversationScreenState();
}

class _ConversationScreenState extends State<ConversationScreen> {
  final service = MessengerService();
  final media = ChatMediaService();
  final callService = CallService();
  final input = TextEditingController();

  bool sending = false;
  bool startingCall = false;
  String? lastReadMessageId;
  String? lastDeliveredMessageId;

  Future<void> send() async {
    if (sending || input.text.trim().isEmpty) return;

    setState(() => sending = true);

    try {
      final value = input.text.trim();

      await service.sendMessage(
        chatId: widget.chatId,
        text: value,
        type: value.startsWith('https://') ||
                value.startsWith('http://')
            ? 'link'
            : 'text',
      );

      input.clear();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Message failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  Future<void> attachImage() async {
    try {
      final url = await media.pickAndUploadImage(widget.chatId);
      if (url == null) return;

      await service.sendMessage(
        chatId: widget.chatId,
        text: '',
        type: 'image',
        attachmentUrl: url,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Upload failed: $e')),
        );
      }
    }
  }

  Future<void> _editMessage(ChatMessage message) async {
    final controller = TextEditingController(text: message.text);

    final edited = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Edit message'),
        content: TextField(
          controller: controller,
          autofocus: true,
          minLines: 1,
          maxLines: 5,
          decoration: const InputDecoration(hintText: 'Message'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(
              dialogContext,
              controller.text,
            ),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    controller.dispose();

    if (edited == null ||
        edited.trim().isEmpty ||
        edited.trim() == message.text) {
      return;
    }

    try {
      await service.editMessage(
        chatId: widget.chatId,
        messageId: message.id,
        newText: edited,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not edit: $e')),
        );
      }
    }
  }

  Future<void> _deleteMessage(ChatMessage message) async {
    try {
      await service.deleteMessage(
        chatId: widget.chatId,
        messageId: message.id,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not delete: $e')),
        );
      }
    }
  }

  String _zegoUserId(String id) {
    final safe = id.trim().replaceAll(
      RegExp(r'[^a-zA-Z0-9_]'),
      '_',
    );

    if (safe.isEmpty) {
      throw StateError('Invalid Zego user ID.');
    }

    return safe.length > 32 ? safe.substring(0, 32) : safe;
  }

  Future<String> _getMemberDisplayName(
    String uid,
    Map<String, dynamic> storedNames,
  ) async {
    try {
      final profile = await FirebaseFirestore.instance
          .collection('devhub_profiles')
          .doc(uid)
          .get();

      final profileName =
          profile.data()?['displayName']?.toString().trim();

      if (profileName != null && profileName.isNotEmpty) {
        return profileName;
      }
    } catch (e) {
      debugPrint('Could not load call participant profile: $e');
    }

    final storedName = storedNames[uid]?.toString().trim();

    if (storedName != null && storedName.isNotEmpty) {
      return storedName;
    }

    final shortId = uid.substring(
      0,
      uid.length > 6 ? 6 : uid.length,
    );

    return 'Developer $shortId';
  }

  Future<void> _startCall({required bool video}) async {
    if (startingCall) return;

    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    setState(() => startingCall = true);

    String? createdCallId;

    try {
      // Load the current user's real profile name from Firestore.
      final myProfile = await FirebaseFirestore.instance
          .collection('devhub_profiles')
          .doc(currentUser.uid)
          .get();

      final profileName =
          myProfile.data()?['displayName']?.toString().trim();

      final authDisplayName = currentUser.displayName?.trim();

      final myDisplayName =
          profileName != null && profileName.isNotEmpty
              ? profileName
              : (authDisplayName != null &&
                      authDisplayName.isNotEmpty
                  ? authDisplayName
                  : currentUser.email?.split('@').first ??
                      'Developer');

      await ZegoCallService.instance.initialize(
        userId: currentUser.uid,
        userName: myDisplayName,
      );

      if (!ZegoCallService.instance.isInitialized) {
        throw StateError('Zego invitation service is not initialized.');
      }

      final chatSnapshot = await FirebaseFirestore.instance
          .collection('devhub_chats')
          .doc(widget.chatId)
          .get();

      if (!chatSnapshot.exists) {
        throw StateError('Conversation not found.');
      }

      final chatData = chatSnapshot.data() ?? {};
      final rawMembers = chatData['memberIds'];

      if (rawMembers is! List) {
        throw StateError('Conversation members are missing.');
      }

      final participants = rawMembers
          .whereType<String>()
          .where((id) => id.trim().isNotEmpty)
          .toSet()
          .toList();

      if (!participants.contains(currentUser.uid)) {
        throw StateError(
          'You are not a member of this conversation.',
        );
      }

      final rawNames = chatData['memberNames'];
      final memberNames = rawNames is Map
          ? Map<String, dynamic>.from(rawNames)
          : <String, dynamic>{};

      final otherMembers = participants
          .where((id) => id != currentUser.uid)
          .toList();

      if (otherMembers.isEmpty) {
        throw StateError('There are no other participants to call.');
      }

      final invitees = <ZegoCallUser>[];

      for (final id in otherMembers) {
        final displayName = await _getMemberDisplayName(
          id,
          memberNames,
        );

        invitees.add(
          ZegoCallUser(
            _zegoUserId(id),
            displayName,
          ),
        );
      }

      createdCallId = await callService.createCall(
        conversationId: widget.chatId,
        participants: participants,
        video: video,
      );

      final sent = await ZegoUIKitPrebuiltCallInvitationService().send(
        invitees: invitees,
        isVideoCall: video,
        callID: createdCallId,
        timeoutSeconds: 60,
        notificationTitle: widget.title,
        notificationMessage:
            video ? 'Incoming video call' : 'Incoming voice call',
      );

      if (!sent) {
        throw StateError(
          'Zego could not send the call invitation. '
          'Check ZEGO_APP_SIGN and invitation initialization.',
        );
      }
    } catch (e) {
      if (createdCallId != null) {
        try {
          await callService.endCall(createdCallId);
        } catch (endError) {
          debugPrint('Could not close failed call: $endError');
        }
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not start call: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => startingCall = false);
      }
    }
  }

  Future<void> _showCallOptions() async {
    if (startingCall) return;

    final video = await showModalBottomSheet<bool>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.phone),
              title: const Text('Voice call'),
              onTap: () => Navigator.pop(sheetContext, false),
            ),
            ListTile(
              leading: const Icon(Icons.videocam),
              title: const Text('Video call'),
              onTap: () => Navigator.pop(sheetContext, true),
            ),
          ],
        ),
      ),
    );

    if (video != null && mounted) {
      await _startCall(video: video);
    }
  }

  Future<void> _clearChat() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Clear conversation?'),
        content: const Text(
          'This permanently deletes all messages for every participant. '
          'This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton.tonal(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Clear chat'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await service.clearChat(widget.chatId);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Conversation cleared.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not clear conversation: $e')),
        );
      }
    }
  }

  void _updateReceipts(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    if (docs.isEmpty) return;

    final newest = docs.first.id;

    if (lastDeliveredMessageId != newest) {
      lastDeliveredMessageId = newest;
      service
          .markMessagesAsDelivered(widget.chatId, docs)
          .catchError((_) {});
    }

    if (lastReadMessageId != newest) {
      lastReadMessageId = newest;
      service.markMessagesAsRead(widget.chatId, docs).catchError((_) {});
    }
  }

  String _callStatusLabel(
    Map<String, dynamic> data,
    String currentUid,
  ) {
    final status = (data['status'] ?? '').toString();
    final createdBy = (data['createdBy'] ?? '').toString();

    switch (status) {
      case 'ringing':
        return createdBy == currentUid
            ? 'Outgoing call'
            : 'Incoming call';
      case 'accepted':
        return 'Call in progress';
      case 'rejected':
        return createdBy == currentUid
            ? 'Call declined'
            : 'Call rejected';
      case 'missed':
        return 'Missed call';
      case 'ended':
        return 'Call ended';
      default:
        return 'Call';
    }
  }

  String _callTime(dynamic value) {
    if (value is! Timestamp) return '';

    final date = value.toDate().toLocal();
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');

    return '$hour:$minute';
  }

  String _callDuration(dynamic value) {
    final seconds = value is num ? value.toInt() : 0;

    if (seconds <= 0) return '';

    final minutes = seconds ~/ 60;
    final remainingSeconds = seconds % 60;

    if (minutes == 0) {
      return '${remainingSeconds}s';
    }

    return '${minutes}m ${remainingSeconds}s';
  }

  Widget _callHistory() {
    final currentUid = FirebaseAuth.instance.currentUser?.uid ?? '';

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: callService.watchCallHistory(
        conversationId: widget.chatId,
      ),
      builder: (context, snapshot) {
        if (snapshot.hasError || !snapshot.hasData) {
          return const SizedBox.shrink();
        }

        final docs = snapshot.data!.docs;

        if (docs.isEmpty) {
          return const SizedBox.shrink();
        }

        final visibleDocs = docs.take(3).toList();

        return Container(
          width: double.infinity,
          margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Theme.of(context)
                .colorScheme
                .surfaceContainerHighest
                .withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.history, size: 17),
                  const SizedBox(width: 7),
                  Text(
                    'Recent calls',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ],
              ),
              const SizedBox(height: 5),
              ...visibleDocs.map((doc) {
                final data = doc.data();
                final isVideo = data['type'] == 'video';
                final createdBy =
                    (data['createdBy'] ?? '').toString();
                final isOutgoing = createdBy == currentUid;

                final status = (data['status'] ?? '').toString();
                final missed = status == 'missed' ||
                    status == 'rejected';

                final duration = _callDuration(
                  data['durationSeconds'],
                );

                final time = _callTime(data['createdAt']);

                return ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    radius: 17,
                    child: Icon(
                      isVideo ? Icons.videocam : Icons.phone,
                      size: 18,
                    ),
                  ),
                  title: Text(
                    _callStatusLabel(data, currentUid),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: missed
                          ? Theme.of(context).colorScheme.error
                          : null,
                    ),
                  ),
                  subtitle: Text(
                    [
                      isVideo ? 'Video call' : 'Voice call',
                      if (duration.isNotEmpty) duration,
                    ].join(' • '),
                    style: const TextStyle(fontSize: 11),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isOutgoing
                            ? Icons.call_made
                            : Icons.call_received,
                        size: 15,
                        color: missed
                            ? Theme.of(context).colorScheme.error
                            : Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        time,
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }

  Widget _header() {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: service.watchChat(widget.chatId),
      builder: (context, chatSnapshot) {
        final chat = chatSnapshot.data?.data() ?? {};

        final members = List<String>.from(
          chat['memberIds'] ?? [],
        );

        final names = Map<String, dynamic>.from(
          chat['memberNames'] ?? {},
        );

        final currentUid =
            FirebaseAuth.instance.currentUser?.uid ?? '';

        String? otherUid;

        for (final memberId in members) {
          if (memberId != currentUid) {
            otherUid = memberId;
            break;
          }
        }

        final isGroup = chat['type'] == 'group' || widget.isGroup;

        final title = isGroup
            ? (chat['title'] ?? widget.title).toString()
            : (otherUid == null
                ? widget.title
                : (names[otherUid] ?? widget.title).toString());

        final groupPhoto = (chat['photoUrl'] ?? '').toString();

        Widget avatar(String url, {bool group = false}) {
          return CircleAvatar(
            radius: 19,
            backgroundImage:
                url.isNotEmpty ? NetworkImage(url) : null,
            child: url.isEmpty
                ? Icon(
                    group ? Icons.groups : Icons.person,
                    size: 20,
                  )
                : null,
          );
        }

        if (isGroup || otherUid == null) {
          return Row(
            children: [
              avatar(groupPhoto, group: true),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            ],
          );
        }

        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: service.watchProfile(otherUid),
          builder: (context, profileSnapshot) {
            final profile = profileSnapshot.data?.data() ?? {};

            final name = (profile['displayName'] ??
                    names[otherUid] ??
                    title)
                .toString();

            final photo = (profile['photoUrl'] ?? '').toString();
            final online = profile['isOnline'] == true;

            return Row(
              children: [
                avatar(photo),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        online ? 'Online' : 'Tap for profile',
                        style: TextStyle(
                          fontSize: 11,
                          color: Theme.of(context)
                              .colorScheme
                              .onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: _header(),
        actions: [
          IconButton(
            tooltip: 'Voice / video call',
            icon: startingCall
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.video_call),
            onPressed: startingCall ? null : _showCallOptions,
          ),
          PopupMenuButton<String>(
            tooltip: 'Conversation options',
            onSelected: (value) {
              if (value == 'clear') _clearChat();
            },
            itemBuilder: (context) => const [
              PopupMenuItem<String>(
                value: 'clear',
                child: Row(
                  children: [
                    Icon(Icons.delete_sweep_outlined),
                    SizedBox(width: 10),
                    Text('Clear chat'),
                  ],
                ),
              ),
            ],
          ),
          if (widget.isGroup)
            IconButton(
              tooltip: 'Group details',
              icon: const Icon(Icons.info_outline),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => GroupDetailsScreen(
                      chatId: widget.chatId,
                    ),
                  ),
                );
              },
            ),
        ],
      ),
      body: Column(
        children: [
          _callHistory(),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: service.watchMessages(widget.chatId),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Text('Error: ${snapshot.error}'),
                  );
                }

                if (!snapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                final docs = snapshot.data!.docs;

                _updateReceipts(docs);

                if (docs.isEmpty) {
                  return const Center(child: Text('Say hello 👋'));
                }

                final currentUid =
                    FirebaseAuth.instance.currentUser?.uid ?? '';

                return ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.all(14),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final doc = docs[index];

                    final message = ChatMessage.fromMap(
                      doc.id,
                      doc.data(),
                    );

                    final mine = message.senderId == currentUid;

                    return MessageBubble(
                      message: message,
                      isMine: mine,
                      isGroup: widget.isGroup,
                      currentUserId: currentUid,
                      onEdit: mine &&
                              (message.type == 'text' ||
                                  message.type == 'link') &&
                              message.text.isNotEmpty
                          ? () => _editMessage(message)
                          : null,
                      onDelete: mine
                          ? () => _deleteMessage(message)
                          : null,
                    );
                  },
                );
              },
            ),
          ),
          ChatInputBar(
            controller: input,
            sending: sending,
            onSend: send,
            onAttach: attachImage,
          ),
        ],
      ),
    );
  }
}


import 'package:cloud_firestore/cloud_firestore.dart';

class ChatConversation {
  final String id;
  final String title;
  final String type;
  final List<String> memberIds;
  final String createdBy;
  final String lastMessage;
  final String lastSenderId;
  final DateTime? updatedAt;

  const ChatConversation({
    required this.id,
    required this.title,
    required this.type,
    required this.memberIds,
    required this.createdBy,
    required this.lastMessage,
    required this.lastSenderId,
    this.updatedAt,
  });

  bool get isGroup => type == 'group';

  DateTime? get lastMessageAt => updatedAt;

  factory ChatConversation.fromMap(
    String id,
    Map<String, dynamic> map,
  ) {
    final timestamp = map['updatedAt'];

    return ChatConversation(
      id: id,
      title: map['title']?.toString() ?? 'Chat',
      type: map['type']?.toString() ?? 'private',
      memberIds: List<String>.from(map['memberIds'] ?? []),
      createdBy: map['createdBy']?.toString() ?? '',
      lastMessage: map['lastMessage']?.toString() ?? '',
      lastSenderId: map['lastSenderId']?.toString() ?? '',
      updatedAt: timestamp is Timestamp
          ? timestamp.toDate()
          : null,
    );
  }
}

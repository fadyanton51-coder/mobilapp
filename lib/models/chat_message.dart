import 'package:cloud_firestore/cloud_firestore.dart';

class ChatMessage {
  final String id;
  final String senderId;
  final String senderName;
  final String text;
  final String type;
  final String? attachmentUrl;
  final DateTime? createdAt;
  final DateTime? editedAt;
  final List<String> deliveredTo;
  final List<String> readBy;

  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.text,
    required this.type,
    this.attachmentUrl,
    this.createdAt,
    this.editedAt,
    this.deliveredTo = const [],
    this.readBy = const [],
  });

  bool get isEdited => editedAt != null;

  factory ChatMessage.fromMap(String id, Map<String, dynamic> map) {
    DateTime? date(dynamic value) =>
        value is Timestamp ? value.toDate() : null;

    List<String> strings(dynamic value) =>
        value is Iterable ? value.map((e) => e.toString()).toList() : [];

    return ChatMessage(
      id: id,
      senderId: map['senderId']?.toString() ?? '',
      senderName: map['senderName']?.toString() ?? 'Developer',
      text: map['text']?.toString() ?? '',
      type: map['type']?.toString() ?? 'text',
      attachmentUrl: map['attachmentUrl']?.toString(),
      createdAt: date(map['createdAt']),
      editedAt: date(map['editedAt']),
      deliveredTo: strings(map['deliveredTo']),
      readBy: strings(map['readBy']),
    );
  }
}

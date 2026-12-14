
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/chat_conversation.dart';
import '../models/chat_message.dart';

class MessagingService {
  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  MessagingService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _db = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  String get currentUserId {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('You must sign in first.');
    }

    return user.uid;
  }

  CollectionReference<Map<String, dynamic>>
      get _conversations => _db.collection('conversations');

  DocumentReference<Map<String, dynamic>>
      _conversation(String id) {
    return _conversations.doc(id);
  }

  CollectionReference<Map<String, dynamic>>
      _messages(String id) {
    return _conversation(id).collection('messages');
  }

  Stream<List<ChatConversation>> watchConversations() {
    return _conversations
        .where(
          'memberIds',
          arrayContains: currentUserId,
        )
        .snapshots()
        .map((snapshot) {
      final items = snapshot.docs
          .map(
            (doc) => ChatConversation.fromMap(
              doc.id,
              doc.data(),
            ),
          )
          .toList();

      items.sort((a, b) {
        return (b.lastMessageAt ?? DateTime(2000))
            .compareTo(a.lastMessageAt ?? DateTime(2000));
      });

      return items;
    });
  }

  Future<String> createPrivateConversation({
    required String otherUserId,
    required String otherUserName,
  }) async {
    if (otherUserId == currentUserId) {
      throw Exception('You cannot chat with yourself.');
    }

    final members = [currentUserId, otherUserId]..sort();

    final existing = await _conversations
        .where('type', isEqualTo: 'private')
        .where('memberIds', isEqualTo: members)
        .limit(1)
        .get();

    if (existing.docs.isNotEmpty) {
      return existing.docs.first.id;
    }

    final ref = _conversations.doc();

    await ref.set({
      'title': otherUserName,
      'type': 'private',
      'memberIds': members,
      'createdBy': currentUserId,
      'lastMessage': '',
      'lastMessageSender': '',
      'lastMessageAt': FieldValue.serverTimestamp(),
      'createdAt': FieldValue.serverTimestamp(),
    });

    return ref.id;
  }

  Future<String> createGroup({
    required String name,
    required List<String> memberIds,
  }) async {
    final cleanName = name.trim();

    if (cleanName.isEmpty) {
      throw Exception('Group name is required.');
    }

    final members = {
      currentUserId,
      ...memberIds.where((id) => id.trim().isNotEmpty),
    }.toList();

    if (members.length < 2) {
      throw Exception('A group needs at least two members.');
    }

    final ref = _conversations.doc();

    await ref.set({
      'title': cleanName,
      'type': 'group',
      'memberIds': members,
      'createdBy': currentUserId,
      'lastMessage': 'Group created',
      'lastMessageSender': currentUserId,
      'lastMessageAt': FieldValue.serverTimestamp(),
      'createdAt': FieldValue.serverTimestamp(),
    });

    return ref.id;
  }

  Stream<List<ChatMessage>> watchMessages(
    String conversationId,
  ) {
    return _messages(conversationId)
        .orderBy('createdAt', descending: true)
        .limit(100)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();

        final timestamp = data['createdAt'];

        if (timestamp is Timestamp) {
          data['createdAt'] =
              timestamp.toDate().toIso8601String();
        }

        return ChatMessage.fromMap(doc.id, data);
      }).toList();
    });
  }

  Future<void> sendMessage({
    required String conversationId,
    required String text,
    String type = 'text',
    String? attachmentUrl,
  }) async {
    final cleanText = text.trim();

    if (cleanText.isEmpty && attachmentUrl == null) {
      return;
    }

    final conversationRef = _conversation(conversationId);
    final messageRef = _messages(conversationId).doc();

    await _db.runTransaction((transaction) async {
      final conversation = await transaction.get(conversationRef);

      if (!conversation.exists) {
        throw Exception('Conversation not found.');
      }

      final members = List<String>.from(
        conversation.data()?['memberIds'] ?? [],
      );

      if (!members.contains(currentUserId)) {
        throw Exception('You are not a member of this conversation.');
      }

      transaction.set(messageRef, {
        'conversationId': conversationId,
        'senderId': currentUserId,
        'text': cleanText,
        'type': type,
        'attachmentUrl': attachmentUrl,
        'createdAt': FieldValue.serverTimestamp(),
        'read': false,
      });

      transaction.update(conversationRef, {
        'lastMessage': cleanText.isEmpty
            ? 'Attachment'
            : cleanText,
        'lastMessageSender': currentUserId,
        'lastMessageAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> markMessagesAsRead(
    String conversationId,
  ) async {
    final snapshot = await _messages(conversationId)
        .where('senderId', isNotEqualTo: currentUserId)
        .where('read', isEqualTo: false)
        .get();

    final batch = _db.batch();

    for (final doc in snapshot.docs) {
      batch.update(doc.reference, {'read': true});
    }

    await batch.commit();
  }

  Future<void> addGroupMembers({
    required String conversationId,
    required List<String> memberIds,
  }) async {
    final ref = _conversation(conversationId);
    final snapshot = await ref.get();

    if (!snapshot.exists ||
        snapshot.data()?['type'] != 'group') {
      throw Exception('Group not found.');
    }

    if (snapshot.data()?['createdBy'] != currentUserId) {
      throw Exception('Only the group creator can add members.');
    }

    await ref.update({
      'memberIds': FieldValue.arrayUnion(memberIds),
    });
  }

  Future<void> leaveConversation(
    String conversationId,
  ) async {
    final ref = _conversation(conversationId);

    await ref.update({
      'memberIds': FieldValue.arrayRemove([currentUserId]),
    });
  }

  Future<void> deleteMessage({
    required String conversationId,
    required String messageId,
  }) async {
    final ref = _messages(conversationId).doc(messageId);
    final snapshot = await ref.get();

    if (snapshot.data()?['senderId'] != currentUserId) {
      throw Exception('You can only delete your own messages.');
    }

    await ref.delete();
  }
}


import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class MessengerService {
  MessengerService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _db = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  User get user {
    final current = _auth.currentUser;
    if (current == null) {
      throw StateError('Sign in first to use Messenger.');
    }
    return current;
  }

  CollectionReference<Map<String, dynamic>> get _profiles =>
      _db.collection('devhub_profiles');

  CollectionReference<Map<String, dynamic>> get _chats =>
      _db.collection('devhub_chats');

  String get _displayName {
    final u = user;
    if (u.displayName?.trim().isNotEmpty == true) {
      return u.displayName!.trim();
    }
    return u.email?.split('@').first ?? 'Developer';
  }

  // Register the current user without overwriting their profile photo.
  Future<void> publishProfile() async {
    final u = user;

    await _profiles.doc(u.uid).set({
      'uid': u.uid,
      'email': u.email ?? '',
      'displayName': _displayName,
      'isOnline': true,
      'lastSeen': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // Search users who have opened Messenger at least once.
  Future<List<Map<String, dynamic>>> searchUsers(
    String query,
  ) async {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return [];

    final snapshot = await _profiles.limit(200).get();

    return snapshot.docs
        .where((doc) => doc.id != user.uid)
        .map((doc) => doc.data())
        .where((data) {
          final name =
              (data['displayName'] ?? '').toString().toLowerCase();
          final email =
              (data['email'] ?? '').toString().toLowerCase();
          final uid = (data['uid'] ?? '').toString().toLowerCase();

          return name.contains(q) ||
              email.contains(q) ||
              uid == q;
        })
        .take(30)
        .toList();
  }

  // Watch all private and group conversations of current user.
  Stream<List<Map<String, dynamic>>> watchChats() {
    return _chats
        .where('memberIds', arrayContains: user.uid)
        .snapshots()
        .map((snapshot) {
      final result = snapshot.docs.map((doc) {
        return {
          'id': doc.id,
          ...doc.data(),
        };
      }).toList();

      result.sort((a, b) {
        final aDate = a['updatedAt'];
        final bDate = b['updatedAt'];

        final aMillis = aDate is Timestamp
            ? aDate.millisecondsSinceEpoch
            : 0;

        final bMillis = bDate is Timestamp
            ? bDate.millisecondsSinceEpoch
            : 0;

        return bMillis.compareTo(aMillis);
      });

      return result;
    });
  }

  // Create or open a one-to-one conversation.
  Future<String> openPrivateChat(
    Map<String, dynamic> otherUser,
  ) async {
    final otherId = (otherUser['uid'] ?? '').toString();

    if (otherId.isEmpty || otherId == user.uid) {
      throw StateError('Invalid user.');
    }

    final memberIds = [user.uid, otherId]..sort();
    final chatId = 'dm_${memberIds.join('_')}';
    final ref = _chats.doc(chatId);

    final existing = await ref.get();

    if (!existing.exists) {
      await ref.set({
        'type': 'private',
        'title': (otherUser['displayName'] ?? 'Developer').toString(),
        'memberIds': memberIds,
        'memberNames': {
          user.uid: _displayName,
          otherId:
              (otherUser['displayName'] ?? 'Developer').toString(),
        },
        'createdBy': user.uid,
        'lastMessage': '',
        'lastSenderId': '',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }

    return chatId;
  }

  // Create a group with selected users.
  Future<String> createGroup({
    required String name,
    required List<Map<String, dynamic>> members,
  }) async {
    final groupName = name.trim();

    if (groupName.isEmpty) {
      throw StateError('Enter a group name.');
    }

    final memberIds = <String>{user.uid};
    final memberNames = <String, String>{
      user.uid: _displayName,
    };

    for (final member in members) {
      final id = (member['uid'] ?? '').toString();

      if (id.isEmpty) continue;

      memberIds.add(id);
      memberNames[id] =
          (member['displayName'] ?? 'Developer').toString();
    }

    if (memberIds.length < 2) {
      throw StateError('Add at least one other member.');
    }

    final ref = _chats.doc();

    await ref.set({
      'type': 'group',
      'title': groupName,
      'memberIds': memberIds.toList(),
      'memberNames': memberNames,
      'createdBy': user.uid,
      'lastMessage': 'Group created',
      'lastSenderId': user.uid,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    return ref.id;
  }

  // Real-time messages.
  Stream<QuerySnapshot<Map<String, dynamic>>> watchMessages(
    String chatId,
  ) {
    return _chats
        .doc(chatId)
        .collection('messages')
        .orderBy('createdAt', descending: true)
        .limit(100)
        .snapshots();
  }

  // Send text, code, link, or an attachment URL.
  Future<void> sendMessage({
    required String chatId,
    required String text,
    String type = 'text',
    String? attachmentUrl,
  }) async {
    final cleanText = text.trim();

    if (cleanText.isEmpty && attachmentUrl == null) {
      return;
    }

    final chatRef = _chats.doc(chatId);
    final messageRef = chatRef.collection('messages').doc();

    await _db.runTransaction((transaction) async {
      final chat = await transaction.get(chatRef);

      if (!chat.exists) {
        throw StateError('Conversation not found.');
      }

      final members = List<String>.from(
        chat.data()?['memberIds'] ?? [],
      );

      if (!members.contains(user.uid)) {
        throw StateError('You are not a member of this chat.');
      }

      transaction.set(messageRef, {
        'senderId': user.uid,
        'senderName': _displayName,
        'text': cleanText,
        'type': type,
        'attachmentUrl': attachmentUrl,
        'createdAt': FieldValue.serverTimestamp(),
        'readBy': [user.uid],
      });

      transaction.update(chatRef, {
        'lastMessage':
            cleanText.isEmpty ? 'Attachment' : cleanText,
        'lastSenderId': user.uid,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> markMessagesAsRead(
    String chatId,
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) async {
    final batch = _db.batch();

    for (final doc in docs) {
      final data = doc.data();
      final readBy = List<String>.from(data['readBy'] ?? []);

      if (data['senderId'] != user.uid &&
          !readBy.contains(user.uid)) {
        batch.update(doc.reference, {
          'readBy': FieldValue.arrayUnion([user.uid]),
        });
      }
    }

    await batch.commit();
  }

  // Add members. Only the group creator can do this.
  Future<void> addGroupMembers({
    required String chatId,
    required List<Map<String, dynamic>> members,
  }) async {
    final ref = _chats.doc(chatId);
    final snapshot = await ref.get();

    if (!snapshot.exists ||
        snapshot.data()?['type'] != 'group') {
      throw StateError('Group not found.');
    }

    if (snapshot.data()?['createdBy'] != user.uid) {
      throw StateError('Only the group creator can add members.');
    }

    final ids = members
        .map((member) => (member['uid'] ?? '').toString())
        .where((id) => id.isNotEmpty)
        .toList();

    await ref.update({
      'memberIds': FieldValue.arrayUnion(ids),
    });
  }


  // Watch a single conversation document for live title/photo/member updates.
  Stream<DocumentSnapshot<Map<String, dynamic>>> watchChat(String chatId) {
    return _chats.doc(chatId).snapshots();
  }

  // Watch a user's public DevHub profile.
  Stream<DocumentSnapshot<Map<String, dynamic>>> watchProfile(String uid) {
    return _profiles.doc(uid).snapshots();
  }

  // Record delivery on messages received by the current user.
  Future<void> markMessagesAsDelivered(
    String chatId,
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) async {
    final batch = _db.batch();
    var hasChanges = false;

    for (final doc in docs) {
      final data = doc.data();
      final deliveredTo = List<String>.from(data['deliveredTo'] ?? const []);
      if (data['senderId'] != user.uid && !deliveredTo.contains(user.uid)) {
        batch.update(doc.reference, {
          'deliveredTo': FieldValue.arrayUnion([user.uid]),
        });
        hasChanges = true;
      }
    }

    if (hasChanges) await batch.commit();
  }

  // Only the sender may edit their own message.
  Future<void> editMessage({
    required String chatId,
    required String messageId,
    required String newText,
  }) async {
    final cleanText = newText.trim();
    if (cleanText.isEmpty) throw StateError('Message cannot be empty.');

    final chatRef = _chats.doc(chatId);
    final messageRef = chatRef.collection('messages').doc(messageId);
    await _db.runTransaction((transaction) async {
      final chatSnapshot = await transaction.get(chatRef);
      final messageSnapshot = await transaction.get(messageRef);
      if (!chatSnapshot.exists || !messageSnapshot.exists) {
        throw StateError('Message or conversation not found.');
      }
      final members = List<String>.from(chatSnapshot.data()?['memberIds'] ?? const []);
      final data = messageSnapshot.data()!;
      if (!members.contains(user.uid) || data['senderId'] != user.uid) {
        throw StateError('You can only edit your own messages.');
      }
      if (!['text', 'link'].contains(data['type'])) {
        throw StateError('This message type cannot be edited.');
      }
      transaction.update(messageRef, {
        'text': cleanText,
        'editedAt': FieldValue.serverTimestamp(),
      });
      final chatData = chatSnapshot.data()!;
      if (chatData['lastSenderId'] == user.uid &&
          chatData['lastMessage'] == data['text']) {
        transaction.update(chatRef, {
          'lastMessage': cleanText,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    });
  }

  // Only the sender may delete their own message.
  Future<void> deleteMessage({
    required String chatId,
    required String messageId,
  }) async {
    final chatRef = _chats.doc(chatId);
    final messageRef = chatRef.collection('messages').doc(messageId);
    await _db.runTransaction((transaction) async {
      final chatSnapshot = await transaction.get(chatRef);
      final messageSnapshot = await transaction.get(messageRef);
      if (!chatSnapshot.exists || !messageSnapshot.exists) {
        throw StateError('Message or conversation not found.');
      }
      final members = List<String>.from(chatSnapshot.data()?['memberIds'] ?? const []);
      final data = messageSnapshot.data()!;
      if (!members.contains(user.uid) || data['senderId'] != user.uid) {
        throw StateError('You can only delete your own messages.');
      }
      transaction.delete(messageRef);
      if (chatSnapshot.data()?['lastSenderId'] == user.uid &&
          chatSnapshot.data()?['lastMessage'] == data['text']) {
        transaction.update(chatRef, {
          'lastMessage': 'Message deleted',
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    });
  }

  // Group creator can update its display name and/or image.
  Future<void> updateGroupDetails({
    required String chatId,
    String? title,
    String? photoUrl,
  }) async {
    final ref = _chats.doc(chatId);
    final snapshot = await ref.get();
    final data = snapshot.data();
    if (!snapshot.exists || data == null || data['type'] != 'group') {
      throw StateError('Group not found.');
    }
    if (data['createdBy'] != user.uid) {
      throw StateError('Only the group creator can edit group details.');
    }

    final updates = <String, dynamic>{
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (title != null) {
      final cleanTitle = title.trim();
      if (cleanTitle.isEmpty) throw StateError('Group name cannot be empty.');
      updates['title'] = cleanTitle;
    }
    if (photoUrl != null) updates['photoUrl'] = photoUrl;
    if (updates.length == 1) return;
    await ref.update(updates);
  }

  Future<void> setOnlineStatus(bool online) async {
    final u = user;

    await _profiles.doc(u.uid).set({
      'isOnline': online,
      'lastSeen': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
  // Permanently clear all messages in this conversation for every participant.
  Future<void> clearChat(String chatId) async {
    final chatRef = _chats.doc(chatId);
    final chatSnapshot = await chatRef.get();
    if (!chatSnapshot.exists) throw StateError('Conversation not found.');
    final members = List<String>.from(chatSnapshot.data()?['memberIds'] ?? []);
    if (!members.contains(user.uid)) throw StateError('You are not a member of this chat.');

    final messages = chatRef.collection('messages');
    while (true) {
      final page = await messages.limit(450).get();
      if (page.docs.isEmpty) break;
      final batch = _db.batch();
      for (final doc in page.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
      if (page.docs.length < 450) break;
    }

    await chatRef.update({
      'lastMessage': '',
      'lastSenderId': '',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

}

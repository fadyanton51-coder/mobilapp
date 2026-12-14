
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CallService {
  final FirebaseFirestore db;
  final FirebaseAuth auth;

  CallService({
    FirebaseFirestore? firestore,
    FirebaseAuth? firebaseAuth,
  })  : db = firestore ?? FirebaseFirestore.instance,
        auth = firebaseAuth ?? FirebaseAuth.instance;

  User get user {
    final value = auth.currentUser;
    if (value == null) {
      throw StateError('Sign in first.');
    }
    return value;
  }

  CollectionReference<Map<String, dynamic>> get calls =>
      db.collection('devhub_calls');

  bool _isParticipant(
    Map<String, dynamic> data,
    String uid,
  ) {
    final participants = data['participantIds'];

    return participants is List && participants.contains(uid);
  }

  int _calculateDuration(
    Map<String, dynamic> data,
    DateTime endedAt,
  ) {
    final startedAt = data['startedAt'];

    if (startedAt is! Timestamp) {
      return 0;
    }

    final difference = endedAt.difference(startedAt.toDate()).inSeconds;

    return difference > 0 ? difference : 0;
  }

  Future<String> createCall({
    required String conversationId,
    required List<String> participants,
    required bool video,
  }) async {
    final currentUser = user;
    final ref = calls.doc();

    final participantIds = <String>{
      ...participants.where((id) => id.trim().isNotEmpty),
      currentUser.uid,
    }.toList();

    await ref.set({
      'conversationId': conversationId,
      'createdBy': currentUser.uid,
      'participantIds': participantIds,
      'type': video ? 'video' : 'audio',
      'status': 'ringing',
      'createdAt': FieldValue.serverTimestamp(),
      'startedAt': null,
      'endedAt': null,
      'durationSeconds': 0,
      'endedBy': null,
      'roomName': 'devhub_${ref.id}',
    });

    return ref.id;
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> watchCall(
    String callId,
  ) {
    return calls.doc(callId).snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchIncomingCalls() {
    return calls
        .where('participantIds', arrayContains: user.uid)
        .where('status', isEqualTo: 'ringing')
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchCallHistory({
    String? conversationId,
  }) {
    Query<Map<String, dynamic>> query = calls
        .where('participantIds', arrayContains: user.uid);

    if (conversationId != null && conversationId.isNotEmpty) {
      query = query.where('conversationId', isEqualTo: conversationId);
    }

    return query.orderBy('createdAt', descending: true).snapshots();
  }

  Future<void> acceptCall(String callId) async {
    final currentUser = user;
    final ref = calls.doc(callId);

    await db.runTransaction((transaction) async {
      final snapshot = await transaction.get(ref);

      if (!snapshot.exists) {
        throw StateError('Call not found.');
      }

      final data = snapshot.data()!;

      if (!_isParticipant(data, currentUser.uid)) {
        throw StateError('You are not a participant in this call.');
      }

      if (data['status'] != 'ringing') {
        return;
      }

      transaction.update(ref, {
        'status': 'accepted',
        'acceptedBy': currentUser.uid,
        'acceptedAt': FieldValue.serverTimestamp(),
        'startedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> rejectCall(String callId) async {
    final currentUser = user;
    final ref = calls.doc(callId);

    await db.runTransaction((transaction) async {
      final snapshot = await transaction.get(ref);

      if (!snapshot.exists) {
        return;
      }

      final data = snapshot.data()!;

      if (!_isParticipant(data, currentUser.uid)) {
        throw StateError('You are not a participant in this call.');
      }

      if (data['status'] != 'ringing') {
        return;
      }

      transaction.update(ref, {
        'status': 'rejected',
        'endedBy': currentUser.uid,
        'endedAt': FieldValue.serverTimestamp(),
        'durationSeconds': 0,
      });
    });
  }

  Future<void> endCall(String callId) async {
    final currentUser = user;
    final ref = calls.doc(callId);

    await db.runTransaction((transaction) async {
      final snapshot = await transaction.get(ref);

      if (!snapshot.exists) {
        return;
      }

      final data = snapshot.data()!;

      if (!_isParticipant(data, currentUser.uid)) {
        throw StateError('You are not a participant in this call.');
      }

      final status = data['status'];

      if (status == 'ended' ||
          status == 'rejected' ||
          status == 'missed') {
        return;
      }

      final endedAt = DateTime.now();
      final durationSeconds = _calculateDuration(data, endedAt);

      transaction.update(ref, {
        'status': 'ended',
        'endedBy': currentUser.uid,
        'endedAt': FieldValue.serverTimestamp(),
        'durationSeconds': durationSeconds,
      });
    });
  }
}

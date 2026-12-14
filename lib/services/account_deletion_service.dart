import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AccountDeletionService {
  AccountDeletionService({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  Future<void> deleteAccount({
    required String password,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw StateError('No signed-in account was found.');
    }

    final email = user.email;

    if (email == null || email.isEmpty) {
      throw StateError(
        'Email/password authentication is required.',
      );
    }

    // Reauthenticate before deleting anything.
    final credential = EmailAuthProvider.credential(
      email: email,
      password: password,
    );

    await user.reauthenticateWithCredential(credential);

    final uid = user.uid;

    // Delete private user subcollections.
    await _deleteSubcollection('users/$uid/bookmarks');
    await _deleteSubcollection('users/$uid/devices');

    // Delete personal profile and user documents.
    await _db.collection('devhub_profiles').doc(uid).delete();
    await _db.collection('users').doc(uid).delete();

    // Remove user from shared conversations.
    await _removeMembership(
      collection: 'conversations',
      field: 'memberIds',
      uid: uid,
      removeMemberName: true,
    );

    // Remove user from Messenger chats.
    await _removeMembership(
      collection: 'devhub_chats',
      field: 'memberIds',
      uid: uid,
      removeMemberName: true,
    );

    // Remove user from public and private rooms.
    await _removeMembership(
      collection: 'rooms',
      field: 'memberUids',
      uid: uid,
    );

    // Remove user from call participant lists.
    await _removeMembership(
      collection: 'devhub_calls',
      field: 'participantIds',
      uid: uid,
    );

    // Delete Authentication account last.
    await user.delete();
  }

  Future<void> _deleteSubcollection(String path) async {
    final collection = _db.collection(path);

    while (true) {
      final snapshot = await collection.limit(400).get();

      if (snapshot.docs.isEmpty) return;

      final batch = _db.batch();

      for (final doc in snapshot.docs) {
        batch.delete(doc.reference);
      }

      await batch.commit();
    }
  }

  Future<void> _removeMembership({
    required String collection,
    required String field,
    required String uid,
    bool removeMemberName = false,
  }) async {
    final reference = _db.collection(collection);

    while (true) {
      final snapshot =
          await reference.where(field, arrayContains: uid).limit(400).get();

      if (snapshot.docs.isEmpty) return;

      final batch = _db.batch();

      for (final doc in snapshot.docs) {
        final updates = <String, dynamic>{
          field: FieldValue.arrayRemove([uid]),
        };

        if (removeMemberName) {
          updates['memberNames.$uid'] = FieldValue.delete();
        }

        batch.update(doc.reference, updates);
      }

      await batch.commit();
    }
  }
}

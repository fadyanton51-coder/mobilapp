
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class PresenceService {
  final FirebaseAuth auth;
  final FirebaseFirestore db;

  PresenceService({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : auth = auth ?? FirebaseAuth.instance,
        db = firestore ?? FirebaseFirestore.instance;

  Future<void> updateStatus(bool online) async {
    final user = auth.currentUser;
    if (user == null) return;

    await db.collection('devhub_profiles').doc(user.uid).set({
      'uid': user.uid,
      'email': user.email ?? '',
      'displayName':
          user.displayName ?? user.email?.split('@').first ?? 'Developer',
      'isOnline': online,
      'lastSeen': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> watchUser(
    String uid,
  ) {
    return db.collection('devhub_profiles').doc(uid).snapshots();
  }
}

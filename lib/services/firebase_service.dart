
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

class FirebaseService {
  bool get available => Firebase.apps.isNotEmpty;

  FirebaseAuth get _auth => FirebaseAuth.instance;
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  User? get currentUser {
    if (!available) return null;

    final user = _auth.currentUser;
    if (user == null || !user.emailVerified) return null;

    return user;
  }

  Stream<User?> get authChanges {
    if (!available) return const Stream.empty();
    return _auth.authStateChanges();
  }

  Future<UserCredential> signIn(String email, String password) async {
    if (!available) {
      throw StateError('Firebase is not configured yet.');
    }

    return _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<UserCredential> signUp(
    String email,
    String password, {
    required String username,
  }) async {
    if (!available) {
      throw StateError('Firebase is not configured yet.');
    }

    final cleanUsername = username.trim().toLowerCase();

    if (!RegExp(r'^[a-z0-9_]{3,24}$').hasMatch(cleanUsername)) {
      throw ArgumentError(
        'Username must be 3-24 characters using letters, numbers or underscore.',
      );
    }

    final existingProfiles = await _db
        .collection('devhub_profiles')
        .where('username', isEqualTo: cleanUsername)
        .limit(1)
        .get();

    if (existingProfiles.docs.isNotEmpty) {
      throw StateError('This username is already taken.');
    }

    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final user = credential.user;
    if (user == null) {
      throw StateError('Could not create user.');
    }

    await user.updateDisplayName(cleanUsername);

    await _db.collection('devhub_profiles').doc(user.uid).set({
      'uid': user.uid,
      'username': cleanUsername,
      'displayName': cleanUsername,
      'email': email.trim(),
      'bio': '',
      'skills': <String>[],
      'phone': '',
      'links': <String, String>{},
      'photoUrl': '',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    await user.sendEmailVerification();
    await user.reload();

    return credential;
  }

  Future<void> resendVerificationEmail() async {
    if (!available) return;

    final user = _auth.currentUser;
    if (user == null || user.emailVerified) return;

    await user.sendEmailVerification();
  }

  Future<bool> checkEmailVerification() async {
    if (!available) return false;

    await _auth.currentUser?.reload();

    final user = _auth.currentUser;
    return user?.emailVerified ?? false;
  }

  Future<void> resetPassword(String email) async {
    if (!available) {
      throw StateError('Firebase is not configured yet.');
    }

    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  Future<void> signOut() async {
    if (!available) return;
    await _auth.signOut();
  }

  
  // Bookmarks
  CollectionReference<Map<String, dynamic>> get _bookmarks =>
      _db.collection('users').doc(_auth.currentUser!.uid)
          .collection('bookmarks');

  Stream<QuerySnapshot<Map<String, dynamic>>> watchBookmarks() {
    if (!available || _auth.currentUser == null) {
      return const Stream.empty();
    }

    return _bookmarks.orderBy('createdAt', descending: true).snapshots();
  }

  Future<List<Map<String, dynamic>>> fetchBookmarks() async {
    if (!available || _auth.currentUser == null) {
      return <Map<String, dynamic>>[];
    }

    final snapshot = await _bookmarks.get();

    return snapshot.docs.map((doc) {
      final data = doc.data();

      return <String, dynamic>{
        ...data,
        'id': data['id'] ?? doc.id,
        'type': data['type'] ?? 'repository',
      };
    }).toList();
  }

  Future<void> saveBookmark({
    required String type,
    required String id,
    required Map<String, dynamic> data,
  }) async {
    if (!available || _auth.currentUser == null) return;

    final documentId = '${type}_$id';

    await _bookmarks.doc(documentId).set({
      ...data,
      'type': type,
      'id': id,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> addBookmark(
    String repositoryId,
    Map<String, dynamic> data,
  ) async {
    if (!available || _auth.currentUser == null) return;

    await _bookmarks.doc(repositoryId).set({
      ...data,
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> removeBookmark(String repositoryId) async {
    if (!available || _auth.currentUser == null) return;
    await _bookmarks.doc(repositoryId).delete();
  }


  // Public chat
  Stream<QuerySnapshot<Map<String, dynamic>>> messages(String roomId) {
    return _db
        .collection('public_rooms')
        .doc(roomId)
        .collection('messages')
        .orderBy('createdAt')
        .snapshots();
  }

  Future<void> joinPublicLobby() async {
    if (!available || _auth.currentUser == null) return;

    final user = _auth.currentUser!;

    await _db.collection('public_rooms').doc('lobby')
        .collection('members').doc(user.uid).set({
      'uid': user.uid,
      'displayName': user.displayName ?? user.email?.split('@').first ?? 'Developer',
      'email': user.email ?? '',
      'lastSeen': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> sendMessage(String roomId, String text) async {
    if (!available || _auth.currentUser == null) return;

    final user = _auth.currentUser!;

    await _db
        .collection('public_rooms')
        .doc(roomId)
        .collection('messages')
        .add({
      'senderId': user.uid,
      'senderName': user.displayName ?? 'Developer',
      'text': text.trim(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}

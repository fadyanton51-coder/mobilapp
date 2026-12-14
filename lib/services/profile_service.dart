
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ProfileService {
  ProfileService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _db = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  User get _user {
    final current = _auth.currentUser;
    if (current == null) {
      throw StateError('Sign in first to manage your profile.');
    }
    return current;
  }

  DocumentReference<Map<String, dynamic>> get _profileRef =>
      _db.collection('devhub_profiles').doc(_user.uid);

  Future<Map<String, dynamic>?> getMyProfile() async {
    final snapshot = await _profileRef.get();
    return snapshot.exists ? snapshot.data() : null;
  }

  Stream<Map<String, dynamic>?> watchMyProfile() {
    return _profileRef.snapshots().map(
      (snapshot) => snapshot.exists ? snapshot.data() : null,
    );
  }

  Future<Map<String, dynamic>?> getDeveloperProfile(String uid) async {
    final cleanUid = uid.trim();
    if (cleanUid.isEmpty) return null;

    final snapshot =
        await _db.collection('devhub_profiles').doc(cleanUid).get();

    return snapshot.exists ? snapshot.data() : null;
  }

  Stream<Map<String, dynamic>?> watchDeveloperProfile(String uid) {
    return _db.collection('devhub_profiles').doc(uid).snapshots().map(
      (snapshot) => snapshot.exists ? snapshot.data() : null,
    );
  }

  String _normalizeLink(String value, String label) {
    var clean = value.trim();
    if (clean.isEmpty) return '';

    if (!clean.contains('://')) {
      clean = 'https://$clean';
    }

    final uri = Uri.tryParse(clean);

    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host.isEmpty ||
        !uri.host.contains('.') ||
        uri.host.contains(' ')) {
      throw ArgumentError('Please enter a valid $label URL.');
    }

    return uri.toString();
  }

  Future<void> updateProfile({
    required String displayName,
    required String username,
    required String bio,
    required List<String> skills,
    required String phone,
    required Map<String, String> links,
    String? photoUrl,
  }) async {
    final user = _user;

    final cleanUsername =
        username.trim().replaceAll('@', '').toLowerCase();

    // Username is the only required profile field.
    if (cleanUsername.length < 3 ||
        cleanUsername.length > 24 ||
        !RegExp(r'^[a-z0-9_]+$').hasMatch(cleanUsername)) {
      throw ArgumentError(
        'Username must be 3–24 characters using letters, numbers, and underscores.',
      );
    }

    final existing = await _db
        .collection('devhub_profiles')
        .where('username', isEqualTo: cleanUsername)
        .limit(2)
        .get();

    if (existing.docs.any((doc) => doc.id != user.uid)) {
      throw ArgumentError('This username is already taken.');
    }

    final cleanDisplayName = displayName.trim().isEmpty
        ? cleanUsername
        : displayName.trim();

    final cleanSkills = skills
        .map((skill) => skill.trim())
        .where((skill) => skill.isNotEmpty)
        .toSet()
        .toList();

    final cleanLinks = <String, String>{};

    for (final entry in links.entries) {
      final value = _normalizeLink(entry.value, entry.key);
      if (value.isNotEmpty) {
        cleanLinks[entry.key] = value;
      }
    }

    final cleanPhotoUrl = photoUrl?.trim();

    if (cleanPhotoUrl != null && cleanPhotoUrl.isNotEmpty) {
      final uri = Uri.tryParse(
        cleanPhotoUrl.contains('://')
            ? cleanPhotoUrl
            : 'https://$cleanPhotoUrl',
      );

      if (uri == null ||
          uri.scheme != 'https' ||
          uri.host.isEmpty) {
        throw ArgumentError('Invalid profile image URL.');
      }
    }

    await user.updateDisplayName(cleanDisplayName);

    await _profileRef.set({
      'uid': user.uid,
      'displayName': cleanDisplayName,
      'username': cleanUsername,
      'bio': bio.trim(),
      'skills': cleanSkills,
      'phone': phone.trim(),
      'links': cleanLinks,
      if (cleanPhotoUrl != null && cleanPhotoUrl.isNotEmpty)
        'photoUrl': cleanPhotoUrl,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> updatePhoto(String photoUrl) async {
    final cleanUrl = photoUrl.trim();
    final uri = Uri.tryParse(cleanUrl);

    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host.isEmpty) {
      throw ArgumentError('Invalid profile image URL.');
    }

    await _profileRef.set({
      'photoUrl': cleanUrl,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}

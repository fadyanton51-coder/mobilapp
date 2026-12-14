
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';

import '../models/project_model.dart';
import 'cloudinary_service.dart';

class ProjectService {
  ProjectService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    CloudinaryService? cloudinary,
  })  : _db = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance,
        _cloudinary = cloudinary ?? CloudinaryService();

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;
  final CloudinaryService _cloudinary;

  User get _user {
    final user = _auth.currentUser;

    if (user == null) {
      throw StateError('Sign in first to manage projects.');
    }

    return user;
  }

  CollectionReference<Map<String, dynamic>> _projectsRef(
    String uid,
  ) {
    return _db
        .collection('devhub_profiles')
        .doc(uid)
        .collection('projects');
  }

  String _validateText(
    String value, {
    required String field,
    required int maxLength,
    bool required = true,
  }) {
    final clean = value.trim();

    if (required && clean.isEmpty) {
      throw ArgumentError('$field is required.');
    }

    if (clean.length > maxLength) {
      throw ArgumentError(
        '$field must be at most $maxLength characters.',
      );
    }

    return clean;
  }

  String? _validateOptionalUrl(
    String? value, {
    required String field,
  }) {
    final clean = value?.trim() ?? '';

    if (clean.isEmpty) return null;

    final uri = Uri.tryParse(clean);

    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host.isEmpty) {
      throw ArgumentError('$field must be a valid HTTPS URL.');
    }

    return clean;
  }

  List<String> _cleanTechnologies(List<String> technologies) {
    final cleaned = technologies
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toSet()
        .toList();

    if (cleaned.length > 15) {
      throw ArgumentError('Maximum 15 technologies are allowed.');
    }

    for (final item in cleaned) {
      if (item.length > 30) {
        throw ArgumentError(
          'Each technology must be at most 30 characters.',
        );
      }
    }

    return cleaned;
  }

  Future<String> createProject({
    required String title,
    required String description,
    required List<String> technologies,
    PlatformFile? zipFile,
    XFile? coverImage,
    String? githubUrl,
    String? demoUrl,
  }) async {
    final user = _user;

    final cleanTitle = _validateText(
      title,
      field: 'Project title',
      maxLength: 80,
    );

    final cleanDescription = _validateText(
      description,
      field: 'Project description',
      maxLength: 2000,
      required: false,
    );

    final cleanTechnologies =
        _cleanTechnologies(technologies);

    final cleanGithubUrl = _validateOptionalUrl(
      githubUrl,
      field: 'GitHub URL',
    );

    final cleanDemoUrl = _validateOptionalUrl(
      demoUrl,
      field: 'Demo URL',
    );

    if (zipFile == null && cleanGithubUrl == null) {
      throw ArgumentError(
        'Add a ZIP file or a public GitHub repository URL.',
      );
    }

    String? zipUrl;
    String? coverUrl;

    if (zipFile != null) {
      zipUrl = await _cloudinary.uploadProjectZip(zipFile);
    }

    if (coverImage != null) {
      coverUrl = await _cloudinary.uploadImage(
        coverImage,
        folder: 'devhub/projects/covers/${user.uid}',
      );
    }

    final document = _projectsRef(user.uid).doc();

    final project = ProjectModel(
      id: document.id,
      ownerId: user.uid,
      title: cleanTitle,
      description: cleanDescription,
      technologies: cleanTechnologies,
      visibility: 'public',
      zipUrl: zipUrl,
      coverUrl: coverUrl,
      githubUrl: cleanGithubUrl,
      demoUrl: cleanDemoUrl,
      createdAt: DateTime.now(),
    );

    final data = project.toMap();

    await document.set(data);

    return document.id;
  }

  Stream<List<ProjectModel>> watchMyProjects() {
    final uid = _user.uid;

    return _projectsRef(uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map(
            (doc) => ProjectModel.fromMap(
              doc.id,
              doc.data(),
            ),
          )
          .toList();
    });
  }

  Stream<List<ProjectModel>> watchDeveloperProjects(
    String uid,
  ) {
    return _projectsRef(uid)
        .where('visibility', isEqualTo: 'public')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map(
            (doc) => ProjectModel.fromMap(
              doc.id,
              doc.data(),
            ),
          )
          .toList();
    });
  }

  Stream<List<ProjectModel>> watchPublicProjects() {
    return _db
        .collectionGroup('projects')
        .where('visibility', isEqualTo: 'public')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map(
            (doc) => ProjectModel.fromMap(
              doc.id,
              doc.data(),
            ),
          )
          .toList();
    });
  }

  Future<void> updateProject({
    required String projectId,
    required String title,
    required String description,
    required List<String> technologies,
    String? githubUrl,
    String? demoUrl,
    XFile? newCoverImage,
  }) async {
    final user = _user;

    final ref = _projectsRef(user.uid).doc(projectId);
    final existing = await ref.get();

    if (!existing.exists) {
      throw StateError('Project not found.');
    }

    final data = existing.data()!;

    if (data['ownerId'] != user.uid) {
      throw StateError('You cannot edit this project.');
    }

    String? coverUrl;

    if (newCoverImage != null) {
      coverUrl = await _cloudinary.uploadImage(
        newCoverImage,
        folder: 'devhub/projects/covers/${user.uid}',
      );
    }

    await ref.update({
      'title': _validateText(
        title,
        field: 'Project title',
        maxLength: 80,
      ),
      'description': _validateText(
        description,
        field: 'Project description',
        maxLength: 2000,
        required: false,
      ),
      'technologies': _cleanTechnologies(technologies),
      'githubUrl': _validateOptionalUrl(
        githubUrl,
        field: 'GitHub URL',
      ),
      'demoUrl': _validateOptionalUrl(
        demoUrl,
        field: 'Demo URL',
      ),
      if (coverUrl != null) 'coverUrl': coverUrl,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteProject(String projectId) async {
    final user = _user;

    final ref = _projectsRef(user.uid).doc(projectId);
    final snapshot = await ref.get();

    if (!snapshot.exists) return;

    if (snapshot.data()?['ownerId'] != user.uid) {
      throw StateError('You cannot delete this project.');
    }

    await ref.delete();
  }
}

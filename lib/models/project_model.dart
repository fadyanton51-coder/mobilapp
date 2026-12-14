import 'package:cloud_firestore/cloud_firestore.dart';

class ProjectModel {
  const ProjectModel({
    required this.id,
    required this.ownerId,
    required this.title,
    required this.description,
    required this.technologies,
    required this.visibility,
    required this.createdAt,
    this.zipUrl,
    this.coverUrl,
    this.githubUrl,
    this.demoUrl,
  });

  final String id;
  final String ownerId;
  final String title;
  final String description;
  final List<String> technologies;
  final String visibility;
  final String? zipUrl;
  final String? coverUrl;
  final String? githubUrl;
  final String? demoUrl;
  final DateTime? createdAt;

  bool get isPublic => visibility == 'public';

  factory ProjectModel.fromMap(
    String id,
    Map<String, dynamic> data,
  ) {
    return ProjectModel(
      id: id,
      ownerId: data['ownerId'] as String? ?? '',
      title: data['title'] as String? ?? '',
      description: data['description'] as String? ?? '',
      technologies: (data['technologies'] as List<dynamic>? ?? [])
          .whereType<String>()
          .toList(),
      visibility: data['visibility'] as String? ?? 'public',
      zipUrl: data['zipUrl'] as String?,
      coverUrl: data['coverUrl'] as String?,
      githubUrl: data['githubUrl'] as String?,
      demoUrl: data['demoUrl'] as String?,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'ownerId': ownerId,
      'title': title,
      'description': description,
      'technologies': technologies,
      'visibility': visibility,
      'zipUrl': zipUrl,
      'coverUrl': coverUrl,
      'githubUrl': githubUrl,
      'demoUrl': demoUrl,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}

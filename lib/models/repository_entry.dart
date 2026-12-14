class RepositoryEntry {
  final String name;
  final String path;
  final String type;
  final String sha;
  final int size;

  const RepositoryEntry({
    required this.name,
    required this.path,
    required this.type,
    required this.sha,
    required this.size,
  });

  bool get isDirectory => type == 'tree';
  bool get isFile => type == 'blob';

  factory RepositoryEntry.fromJson(Map<String, dynamic> json) {
    final path = '${json['path'] ?? ''}';
    final segments = path.split('/');

    return RepositoryEntry(
      name: segments.isEmpty ? path : segments.last,
      path: path,
      type: '${json['type'] ?? ''}',
      sha: '${json['sha'] ?? ''}',
      size: (json['size'] as num?)?.toInt() ?? 0,
    );
  }
}
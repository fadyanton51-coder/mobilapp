class RepositoryDetails {
  final int id;
  final String name;
  final String fullName;
  final String description;
  final String htmlUrl;
  final String defaultBranch;
  final String language;
  final int stars;
  final int forks;
  final int openIssues;
  final int watchers;
  final int size;
  final String updatedAt;
  final String createdAt;
  final String ownerLogin;
  final String ownerAvatar;

  const RepositoryDetails({
    required this.id,
    required this.name,
    required this.fullName,
    required this.description,
    required this.htmlUrl,
    required this.defaultBranch,
    required this.language,
    required this.stars,
    required this.forks,
    required this.openIssues,
    required this.watchers,
    required this.size,
    required this.updatedAt,
    required this.createdAt,
    required this.ownerLogin,
    required this.ownerAvatar,
  });

  factory RepositoryDetails.fromJson(Map<String, dynamic> json) {
    final owner = json['owner'] is Map
        ? Map<String, dynamic>.from(json['owner'])
        : <String, dynamic>{};

    return RepositoryDetails(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: '${json['name'] ?? ''}',
      fullName: '${json['full_name'] ?? ''}',
      description: '${json['description'] ?? ''}',
      htmlUrl: '${json['html_url'] ?? ''}',
      defaultBranch: '${json['default_branch'] ?? 'main'}',
      language: '${json['language'] ?? 'Unknown'}',
      stars: (json['stargazers_count'] as num?)?.toInt() ?? 0,
      forks: (json['forks_count'] as num?)?.toInt() ?? 0,
      openIssues: (json['open_issues_count'] as num?)?.toInt() ?? 0,
      watchers: (json['watchers_count'] as num?)?.toInt() ?? 0,
      size: (json['size'] as num?)?.toInt() ?? 0,
      updatedAt: '${json['updated_at'] ?? ''}',
      createdAt: '${json['created_at'] ?? ''}',
      ownerLogin: '${owner['login'] ?? ''}',
      ownerAvatar: '${owner['avatar_url'] ?? ''}',
    );
  }
}
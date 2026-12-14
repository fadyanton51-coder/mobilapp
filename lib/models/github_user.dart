class GithubUser {
  final String login, avatarUrl, name, bio, htmlUrl, location;
  final int followers, following, publicRepos, publicGists;
  const GithubUser({required this.login, required this.avatarUrl, required this.name, required this.bio, required this.htmlUrl, required this.location, required this.followers, required this.following, required this.publicRepos, required this.publicGists});
  Map<String,dynamic> toJson() => {'login':login,'avatar_url':avatarUrl,'name':name,'bio':bio,'html_url':htmlUrl,'location':location,'followers':followers,'following':following,'public_repos':publicRepos,'public_gists':publicGists};
  factory GithubUser.fromJson(Map<String, dynamic> j) => GithubUser(
    login: j['login'] ?? '', avatarUrl: j['avatar_url'] ?? '', name: j['name'] ?? j['login'] ?? '',
    bio: j['bio'] ?? '', htmlUrl: j['html_url'] ?? '', location: j['location'] ?? '',
    followers: j['followers'] ?? 0, following: j['following'] ?? 0,
    publicRepos: j['public_repos'] ?? 0, publicGists: j['public_gists'] ?? 0,
  );
}

class GithubRepo {
  final int id, stars, forks;
  final String name, description, language, htmlUrl;
  const GithubRepo({required this.id, required this.name, required this.description, required this.language, required this.stars, required this.forks, required this.htmlUrl});
  Map<String,dynamic> toJson() => {'id':id,'name':name,'description':description,'language':language,'stargazers_count':stars,'forks_count':forks,'html_url':htmlUrl};
  factory GithubRepo.fromJson(Map<String, dynamic> j) => GithubRepo(
    id: j['id'] ?? 0, name: j['name'] ?? '', description: j['description'] ?? '',
    language: j['language'] ?? 'Unknown', stars: j['stargazers_count'] ?? 0,
    forks: j['forks_count'] ?? 0, htmlUrl: j['html_url'] ?? '',
  );
}

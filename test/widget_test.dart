import 'package:flutter_test/flutter_test.dart';
import 'package:github_devhub/models/github_user.dart';

void main() {
  test('GithubUser parses API JSON safely', () {
    final user = GithubUser.fromJson({'login':'octocat','avatar_url':'https://example.com/a.png','followers':42,'following':7,'public_repos':12});
    expect(user.login, 'octocat');
    expect(user.followers, 42);
    expect(user.publicRepos, 12);
  });
  test('GithubRepo parses repository metrics', () {
    final repo = GithubRepo.fromJson({'id':1,'name':'hello','stargazers_count':9,'forks_count':2,'language':'Dart'});
    expect(repo.name, 'hello');
    expect(repo.stars, 9);
    expect(repo.language, 'Dart');
  });
}

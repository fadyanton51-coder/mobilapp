import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/github_user.dart';
import '../models/repository_details.dart';
import '../models/repository_entry.dart';

class GithubException implements Exception {
  final String message;

  const GithubException(this.message);

  @override
  String toString() => message;
}

class GithubService {
  static const String _baseUrl = 'https://api.github.com';

  final http.Client _client;

  GithubService({http.Client? client})
      : _client = client ?? http.Client();

  Map<String, String> get _headers => {
        'Accept': 'application/vnd.github+json',
        'X-GitHub-Api-Version': '2022-11-28',
        'User-Agent': 'GitHub-DevHub-App',
      };

  Future<dynamic> _get(String path) async {
    final uri = Uri.parse('$_baseUrl$path');

    try {
      final response = await _client
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 20));

      if (response.statusCode == 404) {
        throw const GithubException(
          'The requested GitHub resource was not found.',
        );
      }

      if (response.statusCode == 403 || response.statusCode == 429) {
        throw const GithubException(
          'GitHub API rate limit reached. Please try again later.',
        );
      }

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw GithubException(
          'GitHub returned an error (${response.statusCode}).',
        );
      }

      return jsonDecode(utf8.decode(response.bodyBytes));
    } on GithubException {
      rethrow;
    } catch (error) {
      if (error.toString().contains('TimeoutException')) {
        throw const GithubException(
          'Connection timed out. Please try again.',
        );
      }

      throw const GithubException(
        'Unable to connect to GitHub. Check your internet connection.',
      );
    }
  }

  Future<GithubUser> getUser(String username) async {
    final data = await _get('/users/${Uri.encodeComponent(username)}');

    if (data is! Map<String, dynamic>) {
      throw const GithubException('Invalid GitHub user response.');
    }

    return GithubUser.fromJson(data);
  }

  Future<List<GithubRepo>> getRepos(String username) async {
    final data = await _get(
      '/users/${Uri.encodeComponent(username)}/repos'
      '?per_page=100&sort=updated',
    );

    if (data is! List) {
      throw const GithubException('Invalid repositories response.');
    }

    return data
        .whereType<Map<String, dynamic>>()
        .map(GithubRepo.fromJson)
        .toList();
  }

  Future<RepositoryDetails> getRepository(
    String owner,
    String repository,
  ) async {
    final data = await _get(
      '/repos/${Uri.encodeComponent(owner)}/${Uri.encodeComponent(repository)}',
    );

    if (data is! Map<String, dynamic>) {
      throw const GithubException('Invalid repository response.');
    }

    return RepositoryDetails.fromJson(data);
  }

  Future<List<RepositoryEntry>> getRepositoryTree(
    String owner,
    String repository,
    String branch,
  ) async {
    final encodedBranch = Uri.encodeComponent(branch);

    final data = await _get(
      '/repos/${Uri.encodeComponent(owner)}'
      '/${Uri.encodeComponent(repository)}'
      '/git/trees/$encodedBranch?recursive=1',
    );

    if (data is! Map<String, dynamic>) {
      throw const GithubException('Invalid repository tree.');
    }

    if (data['truncated'] == true) {
      // GitHub may truncate very large repository trees.
    }

    final tree = data['tree'];

    if (tree is! List) {
      throw const GithubException('Repository files are unavailable.');
    }

    return tree
        .whereType<Map<String, dynamic>>()
        .map(RepositoryEntry.fromJson)
        .toList();
  }

  Future<String> getFileContent(
    String owner,
    String repository,
    String path,
    String branch,
  ) async {
    final encodedPath = path
        .split('/')
        .map(Uri.encodeComponent)
        .join('/');

    final data = await _get(
      '/repos/${Uri.encodeComponent(owner)}'
      '/${Uri.encodeComponent(repository)}'
      '/contents/$encodedPath?ref=${Uri.encodeComponent(branch)}',
    );

    if (data is! Map<String, dynamic>) {
      throw const GithubException('Invalid file response.');
    }

    if (data['encoding'] != 'base64' || data['content'] == null) {
      throw const GithubException(
        'This file cannot be displayed as text.',
      );
    }

    try {
      final encoded = '${data['content']}'.replaceAll('\n', '');
      final bytes = base64Decode(encoded);
      return utf8.decode(bytes, allowMalformed: true);
    } catch (_) {
      throw const GithubException('Unable to decode this file.');
    }
  }

  void dispose() {
    _client.close();
  }
}
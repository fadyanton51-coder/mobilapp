
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import '../models/github_user.dart';

class AiService {
  static const String _endpoint =
      'https://devhub-ai-api.fadyanton53.workers.dev/analyze';

  final http.Client _client;

  AiService({http.Client? client}) : _client = client ?? http.Client();

  Future<Map<String, dynamic>> analyzeDeveloper({
    required GithubUser user,
    required List<GithubRepo> repositories,
  }) async {
    final firebaseUser = FirebaseAuth.instance.currentUser;

    if (firebaseUser == null) {
      throw AiException(
        'You must be signed in to use AI Developer Analysis.',
      );
    }

    final idToken = await firebaseUser.getIdToken();

    if (idToken == null || idToken.isEmpty) {
      throw AiException(
        'Could not verify your account. Please sign in again.',
      );
    }

    final payload = {
      'user': user.toJson(),
      'repositories': repositories.map((repo) => repo.toJson()).toList(),
    };

    final response = await _client
        .post(
          Uri.parse(_endpoint),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $idToken',
          },
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 90));

    Map<String, dynamic> responseData;

    try {
      final decoded = jsonDecode(response.body);

      if (decoded is! Map) {
        throw const FormatException('Invalid response format.');
      }

      responseData = Map<String, dynamic>.from(decoded);
    } on FormatException {
      throw AiException(
        'The AI server returned an invalid response. Please try again.',
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = responseData['error']?.toString();

      throw AiException(
        message != null && message.isNotEmpty
            ? message
            : 'AI request failed (${response.statusCode}).',
      );
    }

    if (responseData['success'] != true ||
        responseData['analysis'] is! Map) {
      throw AiException(
        responseData['error']?.toString() ??
            'The AI response did not contain a valid analysis.',
      );
    }

    return Map<String, dynamic>.from(responseData['analysis'] as Map);
  }

  void dispose() {
    _client.close();
  }
}

class AiException implements Exception {
  final String message;

  const AiException(this.message);

  @override
  String toString() => message;
}


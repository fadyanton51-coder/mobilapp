
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/github_user.dart';
import '../services/firebase_service.dart';
import '../services/github_service.dart';
import '../services/messenger_service.dart';

class AppProvider extends ChangeNotifier {
  final github = GithubService();
  final firebase = FirebaseService();

  bool isDark = true;
  bool isLoading = false;
  bool isOfflineCache = false;
  bool _bookmarksLoaded = false;
  bool _syncingBookmarks = false;
  bool _syncingUserData = false;

  String languageCode = 'en';
  String? error;

  GithubUser? selectedUser;
  GithubUser? compareUser;
  List<GithubRepo> repos = [];

  final List<String> recentSearches = [];
  final List<Map<String, dynamic>> saved = [];

  StreamSubscription<dynamic>? _authSubscription;

  AppProvider() {
    if (firebase.available) {
      _authSubscription = firebase.authChanges.listen((user) {
        // Sync cloud data only after email verification.
        if (user != null && user.emailVerified) {
          _syncUserData();
        }
      });
    }
  }

  Future<void> _syncUserData() async {
    if (_syncingUserData || firebase.currentUser == null) return;

    _syncingUserData = true;

    try {
      await MessengerService().publishProfile();
      debugPrint('Developer profile synced successfully.');
    } catch (exception) {
      debugPrint('Developer profile sync failed: $exception');
    }

    try {
      await syncBookmarksFromCloud();
    } catch (exception) {
      debugPrint('User data sync failed: $exception');
    } finally {
      _syncingUserData = false;
    }
  }

  Future<void> search(String username) async {
    final query = username.trim();

    if (query.isEmpty) {
      error = 'Enter a GitHub username';
      notifyListeners();
      return;
    }

    isLoading = true;
    error = null;
    notifyListeners();

    try {
      selectedUser = await github.getUser(query);
      repos = await github.getRepos(query);
      isOfflineCache = false;

      final cache = await SharedPreferences.getInstance();

      await cache.setString(
        'cachedProfile_$query',
        jsonEncode({
          'user': selectedUser!.toJson(),
          'repos': repos.map((repo) => repo.toJson()).toList(),
        }),
      );

      recentSearches.remove(query);
      recentSearches.insert(0, query);

      if (recentSearches.length > 8) {
        recentSearches.removeLast();
      }
    } on GithubException catch (exception) {
      error = exception.message;
      await _restoreCache(query);
    } on Exception catch (exception) {
      error = exception.toString().contains('TimeoutException')
          ? 'Request timed out. Retry.'
          : 'Network error. Check your connection and retry.';

      await _restoreCache(query);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _restoreCache(String username) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('cachedProfile_$username');

      if (raw == null) return;

      final data = jsonDecode(raw) as Map<String, dynamic>;

      selectedUser = GithubUser.fromJson(
        data['user'] as Map<String, dynamic>,
      );

      repos = (data['repos'] as List)
          .map(
            (item) => GithubRepo.fromJson(
              item as Map<String, dynamic>,
            ),
          )
          .toList();

      isOfflineCache = true;
      error = 'Offline mode: showing your last cached profile.';
    } catch (_) {
      // Keep the original request error.
    }
  }

  Future<void> loadBookmarks() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      isDark = prefs.getBool('isDark') ?? true;
      languageCode = prefs.getString('languageCode') ?? 'en';

      final rawSaved = prefs.getString('savedItems');

      if (rawSaved != null) {
        final decoded = jsonDecode(rawSaved) as List;

        saved
          ..clear()
          ..addAll(
            decoded.map(
              (item) => Map<String, dynamic>.from(item as Map),
            ),
          );
      } else {
        saved
          ..clear()
          ..addAll(
            (prefs.getStringList('localBookmarks') ?? []).map(
              (login) => <String, dynamic>{
                'type': 'developer',
                'id': login,
                'login': login,
              },
            ),
          );
      }

      _bookmarksLoaded = true;
      notifyListeners();

      if (firebase.currentUser != null) {
        await syncBookmarksFromCloud();
      }
    } catch (exception) {
      debugPrint('Could not load saved items: $exception');
    }
  }

  Future<void> syncBookmarksFromCloud() async {
    if (_syncingBookmarks || firebase.currentUser == null) return;

    _syncingBookmarks = true;

    try {
      if (!_bookmarksLoaded) {
        final prefs = await SharedPreferences.getInstance();
        final raw = prefs.getString('savedItems');

        if (raw != null) {
          final decoded = jsonDecode(raw) as List;

          saved
            ..clear()
            ..addAll(
              decoded.map(
                (item) => Map<String, dynamic>.from(item as Map),
              ),
            );
        }

        _bookmarksLoaded = true;
      }

      final cloudItems = await firebase.fetchBookmarks();
      final merged = <String, Map<String, dynamic>>{};

      for (final item in cloudItems) {
        final key = _bookmarkKey(item);
        if (key != null) merged[key] = item;
      }

      for (final item in saved) {
        final key = _bookmarkKey(item);
        if (key != null) merged[key] = item;
      }

      saved
        ..clear()
        ..addAll(merged.values);

      await _persist();

      for (final item in saved) {
        final type = '${item['type'] ?? ''}';
        final id = _itemId(item);

        if (id.isEmpty ||
            (type != 'developer' && type != 'repository')) {
          continue;
        }

        await firebase.saveBookmark(
          type: type,
          id: id,
          data: item,
        );
      }

      notifyListeners();
    } catch (exception) {
      debugPrint('Bookmark cloud sync skipped: $exception');
    } finally {
      _syncingBookmarks = false;
    }
  }

  String _itemId(Map<String, dynamic> item) {
    final id = item['id'] ?? item['login'];
    return id?.toString() ?? '';
  }

  String? _bookmarkKey(Map<String, dynamic> item) {
    final type = '${item['type'] ?? ''}';
    final id = _itemId(item);

    if (id.isEmpty ||
        (type != 'developer' && type != 'repository')) {
      return null;
    }

    return '$type:$id';
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(
      'savedItems',
      jsonEncode(saved),
    );

    await prefs.setStringList(
      'localBookmarks',
      saved
          .where((item) => item['type'] == 'developer')
          .map(
            (item) => '${item['login'] ?? item['id']}',
          )
          .toList(),
    );
  }

  Future<void> toggleTheme() async {
    isDark = !isDark;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isDark', isDark);
  }

  Future<void> toggleLanguage() async {
    languageCode = languageCode == 'en' ? 'ar' : 'en';
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('languageCode', languageCode);
  }

  Future<void> bookmarkUser(GithubUser user) async {
    if (!_bookmarksLoaded) {
      await loadBookmarks();
    }

    final exists = isBookmarked(user.login);

    if (exists) {
      saved.removeWhere(
        (item) =>
            item['type'] == 'developer' &&
            '${item['login'] ?? item['id']}' == user.login,
      );
    } else {
      saved.add({
        'type': 'developer',
        'id': user.login,
        'login': user.login,
        'name': user.name,
        'avatar_url': user.avatarUrl,
        'html_url': user.htmlUrl,
      });
    }

    notifyListeners();

    try {
      await _persist();
    } catch (exception) {
      debugPrint(
        'Could not persist developer bookmark: $exception',
      );
    }

    try {
      if (exists) {
        await firebase.removeBookmark(
          'developer_${user.login}',
        );
      } else {
        await firebase.saveBookmark(
          type: 'developer',
          id: user.login,
          data: {
            'login': user.login,
            'name': user.name,
            'avatar_url': user.avatarUrl,
            'html_url': user.htmlUrl,
          },
        );
      }
    } catch (exception) {
      debugPrint(
        'Developer bookmark cloud update skipped: $exception',
      );
    }

    notifyListeners();
  }

  Future<void> bookmarkRepo(
    GithubRepo repo, {
    String? ownerLogin,
  }) async {
    if (!_bookmarksLoaded) {
      await loadBookmarks();
    }

    final id = repo.id.toString();
    final exists = isRepoBookmarked(repo.id);

    if (exists) {
      saved.removeWhere(
        (item) =>
            item['type'] == 'repository' &&
            '${item['id']}' == id,
      );
    } else {
      saved.add({
        'type': 'repository',
        'id': id,
        'name': repo.name,
        'owner_login': ownerLogin ?? selectedUser?.login ?? '',
        'description': repo.description,
        'language': repo.language,
        'stars': repo.stars,
        'html_url': repo.htmlUrl,
      });
    }

    notifyListeners();

    try {
      await _persist();
    } catch (exception) {
      debugPrint(
        'Could not persist repository bookmark: $exception',
      );
    }

    try {
      if (exists) {
        await firebase.removeBookmark('repository_$id');
      } else {
        await firebase.saveBookmark(
          type: 'repository',
          id: id,
          data: {
            'name': repo.name,
            'owner_login': ownerLogin ?? selectedUser?.login ?? '',
            'description': repo.description,
            'language': repo.language,
            'stars': repo.stars,
            'html_url': repo.htmlUrl,
          },
        );
      }
    } catch (exception) {
      debugPrint(
        'Repository bookmark cloud update skipped: $exception',
      );
    }

    notifyListeners();
  }

  bool isBookmarked(String login) {
    return saved.any(
      (item) =>
          item['type'] == 'developer' &&
          '${item['login'] ?? item['id']}' == login,
    );
  }

  bool isRepoBookmarked(int id) {
    return saved.any(
      (item) =>
          item['type'] == 'repository' &&
          '${item['id']}' == id.toString(),
    );
  }

  Future<void> removeLocalBookmark(String login) async {
    saved.removeWhere(
      (item) =>
          item['type'] == 'developer' &&
          '${item['login'] ?? item['id']}' == login,
    );

    notifyListeners();

    try {
      await _persist();
      await firebase.removeBookmark('developer_$login');
    } catch (exception) {
      debugPrint(
        'Could not remove developer bookmark: $exception',
      );
    }

    notifyListeners();
  }

  Future<void> removeSavedItem(String id, String type) async {
    saved.removeWhere(
      (item) =>
          item['type'] == type &&
          _itemId(item) == id,
    );

    notifyListeners();

    try {
      await _persist();
      await firebase.removeBookmark('${type}_$id');
    } catch (exception) {
      debugPrint(
        'Could not remove saved item: $exception',
      );
    }

    notifyListeners();
  }

  Future<void> setCompareUser(String username) async {
    try {
      compareUser = await github.getUser(username);
    } catch (_) {
      compareUser = null;
    }

    notifyListeners();
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }
}


import 'package:flutter/material.dart';

import '../models/github_user.dart';
import '../services/github_service.dart';
import '../theme/devhub_theme.dart';
import '../widgets/neon_card.dart';

class CompareScreen extends StatefulWidget {
  const CompareScreen({super.key});

  @override
  State<CompareScreen> createState() => _CompareScreenState();
}

class _CompareScreenState extends State<CompareScreen> {
  final _firstController = TextEditingController(text: 'torvalds');
  final _secondController = TextEditingController(text: 'octocat');

  final GithubService _github = GithubService();

  bool _loading = false;
  String? _error;

  GithubUser? _firstUser;
  GithubUser? _secondUser;

  List<GithubRepo> _firstRepos = [];
  List<GithubRepo> _secondRepos = [];

  @override
  void dispose() {
    _firstController.dispose();
    _secondController.dispose();
    _github.dispose();
    super.dispose();
  }

  Future<void> _compare() async {
    final firstLogin = _firstController.text.trim();
    final secondLogin = _secondController.text.trim();

    if (firstLogin.isEmpty || secondLogin.isEmpty) {
      setState(() => _error = 'Enter both GitHub usernames.');
      return;
    }

    if (firstLogin.toLowerCase() == secondLogin.toLowerCase()) {
      setState(() => _error = 'Enter two different usernames.');
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _loading = true;
      _error = null;
      _firstUser = null;
      _secondUser = null;
    });

    try {
      final results = await Future.wait([
        _github.getUser(firstLogin),
        _github.getRepos(firstLogin),
        _github.getUser(secondLogin),
        _github.getRepos(secondLogin),
      ]);

      if (!mounted) return;

      setState(() {
        _firstUser = results[0] as GithubUser;
        _firstRepos = results[1] as List<GithubRepo>;
        _secondUser = results[2] as GithubUser;
        _secondRepos = results[3] as List<GithubRepo>;
        _loading = false;
      });
    } on GithubException catch (e) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = 'Something went wrong. Please try again.';
      });
    }
  }

  int _stars(List<GithubRepo> repos) =>
      repos.fold(0, (sum, repo) => sum + repo.stars);

  int _forks(List<GithubRepo> repos) =>
      repos.fold(0, (sum, repo) => sum + repo.forks);

  String _winner(int a, int b) {
    if (a > b) return 'First developer';
    if (b > a) return 'Second developer';
    return 'Tie';
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'DEVHUB • HEAD TO HEAD',
          style: TextStyle(
            color: DevHubColors.cyan,
            letterSpacing: 2,
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Compare developers',
          style: TextStyle(fontSize: 27, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        const Text(
          'Compare GitHub profiles and repository performance.',
          style: TextStyle(color: DevHubColors.muted),
        ),
        const SizedBox(height: 20),

        NeonCard(
          glow: DevHubColors.burgundy,
          child: Column(
            children: [
              TextField(
                controller: _firstController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'First developer',
                  prefixIcon: Icon(Icons.person_outline),
                  hintText: 'GitHub username',
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _secondController,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _compare(),
                decoration: const InputDecoration(
                  labelText: 'Second developer',
                  prefixIcon: Icon(Icons.person_outline),
                  hintText: 'GitHub username',
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _loading ? null : _compare,
                  icon: _loading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.compare_arrows),
                  label: Text(_loading ? 'Comparing...' : 'Compare now'),
                ),
              ),
            ],
          ),
        ),

        if (_error != null) ...[
          const SizedBox(height: 14),
          NeonCard(
            glow: DevHubColors.burgundy,
            child: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.redAccent),
                const SizedBox(width: 10),
                Expanded(child: Text(_error!)),
              ],
            ),
          ),
        ],

        if (_firstUser != null && _secondUser != null) ...[
          const SizedBox(height: 24),
          _profileCards(),
          const SizedBox(height: 20),
          const Text(
            'PERFORMANCE COMPARISON',
            style: TextStyle(
              color: DevHubColors.cyan,
              fontSize: 11,
              letterSpacing: 1.7,
            ),
          ),
          const SizedBox(height: 12),
          _comparisonCard(),
          const SizedBox(height: 20),
          const Text(
            'REPOSITORY HIGHLIGHTS',
            style: TextStyle(
              color: DevHubColors.cyan,
              fontSize: 11,
              letterSpacing: 1.7,
            ),
          ),
          const SizedBox(height: 12),
          _repositoryHighlights(_firstUser!, _firstRepos),
          const SizedBox(height: 12),
          _repositoryHighlights(_secondUser!, _secondRepos),
        ],
      ],
    );
  }

  Widget _profileCards() {
    return Row(
      children: [
        Expanded(child: _profileCard(_firstUser!)),
        const SizedBox(width: 10),
        Expanded(child: _profileCard(_secondUser!)),
      ],
    );
  }

  Widget _profileCard(GithubUser user) {
    return NeonCard(
      child: Column(
        children: [
          CircleAvatar(
            radius: 32,
            backgroundColor: DevHubColors.panel,
            backgroundImage: user.avatarUrl.isNotEmpty
                ? NetworkImage(user.avatarUrl)
                : null,
            child: user.avatarUrl.isEmpty
                ? const Icon(Icons.person, size: 30)
                : null,
          ),
          const SizedBox(height: 10),
          Text(
            '@${user.login}',
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 5),
          Text(
            user.name.isEmpty ? user.login : user.name,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: DevHubColors.muted,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _comparisonCard() {
    final first = _firstUser!;
    final second = _secondUser!;

    final metrics = [
      ('Followers', first.followers, second.followers),
      ('Following', first.following, second.following),
      ('Public repos', first.publicRepos, second.publicRepos),
      ('Fetched repo stars', _stars(_firstRepos), _stars(_secondRepos)),
      ('Fetched repo forks', _forks(_firstRepos), _forks(_secondRepos)),
      ('Public gists', first.publicGists, second.publicGists),
    ];

    return NeonCard(
      glow: DevHubColors.cyan,
      child: Column(
        children: [
          Row(
            children: const [
              Expanded(child: Text('FIRST', textAlign: TextAlign.center)),
              Expanded(
                flex: 2,
                child: Text(
                  'METRIC',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: DevHubColors.cyan),
                ),
              ),
              Expanded(child: Text('SECOND', textAlign: TextAlign.center)),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(color: DevHubColors.muted),
          ...metrics.map(
            (metric) => _metricRow(
              metric.$1,
              metric.$2,
              metric.$3,
            ),
          ),
          const Divider(color: DevHubColors.muted),
          const SizedBox(height: 10),
          Text(
            'More followers: ${_winner(first.followers, second.followers)}',
            style: const TextStyle(
              color: DevHubColors.cyan,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'More fetched stars: ${_winner(_stars(_firstRepos), _stars(_secondRepos))}',
            style: const TextStyle(
              color: DevHubColors.cyan,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _metricRow(String title, int first, int second) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 11),
      child: Row(
        children: [
          Expanded(
            child: Text(
              first.toString(),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: first > second ? DevHubColors.cyan : null,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: DevHubColors.muted,
                fontSize: 12,
              ),
            ),
          ),
          Expanded(
            child: Text(
              second.toString(),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: second > first ? DevHubColors.cyan : null,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _repositoryHighlights(
    GithubUser user,
    List<GithubRepo> repos,
  ) {
    final sorted = [...repos]
      ..sort((a, b) => b.stars.compareTo(a.stars));

    final top = sorted.take(3).toList();

    return NeonCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '@${user.login} repositories',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 12),
          if (top.isEmpty)
            const Text(
              'No public repositories were returned by GitHub.',
              style: TextStyle(color: DevHubColors.muted),
            ),
          ...top.map(
            (repo) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  const Icon(
                    Icons.folder_outlined,
                    color: DevHubColors.cyan,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          repo.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          repo.language.isEmpty
                              ? 'Language unknown'
                              : repo.language,
                          style: const TextStyle(
                            color: DevHubColors.muted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.star, size: 15, color: Colors.amber),
                  const SizedBox(width: 4),
                  Text('${repo.stars}'),
                ],
              ),
            ),
          ),
          Text(
            '${repos.length} repositories fetched for this comparison',
            style: const TextStyle(
              color: DevHubColors.muted,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

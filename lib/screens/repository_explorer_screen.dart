import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/github_user.dart';
import '../providers/app_provider.dart';
import '../services/github_service.dart';
import '../theme/devhub_theme.dart';
import '../widgets/neon_card.dart';
import 'repository_detail_screen.dart';

class RepositoryExplorerScreen extends StatefulWidget {
  const RepositoryExplorerScreen({super.key});

  @override
  State<RepositoryExplorerScreen> createState() =>
      _RepositoryExplorerScreenState();
}

class _RepositoryExplorerScreenState
    extends State<RepositoryExplorerScreen> {
  final TextEditingController _controller = TextEditingController();

  final GithubService _github = GithubService();

  List<GithubRepo> _repositories = [];
  bool _loading = false;
  String? _error;
  String _owner = '';

  @override
  void dispose() {
    _controller.dispose();
    _github.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final username = _controller.text.trim();

    if (username.isEmpty) return;

    FocusScope.of(context).unfocus();

    setState(() {
      _loading = true;
      _error = null;
      _repositories = [];
      _owner = username;
    });

    try {
      final repositories = await _github.getRepos(username);

      if (!mounted) return;

      setState(() {
        _repositories = repositories;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  void _openRepository(GithubRepo repository) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RepositoryDetailScreen(
          github: _github,
          owner: _owner,
          repository: repository.name,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final isArabic = app.languageCode == 'ar';

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 28),
      children: [
        const Text(
          'DEVHUB / EXPLORE',
          style: TextStyle(
            color: DevHubColors.blue,
            letterSpacing: 2,
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          isArabic ? 'استكشف المستودعات' : 'Repository Explorer',
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          isArabic
              ? 'اكتشف المشاريع وافتح ملفات الكود مباشرة.'
              : 'Discover projects and browse their source code.',
          style: const TextStyle(
            color: DevHubColors.muted,
          ),
        ),
        const SizedBox(height: 22),
        NeonCard(
          glow: DevHubColors.royalBlue,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isArabic ? 'اسم حساب GitHub' : 'GitHub username',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _controller,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _search(),
                decoration: InputDecoration(
                  hintText: 'e.g. torvalds',
                  prefixIcon: const Icon(Icons.person_search),
                  suffixIcon: IconButton(
                    onPressed: _loading ? null : _search,
                    icon: const Icon(
                      Icons.search,
                      color: DevHubColors.blue,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _loading ? null : _search,
                  icon: const Icon(Icons.explore),
                  label: Text(
                    isArabic ? 'استكشف المشاريع' : 'Explore repositories',
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: ['flutter', 'torvalds', 'facebook', 'google']
                    .map(
                      (username) => ActionChip(
                        label: Text(username),
                        onPressed: () {
                          _controller.text = username;
                          _search();
                        },
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        if (_loading)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(30),
              child: CircularProgressIndicator(),
            ),
          ),
        if (_error != null)
          NeonCard(
            glow: DevHubColors.red,
            child: Column(
              children: [
                const Icon(
                  Icons.wifi_off,
                  size: 36,
                  color: DevHubColors.red,
                ),
                const SizedBox(height: 10),
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                ),
                TextButton.icon(
                  onPressed: _search,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry'),
                ),
              ],
            ),
          ),
        if (!_loading && _error == null && _repositories.isNotEmpty) ...[
          Row(
            children: [
              Expanded(
                child: Text(
                  '@$_owner',
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Text(
                '${_repositories.length} repositories',
                style: const TextStyle(
                  color: DevHubColors.muted,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ..._repositories.map(_repositoryCard),
        ],
        if (!_loading &&
            _error == null &&
            _owner.isNotEmpty &&
            _repositories.isEmpty)
          NeonCard(
            child: Text(
              isArabic
                  ? 'لا توجد مستودعات عامة لهذا الحساب.'
                  : 'No public repositories found for this account.',
              textAlign: TextAlign.center,
            ),
          ),
        if (_owner.isEmpty && !_loading)
          NeonCard(
            child: Column(
              children: [
                const Icon(
                  Icons.code,
                  size: 42,
                  color: DevHubColors.blue,
                ),
                const SizedBox(height: 10),
                Text(
                  isArabic
                      ? 'ابدأ بكتابة اسم حساب GitHub لاستكشاف مشاريعه.'
                      : 'Enter a GitHub username to explore its projects.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: DevHubColors.muted,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _repositoryCard(GithubRepo repository) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _openRepository(repository),
        child: NeonCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.folder_special_outlined,
                    color: DevHubColors.blue,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      repository.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.arrow_forward_ios,
                    size: 14,
                    color: DevHubColors.muted,
                  ),
                ],
              ),
              if (repository.description.isNotEmpty) ...[
                const SizedBox(height: 9),
                Text(
                  repository.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: DevHubColors.muted,
                    fontSize: 12,
                  ),
                ),
              ],
              const SizedBox(height: 13),
              Wrap(
                spacing: 16,
                runSpacing: 8,
                children: [
                  _smallStat(
                    Icons.star_outline,
                    '${repository.stars}',
                  ),
                  _smallStat(
                    Icons.fork_right,
                    '${repository.forks}',
                  ),
                  _smallStat(
                    Icons.circle,
                    repository.language.isEmpty
                        ? 'Unknown'
                        : repository.language,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _smallStat(IconData icon, String value) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 15,
          color: DevHubColors.blue,
        ),
        const SizedBox(width: 5),
        Text(
          value,
          style: const TextStyle(
            color: DevHubColors.muted,
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}
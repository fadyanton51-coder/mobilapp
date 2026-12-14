
import 'package:cached_network_image/cached_network_image.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/github_user.dart';
import '../providers/app_provider.dart';
import '../services/report_service.dart';
import '../theme/devhub_theme.dart';
import '../widgets/neon_card.dart';
import 'ai_insights_screen.dart';
import 'repository_detail_screen.dart';

class ProfileScreen extends StatelessWidget {
  final GithubUser user;
  final List<GithubRepo> repos;

  const ProfileScreen({
    super.key,
    required this.user,
    required this.repos,
  });

  void _openRepositoryInside(
    BuildContext context,
    GithubRepo repo,
  ) {
    final app = context.read<AppProvider>();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RepositoryDetailScreen(
          github: app.github,
          owner: user.login,
          repository: repo.name,
        ),
      ),
    );
  }

  Future<void> _openRepositoryOnGithub(
    BuildContext context,
    GithubRepo repo,
  ) async {
    final uri = Uri.tryParse(repo.htmlUrl);

    if (uri == null ||
        (uri.scheme != 'https' && uri.scheme != 'http')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Repository link is unavailable.'),
        ),
      );
      return;
    }

    try {
      final opened = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!opened && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open GitHub repository.'),
          ),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open GitHub repository.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalStars = repos.fold<int>(
      0,
      (sum, repo) => sum + repo.stars,
    );

    final languages = <String, int>{};

    for (final repo in repos) {
      if (repo.language.isNotEmpty &&
          repo.language != 'Unknown') {
        languages[repo.language] =
            (languages[repo.language] ?? 0) + 1;
      }
    }

    final topLanguages = languages.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Scaffold(
      appBar: AppBar(
        title: Text('@${user.login}'),
        actions: [
          IconButton(
            tooltip: 'AI insights',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AiInsightsScreen(
                  user: user,
                  repos: repos,
                ),
              ),
            ),
            icon: const Icon(Icons.auto_awesome),
          ),
          IconButton(
            tooltip: 'Export PDF',
            onPressed: () => ReportService.exportDeveloper(
              user,
              repos,
            ),
            icon: const Icon(Icons.picture_as_pdf_outlined),
          ),
          Consumer<AppProvider>(
            builder: (context, app, _) {
              final isSaved = app.isBookmarked(user.login);

              return IconButton(
                tooltip: isSaved
                    ? 'Remove bookmark'
                    : 'Save developer',
                onPressed: () => app.bookmarkUser(user),
                icon: Icon(
                  isSaved
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border,
                  color: isSaved ? DevHubColors.red : null,
                ),
              );
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          NeonCard(
            glow: DevHubColors.royalBlue,
            child: Column(
              children: [
                CircleAvatar(
                  radius: 45,
                  backgroundImage: CachedNetworkImageProvider(
                    user.avatarUrl,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  user.name,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '@${user.login}',
                  style: const TextStyle(
                    color: DevHubColors.royalBlue,
                  ),
                ),
                if (user.bio.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(
                      user.bio,
                      textAlign: TextAlign.center,
                    ),
                  ),
                if (user.location.isNotEmpty)
                  Text(
                    '⌖ ${user.location}',
                    style: const TextStyle(
                      color: DevHubColors.muted,
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            childAspectRatio: 1.7,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            children: [
              _stat('Followers', user.followers),
              _stat('Following', user.following),
              _stat('Repositories', user.publicRepos),
              _stat('Total stars', totalStars),
            ],
          ),

          const SizedBox(height: 18),

          NeonCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Language fingerprint',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 170,
                  child: Row(
                    children: [
                      Expanded(
                        child: PieChart(
                          PieChartData(
                            sections: List.generate(
                              topLanguages.take(5).length,
                              (index) => PieChartSectionData(
                                value: topLanguages[index]
                                    .value
                                    .toDouble(),
                                color: [
                                  DevHubColors.burgundy,
                                  DevHubColors.royalBlue,
                                  DevHubColors.red,
                                  Colors.orange,
                                  Colors.green,
                                ][index],
                                radius: 48,
                                showTitle: false,
                              ),
                            ),
                            sectionsSpace: 3,
                            centerSpaceRadius: 32,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: topLanguages.take(5).map((entry) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 3,
                              ),
                              child: Text(
                                '${entry.key}  ${entry.value}',
                                style: const TextStyle(fontSize: 12),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          const Text(
            'TOP REPOSITORIES',
            style: TextStyle(
              color: DevHubColors.muted,
              letterSpacing: 1.5,
              fontSize: 11,
            ),
          ),

          const SizedBox(height: 10),

          ...([...repos]..sort(
            (a, b) => b.stars.compareTo(a.stars),
          ))
              .take(8)
              .map(
            (repo) => Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: NeonCard(
                padding: const EdgeInsets.all(13),
                child: Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => _openRepositoryInside(
                          context,
                          repo,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 5,
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.code,
                                color: DevHubColors.royalBlue,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      repo.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Text(
                                      repo.description.isEmpty
                                          ? 'No description'
                                          : repo.description,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: DevHubColors.muted,
                                        fontSize: 12,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    const Text(
                                      'Tap to explore inside DevHub',
                                      style: TextStyle(
                                        color: DevHubColors.royalBlue,
                                        fontSize: 10,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    Text('★ ${repo.stars}'),

                    IconButton(
                      tooltip: 'Open on GitHub',
                      onPressed: () =>
                          _openRepositoryOnGithub(context, repo),
                      icon: const Icon(
                        Icons.open_in_new,
                        color: DevHubColors.blue,
                        size: 20,
                      ),
                    ),

                    Consumer<AppProvider>(
                      builder: (context, app, _) {
                        final isSaved =
                            app.isRepoBookmarked(repo.id);

                        return IconButton(
                          tooltip: isSaved
                              ? 'Remove saved repository'
                              : 'Save repository',
                          onPressed: () => app.bookmarkRepo(
                            repo,
                            ownerLogin: user.login,
                          ),
                          icon: Icon(
                            isSaved
                                ? Icons.bookmark_rounded
                                : Icons.bookmark_border,
                            color: isSaved
                                ? DevHubColors.red
                                : null,
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stat(String label, int value) {
    return NeonCard(
      padding: const EdgeInsets.all(13),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(
              begin: 0,
              end: value.toDouble(),
            ),
            duration: const Duration(milliseconds: 900),
            builder: (_, current, __) => Text(
              current.toInt().toString(),
              style: const TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
                color: DevHubColors.royalBlue,
              ),
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              color: DevHubColors.muted,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

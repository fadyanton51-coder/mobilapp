import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/repository_details.dart';
import '../models/repository_entry.dart';
import '../services/github_service.dart';
import '../theme/devhub_theme.dart';
import '../widgets/neon_card.dart';
import 'code_viewer_screen.dart';

class RepositoryDetailScreen extends StatefulWidget {
  final GithubService github;
  final String owner;
  final String repository;

  const RepositoryDetailScreen({
    super.key,
    required this.github,
    required this.owner,
    required this.repository,
  });

  @override
  State<RepositoryDetailScreen> createState() =>
      _RepositoryDetailScreenState();
}

class _RepositoryDetailScreenState
    extends State<RepositoryDetailScreen> {
  late Future<RepositoryDetails> _detailsFuture;
  late Future<List<RepositoryEntry>> _treeFuture;

  String _selectedFolder = '';

  @override
  void initState() {
    super.initState();
    _detailsFuture = _loadDetails();
  }

  Future<RepositoryDetails> _loadDetails() async {
    final details = await widget.github.getRepository(
      widget.owner,
      widget.repository,
    );

    _treeFuture = _loadTree(details.defaultBranch);
    return details;
  }

  Future<List<RepositoryEntry>> _loadTree(String branch) {
    return widget.github.getRepositoryTree(
      widget.owner,
      widget.repository,
      branch,
    );
  }

  List<RepositoryEntry> _folderEntries(
    List<RepositoryEntry> allEntries,
  ) {
    final prefix = _selectedFolder.isEmpty
        ? ''
        : '$_selectedFolder/';

    final result = <RepositoryEntry>[];
    final seenDirectories = <String>{};

    for (final entry in allEntries) {
      if (!entry.path.startsWith(prefix)) continue;

      final remainder = entry.path.substring(prefix.length);

      if (remainder.isEmpty) continue;

      final segments = remainder.split('/');

      if (segments.length == 1) {
        result.add(entry);
      } else {
        final directoryPath = '$prefix${segments.first}';

        if (seenDirectories.add(directoryPath)) {
          result.add(
            RepositoryEntry(
              name: segments.first,
              path: directoryPath,
              type: 'tree',
              sha: '',
              size: 0,
            ),
          );
        }
      }
    }

    result.sort((a, b) {
      if (a.isDirectory && !b.isDirectory) return -1;
      if (!a.isDirectory && b.isDirectory) return 1;
      return a.name.toLowerCase().compareTo(
            b.name.toLowerCase(),
          );
    });

    return result;
  }

  Future<void> _openGitHub(String url) async {
    final uri = Uri.tryParse(url);

    if (uri == null || uri.scheme != 'https') return;

    try {
      final opened = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open GitHub.'),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open GitHub.'),
          ),
        );
      }
    }
  }

  String _formatDate(String value) {
    final date = DateTime.tryParse(value);

    if (date == null) return 'Unknown';

    return '${date.year}-${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.repository,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: 'Open on GitHub',
            onPressed: () async {
              final details = await _detailsFuture;
              if (mounted) _openGitHub(details.htmlUrl);
            },
            icon: const Icon(Icons.open_in_new),
          ),
        ],
      ),
      body: FutureBuilder<RepositoryDetails>(
        future: _detailsFuture,
        builder: (context, detailsSnapshot) {
          if (detailsSnapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (detailsSnapshot.hasError) {
            return _errorView(
              '${detailsSnapshot.error}',
              () {
                setState(() {
                  _detailsFuture = _loadDetails();
                });
              },
            );
          }

          final details = detailsSnapshot.data!;

          return FutureBuilder<List<RepositoryEntry>>(
            future: _treeFuture,
            builder: (context, treeSnapshot) {
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  NeonCard(
                    glow: DevHubColors.royalBlue,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.account_tree_outlined,
                              color: DevHubColors.blue,
                              size: 30,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                details.fullName,
                                style: const TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          details.description.isEmpty
                              ? 'No description provided.'
                              : details.description,
                          style: const TextStyle(
                            color: DevHubColors.muted,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 16,
                          runSpacing: 12,
                          children: [
                            _stat(Icons.star, '${details.stars}', 'Stars'),
                            _stat(Icons.fork_right, '${details.forks}', 'Forks'),
                            _stat(
                              Icons.bug_report_outlined,
                              '${details.openIssues}',
                              'Issues',
                            ),
                            _stat(
                              Icons.remove_red_eye_outlined,
                              '${details.watchers}',
                              'Watchers',
                            ),
                          ],
                        ),
                        const Divider(height: 26),
                        _infoRow('Language', details.language),
                        _infoRow('Default branch', details.defaultBranch),
                        _infoRow(
                          'Updated',
                          _formatDate(details.updatedAt),
                        ),
                        _infoRow('Size', '${details.size} KB'),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () => _openGitHub(details.htmlUrl),
                            icon: const Icon(Icons.open_in_new),
                            label: const Text('Open on GitHub'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      const Icon(
                        Icons.folder_open,
                        color: DevHubColors.blue,
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Repository files',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Refresh files',
                        onPressed: () {
                          setState(() {
                            _treeFuture = _loadTree(
                              details.defaultBranch,
                            );
                          });
                        },
                        icon: const Icon(Icons.refresh),
                      ),
                    ],
                  ),
                  if (_selectedFolder.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          TextButton.icon(
                            onPressed: () {
                              setState(() => _selectedFolder = '');
                            },
                            icon: const Icon(Icons.arrow_back),
                            label: const Text('Root'),
                          ),
                          Text(
                            _selectedFolder,
                            style: const TextStyle(
                              color: DevHubColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (treeSnapshot.connectionState ==
                      ConnectionState.waiting)
                    const Padding(
                      padding: EdgeInsets.all(30),
                      child: Center(
                        child: CircularProgressIndicator(),
                      ),
                    )
                  else if (treeSnapshot.hasError)
                    _errorView(
                      '${treeSnapshot.error}',
                      () {
                        setState(() {
                          _treeFuture = _loadTree(
                            details.defaultBranch,
                          );
                        });
                      },
                    )
                  else
                    ..._folderEntries(treeSnapshot.data ?? [])
                        .map((entry) => _entryTile(entry, details)),
                ],
              );
            },
          );
        },
      ),
    );
  }

  
Widget _entryTile(
  RepositoryEntry entry,
  RepositoryDetails details,
) {
  final directory = entry.isDirectory;

  return Padding(
    padding: const EdgeInsets.only(bottom: 7),
    child: InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () {
        if (directory) {
          setState(() => _selectedFolder = entry.path);
        } else {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => CodeViewerScreen(
                github: widget.github,
                owner: widget.owner,
                repository: widget.repository,
                path: entry.path,
                branch: details.defaultBranch,
              ),
            ),
          );
        }
      },
      child: NeonCard(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 4,
          ),
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              directory
                  ? Icons.folder_rounded
                  : Icons.insert_drive_file_outlined,
              color: directory
                  ? DevHubColors.blue
                  : DevHubColors.muted,
            ),
            title: Text(
              entry.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: directory
                ? const Text('Folder')
                : Text(
                    entry.size > 0
                        ? '${entry.size} bytes'
                        : 'File',
                  ),
            trailing: Icon(
              directory
                  ? Icons.chevron_right
                  : Icons.code,
              size: 20,
            ),
          ),
        ),
      ),
    ),
  );
}


  Widget _stat(IconData icon, String value, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 17, color: DevHubColors.blue),
        const SizedBox(width: 5),
        Text(
          '$value $label',
          style: const TextStyle(fontSize: 12),
        ),
      ],
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 125,
            child: Text(
              label,
              style: const TextStyle(
                color: DevHubColors.muted,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? 'Unknown' : value,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _errorView(String message, VoidCallback retry) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.error_outline,
            color: DevHubColors.red,
            size: 36,
          ),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
          ),
          TextButton.icon(
            onPressed: retry,
            icon: const Icon(Icons.refresh),
            label: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}